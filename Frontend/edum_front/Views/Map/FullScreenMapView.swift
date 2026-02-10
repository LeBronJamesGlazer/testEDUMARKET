//
//  FullScreenMapView.swift
//  edum_front
//
//  Full-screen interactive map with user location and routing
//

import SwiftUI
import MapKit
import CoreLocation
import Combine

// MARK: - Full Screen Map View
struct FullScreenMapView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = FullScreenMapViewModel()
    @StateObject private var locationManager = LocationManagerWrapper()
    
    @State private var selectedMarker: MapMarkerItem?
    @State private var showRoute = false
    @State private var routeDestination: MapMarkerItem?
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    
    var body: some View {
        NavigationStack {
            ZStack {
                Map(position: $cameraPosition, selection: $selectedMarker) {
                    // User location
                    UserAnnotation()
                    
                    // Provider markers
                    ForEach(viewModel.markers) { marker in
                        Marker(marker.title, coordinate: marker.coordinate)
                            .tint(marker.markerColor)
                            .tag(marker)
                    }
                    
                    // Route polyline
                    if let route = viewModel.route {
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
                
                // Loading overlay
                if viewModel.loadingState.isLoading {
                    VStack {
                        Spacer()
                        ProgressView("Loading...")
                            .padding()
                            .background(.ultraThinMaterial)
                            .cornerRadius(10)
                        Spacer()
                    }
                }
                
                // Location permission message
                if locationManager.authorizationStatus == .denied {
                    VStack {
                        Spacer()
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
                        Spacer()
                    }
                }
                
                // Route info overlay
                if let route = viewModel.route, let destination = routeDestination {
                    VStack {
                        Spacer()
                        RouteInfoCard(
                            destination: destination.title,
                            distance: route.distance,
                            travelTime: route.expectedTravelTime,
                            onCancel: {
                                viewModel.clearRoute()
                                routeDestination = nil
                                showRoute = false
                            }
                        )
                        .padding(.bottom, 100)
                    }
                }
            }
            .navigationTitle("Map")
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
                        centerOnUserLocation()
                    } label: {
                        Image(systemName: "location.fill")
                    }
                }
            }
            .onChange(of: selectedMarker) { _, newMarker in
                if let marker = newMarker {
                    showMarkerActions(marker)
                }
            }
            .sheet(item: $selectedMarker) { marker in
                MarkerActionsSheet(
                    marker: marker,
                    onGetDirections: {
                        getDirections(to: marker)
                    },
                    onViewDetails: {
                        // Navigate to provider
                    }
                )
                .presentationDetents([.medium])
            }
            .task {
                await viewModel.loadMarkers()
            }
            .onAppear {
                locationManager.requestLocationPermission()
            }
        }
    }
    
    private func centerOnUserLocation() {
        withAnimation {
            cameraPosition = .userLocation(fallback: .automatic)
        }
    }
    
    private func showMarkerActions(_ marker: MapMarkerItem) {
        // Handled by sheet
    }
    
    private func getDirections(to marker: MapMarkerItem) {
        routeDestination = marker
        showRoute = true
        
        if let userLocation = locationManager.currentLocation {
            Task {
                await viewModel.calculateRoute(
                    from: userLocation.coordinate,
                    to: marker.coordinate
                )
            }
        }
    }
}

// MARK: - Route Info Card
struct RouteInfoCard: View {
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

// MARK: - Marker Actions Sheet
struct MarkerActionsSheet: View {
    let marker: MapMarkerItem
    let onGetDirections: () -> Void
    let onViewDetails: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Marker Info
                HStack {
                    Image(systemName: marker.providerType == .tutor ? "person.fill" : "building.2.fill")
                        .font(.title)
                        .foregroundColor(marker.markerColor)
                        .frame(width: 50, height: 50)
                        .background(marker.markerColor.opacity(0.1))
                        .cornerRadius(25)
                    
                    VStack(alignment: .leading) {
                        Text(marker.title)
                            .font(.headline)
                        Text(marker.subtitle)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                .padding()
                
                Divider()
                
                // Actions
                VStack(spacing: 12) {
                    Button {
                        dismiss()
                        onGetDirections()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                            Text("Get Directions")
                            Spacer()
                        }
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    
                    NavigationLink {
                        ProviderDetailView(providerId: marker.entityId)
                    } label: {
                        HStack {
                            Image(systemName: "info.circle.fill")
                            Text("View Details")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .foregroundColor(.primary)
                        .cornerRadius(12)
                    }
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationTitle("Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Location Manager Wrapper
class LocationManagerWrapper: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    @Published var currentLocation: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        authorizationStatus = manager.authorizationStatus
    }
    
    func requestLocationPermission() {
        manager.requestWhenInUseAuthorization()
    }
    
    func startUpdatingLocation() {
        manager.startUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        currentLocation = locations.last
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }
}

// MARK: - Full Screen Map ViewModel
@MainActor
class FullScreenMapViewModel: ObservableObject {
    @Published var markers: [MapMarkerItem] = []
    @Published var loadingState: LoadingState = .idle
    @Published var route: MKRoute?
    
    private let mapService = MapService()
    
    func loadMarkers() async {
        loadingState = .loading
        
        do {
            let providers = try await mapService.getMarkers()
            
            var items: [MapMarkerItem] = []
            for provider in providers {
                guard let latitude = provider.latitude,
                      let longitude = provider.longitude else {
                    continue
                }
                
                items.append(MapMarkerItem(
                    id: "provider-\(provider.id)",
                    title: provider.name,
                    subtitle: provider.city ?? "",
                    coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                    providerType: provider.providerType,
                    entityId: provider.id
                ))
            }
            
            markers = items
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func calculateRoute(from source: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) async {
        let request = MKDirections.Request()
        request.source = MKMapItem(location: CLLocation(latitude: source.latitude, longitude: source.longitude), address: nil)
        request.destination = MKMapItem(location: CLLocation(latitude: destination.latitude, longitude: destination.longitude), address: nil)
        request.transportType = .automobile
        
        let directions = MKDirections(request: request)
        
        do {
            let response = try await directions.calculate()
            route = response.routes.first
        } catch {
            print("Route calculation failed: \(error)")
        }
    }
    
    func clearRoute() {
        route = nil
    }
}
