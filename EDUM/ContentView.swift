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
            MainTabView(
                userId: onboardingModel.currentUser?.id ?? 0,
                user: onboardingModel.currentUser!,
                onLogout: onboardingModel.logout)
        } else {
            OnboardingContainerView(model: onboardingModel)
        }

//        if onboardingModel.step == .done {
//            MainTabView(
//                userId: onboardingModel.currentUser?.id ?? 0,
//                user: onboardingModel.currentUser!,
//                onLogout: onboardingModel.logout
//            )
//        } else {
//            OnboardingContainerView(model: onboardingModel)
//        }
    }
}

struct MainTabView: View {
    let userId: Int
    let user: User
    let onLogout: () -> Void
    
    var body: some View {
        TabView {
            MarketplaceView(currentUserId: userId)
                .tabItem {
                    Label("Marketplace", systemImage: "building.columns")
                }
            
            MyLearningView(userId: userId)
                .tabItem {
                    Label("My Learning", systemImage: "book.fill")
                }
            
            ProfileView(user: user, onLogout: onLogout)
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle")
                }
        }
    }
}

#Preview {
    ContentView()
}
