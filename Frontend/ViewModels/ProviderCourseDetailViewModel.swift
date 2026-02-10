//
//  ProviderCourseDetailViewModel.swift
//  edum_front
//
//  Manages course details and lessons list
//

import Foundation
import SwiftUI
import Combine

@MainActor
class ProviderCourseDetailViewModel: ObservableObject {
    @Published var course: Course?
    @Published var lessons: [Lesson] = []
    @Published var courseExams: [Assessment] = []
    @Published var loadingState: LoadingState = .idle
    
    private let courseService = CourseService()
    private let lessonService = LessonService()
    
    func loadData(courseId: Int) async {
        loadingState = .loading
        do {
            async let fetchedCourse = courseService.getCourse(id: courseId)
            async let fetchedLessons = courseService.getCourseLessons(courseId: courseId)
            async let fetchedExams = courseService.getCourseAssessments(courseId: courseId)
            
            let (c, l, a) = try await (fetchedCourse, fetchedLessons, fetchedExams)
            self.course = c
            self.lessons = l.sorted { $0.position < $1.position }
            // Only course-level exams (lessonId == nil)
            self.courseExams = a.filter { $0.lessonId == nil }
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func deleteLesson(id: Int) async {
        do {
            try await lessonService.deleteLesson(lessonId: id)
            if let courseId = course?.id {
                await loadData(courseId: courseId)
            }
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    private let providerService = ProviderService()
    
    func updateCourse(
        id: Int,
        title: String,
        description: String,
        mode: String,
        isActive: Bool
    ) async {
        loadingState = .loading
        do {
            let updated = try await providerService.updateCourse(
                id: id,
                title: title,
                description: description,
                mode: mode,
                isActive: isActive
            )
            self.course = updated
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
}
