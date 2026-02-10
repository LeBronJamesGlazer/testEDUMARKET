//
//  MapService.swift
//  edum_front
//
//  Map markers API service
//

import Foundation

// MARK: - Map Service
/// Handles map-related API calls per backend specification
struct MapService {
    private let client = APIClient.shared
    private let providerService = ProviderService()
    
    // MARK: - Get Map Markers
    /// Fetches providers list and then individual provider details for coordinates
    func getMarkers() async throws -> [Provider] {
        // First get list of all providers
        let providerList = try await providerService.listProviders()
        
        // Then fetch full details for each to get coordinates
        var providers: [Provider] = []
        for item in providerList {
            do {
                let provider = try await providerService.getProvider(id: item.id)
                // Only include if has location
                if provider.hasLocation {
                    providers.append(provider)
                }
            } catch {
                // Skip providers that fail to load
                continue
            }
        }
        
        return providers
    }
}
