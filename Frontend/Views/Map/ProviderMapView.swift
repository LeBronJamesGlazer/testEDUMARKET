//
//  ProviderMapView.swift
//  edum_front
//
//  Reusable map view centered on a specific provider with routing
//

import SwiftUI
import MapKit
import CoreLocation
import Combine

struct ProviderMapView: View {
    let provider: Provider
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var locationManager = LocationManagerWrapper()
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var route: MKRoute?
    @State private var showRouteInfo = false
    @State private var isCalculatingRoute = false
    
    private var providerCoordinate: CLLocationCoordinate2D? {
        guard let lat = provider.latitude, let lon = provider.longitude else {
            return nil
        }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Map(position: $cameraPosition) {
                    // User location
                    UserAnnotation()
                    
                    // Provider marker
                    if let coordinate = providerCoordinate {
                        Marker(
                            provider.name,
                            systemImage: provider.isSchool ? "building.2.fill" : "person.fill",
                            coordinate: coordinate
                        )
                        .tint(provider.isSchool ? .red : .blue)
                    }
                    
                    // Route polyline
                    if let route = route {
                        MapPolyline(route.polyline)
                            .stroke(.blue, lineWidth: 5)
                    }
                }
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
                    MapPitchToggle()
                }
                .mapStyle(.standard(elevation: .realistic))
                
                // Route info overlay
                if let route = route {
                    VStack {
                        Spacer()
                        RouteInfoOverlay(
                            destination: provider.name,
                            distance: route.distance,
                            travelTime: route.expectedTravelTime,
                            onCancel: {
                                self.route = nil
                                showRouteInfo = false
                            }
                        )
                        .padding(.bottom, 16)
                    }
                }
                
                // Get Directions floating button
                if route == nil && providerCoordinate != nil {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Button {
                                calculateRoute()
                            } label: {
                                HStack {
                                    if isCalculatingRoute {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                                    }
                                    Text("Get Directions")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 14)
                                .background(
                                    Capsule()
                                        .fill(Color.blue)
                                        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                                )
                            }
                            .disabled(isCalculatingRoute)
                            .padding(.trailing, 16)
                        }
                        .padding(.bottom, 100)
                    }
                }
                
                // Location permission message
                if locationManager.authorizationStatus == .denied {
                    VStack {
                        Spacer()
                        LocationPermissionCard()
                        Spacer()
                    }
                }
            }
            .navigationTitle(provider.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        centerOnProvider()
                    } label: {
                        Image(systemName: "scope")
                    }
                }
            }
            .onAppear {
                locationManager.requestLocationPermission()
                centerOnProvider()
            }
        }
    }
    
    private func centerOnProvider() {
        guard let coordinate = providerCoordinate else { return }
        withAnimation {
            cameraPosition = .region(MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ))
        }
    }
    
    private func calculateRoute() {
        guard let destination = providerCoordinate,
              let userLocation = locationManager.currentLocation else {
            return
        }
        
        isCalculatingRoute = true
        
        Task {
            let request = MKDirections.Request()
            request.source = MKMapItem(location: CLLocation(latitude: userLocation.coordinate.latitude, longitude: userLocation.coordinate.longitude), address: nil)
            request.destination = MKMapItem(location: CLLocation(latitude: destination.latitude, longitude: destination.longitude), address: nil)
            request.transportType = .automobile
            
            let directions = MKDirections(request: request)
            
            do {
                let response = try await directions.calculate()
                await MainActor.run {
                    route = response.routes.first
                    showRouteInfo = true
                    isCalculatingRoute = false
                    
                    // Adjust camera to show route
                    if let route = route {
                        let rect = route.polyline.boundingMapRect
                        cameraPosition = .rect(rect.insetBy(dx: -rect.width * 0.2, dy: -rect.height * 0.2))
                    }
                }
            } catch {
                await MainActor.run {
                    isCalculatingRoute = false
                }
            }
        }
    }
}

// MARK: - Route Info Overlay
struct RouteInfoOverlay: View {
    let destination: String
    let distance: CLLocationDistance
    let travelTime: TimeInterval
    let onCancel: () -> Void
    
    var formattedDistance: String {
        let km = distance / 1000
        if km >= 1 {
            return String(format: "%.1f km", km)
        } else {
            return "\(Int(distance)) m"
        }
    }
    
    var formattedTime: String {
        let minutes = Int(travelTime / 60)
        if minutes >= 60 {
            let hours = minutes / 60
            let mins = minutes % 60
            return "\(hours)h \(mins)m"
        } else {
            return "\(minutes) min"
        }
    }
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("To: \(destination)")
                    .font(.headline)
                    .lineLimit(1)
                
                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.turn.up.right.diamond")
                        Text(formattedDistance)
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                        Text(formattedTime)
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Button {
                onCancel()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(16)
        .shadow(radius: 8)
        .padding(.horizontal)
    }
}

// MARK: - Location Permission Card
struct LocationPermissionCard: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "location.slash")
                .font(.largeTitle)
                .foregroundColor(.orange)
            Text("Location Access Denied")
                .font(.headline)
            Text("Enable location in Settings to see your position and get directions.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(16)
        .padding()
    }
}
