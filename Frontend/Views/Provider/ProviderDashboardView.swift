//
//  ProviderDashboardView.swift
//  edum_front
//
//  Main entry point for Provider Management
//

import SwiftUI

struct ProviderDashboardView: View {
    @StateObject private var viewModel = ProviderDashboardViewModel()
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView("Checking provider status...")
            } else if let provider = viewModel.currentProvider {
                ProviderMainTabView(provider: provider)
            } else {
                CreateProviderView(viewModel: viewModel)
            }
        }
        .task {
            await viewModel.checkProviderStatus()
        }
    }
}

struct ProviderMainTabView: View {
    let provider: Provider
    @StateObject private var viewModel = ProviderDashboardViewModel() // Re-use/init logic or share?
    // Actually we need to pass the provider or use a shared environment.
    // Simplifying: Just pass provider to subviews.
    
    var body: some View {
        TabView {
            ProviderCoursesView(providerId: provider.id)
                .tabItem {
                    Label("My Courses", systemImage: "book.closed.fill")
                }
            
            ProviderProfileTab(provider: provider)
                .tabItem {
                    Label("My Profile", systemImage: "person.crop.circle")
                }
        }
    }
}
