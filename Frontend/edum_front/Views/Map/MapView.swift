//
//  MapView.swift
//  edum_front
//
//  Map view showing providers (tutors and schools)
//

import SwiftUI
import MapKit
import Combine

// MARK: - Map View
struct MapView: View {
    @StateObject private var viewModel = MapViewModel()
    @State private var selectedFilter: MarkerFilter = .all
    @State private var selectedMarker: MapMarkerItem?
    @State private var cameraPosition: MapCameraPosition = .automatic
    
    var body: some View {
        ZStack {
            Map(position: $cameraPosition, selection: $selectedMarker) {
                ForEach(viewModel.filteredMarkers) { marker in
                    Marker(
                        marker.title,
                        coordinate: marker.coordinate
                    )
                    .tint(marker.markerColor)
                    .tag(marker)
                }
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }
            
            // Loading overlay
            if viewModel.loadingState.isLoading {
                ProgressView()
                    .padding()
                    .background(.ultraThinMaterial)
                    .cornerRadius(8)
            }
            
            // Empty state
            if !viewModel.loadingState.isLoading && viewModel.markers.isEmpty {
                VStack {
                    Image(systemName: "map")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("No tutors or schools in this area")
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(.ultraThinMaterial)
                .cornerRadius(12)
            }
        }
        .navigationTitle("Map")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Picker("Filter", selection: $selectedFilter) {
                    Text("All").tag(MarkerFilter.all)
                    Text("Tutors").tag(MarkerFilter.tutors)
                    Text("Schools").tag(MarkerFilter.schools)
                }
                .pickerStyle(.segmented)
            }
        }
        .onChange(of: selectedFilter) { _, newValue in
            viewModel.setFilter(newValue)
        }
        .sheet(item: $selectedMarker) { marker in
            MarkerDetailSheet(marker: marker)
                .presentationDetents([.medium])
        }
        .task {
            await viewModel.loadMarkers()
        }
    }
}

// MARK: - Marker Filter
enum MarkerFilter {
    case all, tutors, schools
}

// MARK: - Map Marker Item
struct MapMarkerItem: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let coordinate: CLLocationCoordinate2D
    let providerType: ProviderType
    let entityId: Int
    
    var markerColor: Color {
        switch providerType {
        case .tutor: return .blue
        case .school: return .red
        }
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: MapMarkerItem, rhs: MapMarkerItem) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Marker Detail Sheet
struct MarkerDetailSheet: View {
    let marker: MapMarkerItem
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                HStack {
                    Image(systemName: marker.providerType == .tutor ? "person.fill" : "building.2.fill")
                        .font(.title)
                        .foregroundColor(marker.markerColor)
                    
                    VStack(alignment: .leading) {
                        Text(marker.title)
                            .font(.headline)
                        Text(marker.providerType.displayName)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                
                if !marker.subtitle.isEmpty {
                    Text(marker.subtitle)
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                
                Divider()
                
                // Navigate to detail
                NavigationLink {
                    ProviderDetailView(providerId: marker.entityId)
                } label: {
                    HStack {
                        Text("View Details")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(8)
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Map ViewModel
@MainActor
class MapViewModel: ObservableObject {
    @Published var markers: [MapMarkerItem] = []
    @Published var loadingState: LoadingState = .idle
    @Published private var filter: MarkerFilter = .all
    
    private let mapService = MapService()
    
    var filteredMarkers: [MapMarkerItem] {
        switch filter {
        case .all: return markers
        case .tutors: return markers.filter { $0.providerType == .tutor }
        case .schools: return markers.filter { $0.providerType == .school }
        }
    }
    
    func setFilter(_ newFilter: MarkerFilter) {
        filter = newFilter
    }
    
    func loadMarkers() async {
        loadingState = .loading
        
        do {
            let providers = try await mapService.getMarkers()
            
            var items: [MapMarkerItem] = []
            
            // Convert providers to map markers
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
}
