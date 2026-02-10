//
//  ProviderProfileView.swift
//  edum_front
//
//  Edit provider profile with map location picker
//

import SwiftUI
import MapKit

struct ProviderProfileTab: View {
    let provider: Provider
    @StateObject private var viewModel = ProviderDashboardViewModel()
    
    @State private var isEditing = false
    @State private var name: String = ""
    @State private var city: String = ""
    @State private var bio: String = ""
    @State private var showingLocationPicker = false
    @State private var selectedLatitude: Double?
    @State private var selectedLongitude: Double?
    
    /// Live provider data (updates after save)
    private var displayProvider: Provider {
        viewModel.currentProvider ?? provider
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section("Public Profile") {
                    HStack {
                        Text("Name")
                        Spacer()
                        if isEditing {
                            TextField("Name", text: $name)
                                .multilineTextAlignment(.trailing)
                        } else {
                            Text(displayProvider.name)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack {
                        Text("Type")
                        Spacer()
                        Text(displayProvider.type.capitalized)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("City")
                        Spacer()
                        if isEditing {
                            TextField("City", text: $city)
                                .multilineTextAlignment(.trailing)
                        } else {
                            Text(displayProvider.city ?? "Not set")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section("Bio") {
                    if isEditing {
                        TextField("Bio", text: $bio, axis: .vertical)
                            .lineLimit(3...6)
                    } else {
                        Text(displayProvider.bioShort ?? "No bio")
                            .foregroundColor(.secondary)
                    }
                }
                
                // Location Section
                Section("Location") {
                    if let lat = selectedLatitude ?? displayProvider.latitude,
                       let lng = selectedLongitude ?? displayProvider.longitude {
                        let region = MKCoordinateRegion(
                            center: CLLocationCoordinate2D(latitude: lat, longitude: lng),
                            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                        )
                        Map(initialPosition: .region(region)) {
                            Marker(displayProvider.name, coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng))
                        }
                        .frame(height: 180)
                        .cornerRadius(12)
                        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                        .disabled(true)
                    } else {
                        HStack {
                            Image(systemName: "mappin.slash")
                                .foregroundColor(.secondary)
                            Text("No location set")
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    if isEditing {
                        Button {
                            showingLocationPicker = true
                        } label: {
                            Label("Change Location", systemImage: "map")
                        }
                    }
                }
            }
            .navigationTitle("Provider Profile")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isEditing ? "Save" : "Edit") {
                        if isEditing {
                            save()
                        } else {
                            startEditing()
                        }
                    }
                }
            }
            .refreshable {
                await viewModel.checkProviderStatus()
            }
            .onAppear {
                viewModel.currentProvider = provider
            }
            .sheet(isPresented: $showingLocationPicker) {
                LocationPickerSheet(
                    initialLatitude: selectedLatitude ?? displayProvider.latitude,
                    initialLongitude: selectedLongitude ?? displayProvider.longitude
                ) { lat, lng in
                    selectedLatitude = lat
                    selectedLongitude = lng
                }
            }
        }
    }
    
    private func startEditing() {
        name = displayProvider.name
        city = displayProvider.city ?? ""
        bio = displayProvider.bioShort ?? ""
        isEditing = true
    }
    
    private func save() {
        Task {
            await viewModel.updateProvider(
                name: name,
                city: city,
                bio: bio,
                latitude: selectedLatitude,
                longitude: selectedLongitude
            )
            isEditing = false
        }
    }
}

// MARK: - Location Picker Sheet
struct LocationPickerSheet: View {
    let initialLatitude: Double?
    let initialLongitude: Double?
    let onSelect: (Double, Double) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var cameraPosition: MapCameraPosition
    @State private var selectedCoordinate: CLLocationCoordinate2D
    
    init(initialLatitude: Double?, initialLongitude: Double?, onSelect: @escaping (Double, Double) -> Void) {
        self.initialLatitude = initialLatitude
        self.initialLongitude = initialLongitude
        self.onSelect = onSelect
        
        let lat = initialLatitude ?? 51.1694
        let lng = initialLongitude ?? 71.4491
        let center = CLLocationCoordinate2D(latitude: lat, longitude: lng)
        let region = MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))
        _cameraPosition = State(initialValue: .region(region))
        _selectedCoordinate = State(initialValue: center)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                MapReader { proxy in
                    Map(position: $cameraPosition) {
                        Marker("Selected", coordinate: selectedCoordinate)
                            .tint(.red)
                    }
                    .onTapGesture { screenCoord in
                        if let coordinate = proxy.convert(screenCoord, from: .local) {
                            selectedCoordinate = coordinate
                        }
                    }
                }
                
                // Info overlay
                VStack {
                    Spacer()
                    HStack {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(.blue)
                        Text("Tap on the map to set location")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(10)
                    .background(.ultraThinMaterial)
                    .cornerRadius(10)
                    .padding(.bottom, 16)
                }
            }
            .navigationTitle("Select Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm") {
                        onSelect(selectedCoordinate.latitude, selectedCoordinate.longitude)
                        dismiss()
                    }
                }
            }
        }
    }
}
