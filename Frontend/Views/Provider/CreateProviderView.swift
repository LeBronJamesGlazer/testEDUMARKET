//
//  CreateProviderView.swift
//  edum_front
//
//  Form to register as a provider (School or Tutor)
//

import SwiftUI
import MapKit

struct CreateProviderView: View {
    @ObservedObject var viewModel: ProviderDashboardViewModel
    
    @State private var name = ""
    @State private var type: ProviderType = .tutor
    @State private var city = ""
    @State private var bio = ""
    
    // Map State
    @State private var selectedLat: Double?
    @State private var selectedLon: Double?
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 51.1694, longitude: 71.4491), // Astana default
            span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
        )
    )
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.badge.shield.checkmark.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
                .padding(.top, 40)
            
            Text("Become an Instructor")
                .font(.title)
                .bold()
            
            Text("Share your knowledge with thousands of students. Register as a Tutor or represent a School.")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            Form {
                Section("Basic Info") {
                    TextField("Display Name (e.g. Your Name or School)", text: $name)
                    Picker("I am a", selection: $type) {
                        Text("Tutor").tag(ProviderType.tutor)
                        Text("School").tag(ProviderType.school)
                    }
                    TextField("City", text: $city)
                }
                
                Section("Bio") {
                    TextField("Short Bio / Tagline", text: $bio)
                }
                
                Section("Location") {
                    if let lat = selectedLat, let lon = selectedLon {
                        Text("Selected: \(lat, specifier: "%.4f"), \(lon, specifier: "%.4f")")
                            .font(.caption)
                    } else {
                        Text("Tap on map to select location")
                            .foregroundColor(.secondary)
                    }
                    
                    MapReader { proxy in
                        Map(position: $cameraPosition)
                            .frame(height: 200)
                            .onTapGesture { position in
                                if let coordinate = proxy.convert(position, from: .local) {
                                    selectedLat = coordinate.latitude
                                    selectedLon = coordinate.longitude
                                }
                            }
                            .overlay(alignment: .center) {
                                if selectedLat == nil {
                                    Image(systemName: "hand.tap")
                                        .foregroundColor(.secondary)
                                        .padding(8)
                                        .background(.ultraThinMaterial)
                                        .cornerRadius(8)
                                }
                            }
                    }
                }
                
                Section {
                    Button {
                        Task {
                            await viewModel.createProvider(
                                name: name,
                                type: type,
                                city: city,
                                bio: bio,
                                latitude: selectedLat,
                                longitude: selectedLon
                            )
                        }
                    } label: {
                        if viewModel.loadingState.isLoading {
                            ProgressView()
                        } else {
                            Text("Register and Start Teaching")
                        }
                    }
                    .disabled(name.isEmpty || city.isEmpty || selectedLat == nil || viewModel.isLoading)
                }
            }
            .cornerRadius(10)
        }
        .background(Color(.systemGroupedBackground))
    }
}
