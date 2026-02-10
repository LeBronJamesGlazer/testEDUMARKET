//
//  MapMarkers.swift
//  edum_front
//
//  Map markers response for /providers endpoint
//

import Foundation

// MARK: - Map Markers Response
/// Response from GET /providers (used for map display)
struct MapMarkersResponse: Codable {
    let providers: [ProviderListItem]
}
