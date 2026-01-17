//
//  ContentView.swift
//  EDUM
//
//  Created by Дарын Уранов on 14.01.2026.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var onboardingModel = OnboardingViewModel()
    
    var body: some View {
        if onboardingModel.step == .done {
            MainTabView(userId: onboardingModel.currentUser?.id ?? 0)
        } else {
            OnboardingContainerView(model: onboardingModel)
        }
    }
}

struct MainTabView: View {
    let userId: Int
    
    var body: some View {
        TabView {
            MarketplaceView(currentUserId: userId)
                .tabItem {
                    Label("Marketplace", systemImage: "building.columns")
                }
            
            Text("My Learning (Coming Soon)")
                .tabItem {
                    Label("My Learning", systemImage: "book.fill")
                }
            
            Text("Profile (Coming Soon)")
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle")
                }
        }
    }
}

#Preview {
    ContentView()
}