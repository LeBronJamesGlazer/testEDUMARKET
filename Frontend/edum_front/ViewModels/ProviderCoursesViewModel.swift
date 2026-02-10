//
//  ProviderCoursesViewModel.swift
//  edum_front
//
//  Manages list of courses for a provider
//

import Foundation
import SwiftUI
import Combine

@MainActor
class ProviderCoursesViewModel: ObservableObject {
    @Published var courses: [CourseListItem] = []
    @Published var loadingState: LoadingState = .idle
    @Published var isCreating = false
    
    private let providerService = ProviderService()
    
    func fetchCourses(providerId: Int) async {
        loadingState = .loading
        do {
            let items = try await providerService.getProviderCourses(providerId: providerId)
            self.courses = items
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func createCourse(
        providerId: Int,
        title: String,
        description: String,
        subjectId: Int,
        mode: String,
        isActive: Bool
    ) async {
        loadingState = .loading
        do {
            _ = try await providerService.createCourse(
                providerId: providerId,
                title: title,
                description: description,
                subjectId: subjectId,
                mode: mode,
                isActive: isActive
            )
            // Refresh list
            await fetchCourses(providerId: providerId)
            isCreating = false // Close sheet if open
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func deleteCourse(id: Int) async {
        loadingState = .loading
        do {
            try await providerService.deleteCourse(id: id)
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
}
