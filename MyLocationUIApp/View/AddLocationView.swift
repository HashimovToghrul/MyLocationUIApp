import SwiftUI
import SwiftData
import MapKit

struct AddLocationView: View {
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @StateObject private var viewModel = LocationViewModel()
    @ObservedObject private var localizationManager = LocalizationManager.shared
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var title: String = ""
    
    // Bolt-style selected coordinate (center of map)
    @State private var selectedCoordinate: CLLocationCoordinate2D?
    @State private var selectedAddress: String = "Unknown"
    
    @State private var cameraPosition: MapCameraPosition = .camera(
        MapCamera(
            centerCoordinate: CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060),
            distance: 1000
        )
    )
    
    @State private var addressTask: Task<Void, Never>?
    
    // MARK: - Computed
    
    private var selectedLocation: CLLocation? {
        guard let coord = selectedCoordinate else { return nil }
        return CLLocation(latitude: coord.latitude, longitude: coord.longitude)
    }
    
    private var selectedLocationString: String {
        guard let location = selectedLocation else { return "No location selected" }
        return String(format: "%.6f, %.6f",
                      location.coordinate.latitude,
                      location.coordinate.longitude)
    }
    
    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && selectedLocation != nil
    }
    
    // SAFELY extract camera center without pattern matching
    private var cameraCenter: CLLocationCoordinate2D? {
        let mirror = Mirror(reflecting: cameraPosition)
        for child in mirror.children {
            if let cam = child.value as? MapCamera {
                return cam.centerCoordinate
            }
        }
        return nil
    }
    
    // MARK: - UI
    
    var body: some View {
        VStack(spacing: 0) {
            // Map with floating center pin
            ZStack {
                Map(position: $cameraPosition) {
                    if viewModel.currentLocation != nil {
                        UserAnnotation()
                    }
                }
                .frame(height: 470)
                .mapStyle(.standard)
                .onMapCameraChange { context in
                    let center = context.camera.centerCoordinate
                    selectedCoordinate = center
                    scheduleAddressLookup(for: center)
                }
                
                Image(systemName: "mappin")
                    .font(.system(size: 44, weight: .bold))
                    .foregroundColor(.blue)
                    .shadow(radius: 3)
                    .offset(y: -22)
                    .allowsHitTesting(false)
            }
            
            ScrollView {
                VStack(spacing: 20) {
                    // Title
                    VStack(alignment: .leading, spacing: 12) {
                        Text("location_title".localized)
                            .font(.headline)
                        
                        TextField("enter_location_title".localized, text: $title)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 17))
                            .frame(minHeight: 44)
                    }
                    .padding(.horizontal)
                    .padding(.top, 16)
                    
                    // Info
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top) {
                            Text("address".localized + ":")
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(selectedAddress)
                                .fontWeight(.medium)
                                .multilineTextAlignment(.trailing)
                        }
                        
                        if let current = viewModel.currentLocation {
                            HStack {
                                Spacer()
                                Button {
                                    withAnimation {
                                        cameraPosition = .camera(
                                            MapCamera(centerCoordinate: current.coordinate, distance: 1000)
                                        )
                                    }
                                } label: {
                                    Label("use_my_location".localized, systemImage: "location.fill")
                                        .font(.subheadline)
                                        .foregroundColor(.blue)
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding(.horizontal)
                    
                    // Save
                    Button {
                        saveLocation()
                    } label: {
                        Label("save_location".localized, systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(canSave ? Color.blue : Color.gray)
                            .cornerRadius(12)
                    }
                    .disabled(!canSave)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
            }
        }
        .navigationTitle("add_location_title".localized)
        .localized()
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // Set authViewModel in viewModel
            viewModel.authViewModel = authViewModel
            
            if let current = viewModel.currentLocation {
                selectedCoordinate = current.coordinate
                cameraPosition = .camera(
                    MapCamera(centerCoordinate: current.coordinate, distance: 1000)
                )
                scheduleAddressLookup(for: current.coordinate)
            } else if let center = cameraCenter {
                selectedCoordinate = center
                scheduleAddressLookup(for: center)
            }
        }
        .onDisappear {
            addressTask?.cancel()
        }
    }
    
    // MARK: - Save
    
    private func saveLocation() {
        guard let location = selectedLocation else { return }
        
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        viewModel.saveLocation(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            title: trimmed,
            context: modelContext
        )
        
        dismiss()
    }
    
    // MARK: - Address lookup (MapKit only)
    
    private func scheduleAddressLookup(for coordinate: CLLocationCoordinate2D) {
        addressTask?.cancel()
        
        addressTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            if Task.isCancelled { return }
            
            let address = await lookupAddress(coordinate)
            if Task.isCancelled { return }
            
            await MainActor.run {
                selectedAddress = address
            }
        }
    }
    
    private func lookupAddress(_ coordinate: CLLocationCoordinate2D) async -> String {
        let region = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        )
        
        let request = MKLocalSearch.Request()
        request.region = region
        request.resultTypes = [.address]
        request.naturalLanguageQuery = "Address"
        
        do {
            let response = try await MKLocalSearch(request: request).start()
            if let item = response.mapItems.first {
                return item.placemark.title ?? item.name ?? "Unknown"
            }
            return "Unknown"
        } catch {
            return "Unknown"
        }
    }
}
