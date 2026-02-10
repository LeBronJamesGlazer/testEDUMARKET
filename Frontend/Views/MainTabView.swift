//
//  MainTabView.swift
//  edum_front
//
//  Main TabBar navigation
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var enrollmentManager = EnrollmentManager()
    
    var body: some View {
        TabView {
            // Home - Course Catalog
            NavigationStack {
                HomeView()
            }
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }
            
            // Search - Providers with floating map button
            NavigationStack {
                SearchView()
            }
            .tabItem {
                Label("Search", systemImage: "magnifyingglass")
            }
            
            // My Courses - Enrollments
            NavigationStack {
                MyCoursesView()
            }
            .tabItem {
                Label("My Courses", systemImage: "book.fill")
            }
            
            // Profile
            NavigationStack {
                ProfileView()
            }
            .tabItem {
                Label("Profile", systemImage: "person.fill")
            }
        }
        .environmentObject(enrollmentManager)
    }
}
