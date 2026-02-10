//
//  LessonEditorViewModel.swift
//  edum_front
//
//  Manages lesson creation/updates
//

import Foundation
import SwiftUI
import Combine

@MainActor
class LessonEditorViewModel: ObservableObject {
    enum LessonState {
        case creating
        case saved(Lesson)
    }
    
    @Published var lessonState: LessonState = .creating
    @Published var loadingState: LoadingState = .idle
    @Published var errorMessage: String?
    
    private let lessonService = LessonService()
    
    // Initialize with existing lesson if any
    func initialize(lesson: Lesson?) {
        if let lesson = lesson {
            self.lessonState = .saved(lesson)
        } else {
            self.lessonState = .creating
        }
    }
    
    var currentLessonId: Int? {
        if case .saved(let lesson) = lessonState {
            return lesson.id
        }
        return nil
    }
    
    func saveLesson(
        courseId: Int,
        title: String,
        contentType: String,
        contentText: String,
        contentUrl: String,
        position: Int,
        isActive: Bool
    ) async -> Bool {
        // 1. Strict Frontend Validation
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            loadingState = .error("Title is required.")
            return false
        }
        
        let type = ContentType(rawValue: contentType) ?? .article
        
        if type == .article {
            if contentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                loadingState = .error("Article content cannot be empty.")
                return false
            }
        } else if type == .video || type == .file {
            if contentUrl.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                loadingState = .error("Content URL is required for \(contentType).")
                return false
            }
        }
        
        loadingState = .loading
        errorMessage = nil
        
        do {
            let resultLesson: Lesson
            
            switch lessonState {
            case .saved(let existingLesson):
                // Update
                resultLesson = try await lessonService.updateLesson(
                    courseId: courseId,
                    lessonId: existingLesson.id,
                    title: title,
                    contentType: contentType,
                    contentText: contentText.isEmpty ? nil : contentText,
                    contentUrl: contentUrl.isEmpty ? nil : contentUrl,
                    position: position,
                    isActive: isActive
                )
            case .creating:
                // Create
                resultLesson = try await lessonService.createLesson(
                    courseId: courseId,
                    title: title,
                    contentType: contentType,
                    contentText: contentText.isEmpty ? nil : contentText,
                    contentUrl: contentUrl.isEmpty ? nil : contentUrl,
                    generatedByAi: false,
                    position: position,
                    isActive: isActive
                )
            }
            
            // Transition to saved state
            self.lessonState = .saved(resultLesson)
            loadingState = .success
            return true
            
        } catch let error as NetworkError {
            // Detailed Error Handling
            switch error {
            case .badRequest:
                loadingState = .error("Invalid data provided. Please checks fields.")
            case .forbidden:
                loadingState = .error("You don't have permission to edit this lesson.")
            case .notFound:
                loadingState = .error("Course or lesson not found.")
            case .conflict:
                loadingState = .error("A conflict occurred (e.g. duplicate position).")
            default:
                loadingState = .error(error.localizedDescription)
            }
            return false
        } catch {
            loadingState = .error(error.localizedDescription)
            return false
        }
    }
}
