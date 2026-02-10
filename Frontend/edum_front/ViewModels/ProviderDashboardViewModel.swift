//
//  ProviderDashboardViewModel.swift
//  edum_front
//
//  Manages provider identity and dashboard state
//

import Foundation
import SwiftUI
import Combine

@MainActor
class ProviderDashboardViewModel: ObservableObject {
    @Published var currentProvider: Provider?
    @Published var loadingState: LoadingState = .idle
    @Published var showingCreateSheet = false
    
    @Published var selectedLatitude: Double?
    @Published var selectedLongitude: Double?
    
    private let providerService = ProviderService()
    
    var isLoading: Bool {
        loadingState == .loading
    }
    
    func checkProviderStatus() async {
        loadingState = .loading
        do {
            let provider = try await providerService.getMeProvider()
            self.currentProvider = provider
            loadingState = .success
        } catch NetworkError.notFound {
            // 404 means user is not a provider yet - VALID state
            self.currentProvider = nil
            loadingState = .idle
        } catch NetworkError.unauthorized {
            AppState.shared.clearUser()
        } catch {
            // Other errors (403, 500) are actual errors
            self.currentProvider = nil
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func createProvider(
        name: String,
        type: ProviderType,
        city: String,
        bio: String,
        latitude: Double?,
        longitude: Double?
    ) async {
        guard let lat = latitude, let lon = longitude else {
            loadingState = .error("Location is required. Please select a location on the map.")
            return
        }
        
        loadingState = .loading
        do {
            let provider = try await providerService.createProvider(
                name: name,
                type: type,
                city: city,
                bioShort: bio,
                latitude: lat,
                longitude: lon
            )
            self.currentProvider = provider
            
            // Refetch user to update role in AppState
            await AppState.shared.refreshProfile()
            
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func updateProvider(name: String, city: String, bio: String, latitude: Double? = nil, longitude: Double? = nil) async {
        guard let id = currentProvider?.id else { return }
        loadingState = .loading
        do {
            let updated = try await providerService.updateProvider(
                id: id,
                name: name,
                city: city,
                bioShort: bio,
                latitude: latitude,
                longitude: longitude
            )
            self.currentProvider = updated
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
}
