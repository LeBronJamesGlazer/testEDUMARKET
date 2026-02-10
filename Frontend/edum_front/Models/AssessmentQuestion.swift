//
//  AssessmentQuestion.swift
//  edum_front
//

import Foundation

// MARK: - Assessment Questions Response
struct AssessmentQuestionsResponse: Codable {
    let assessmentId: Int
    let questions: [AssessmentQuestion]
}

// MARK: - Assessment Question
struct AssessmentQuestion: Codable, Identifiable {
    let id: Int
    let questionText: String
    let orderIndex: Int
    let answerOptions: [AssessmentAnswerOption]
}

// MARK: - Assessment Answer Option
struct AssessmentAnswerOption: Codable, Identifiable {
    let id: Int
    let answerText: String
}

// MARK: - Submit Answers Request
struct SubmitAnswersRequest: Codable {
    let answers: [SubmitAnswerItem]
}

struct SubmitAnswerItem: Codable {
    let questionId: Int
    let answerOptionId: Int
}

// MARK: - Assessment Final Result (POST Response)
struct AssessmentFinalResult: Codable {
    let assessmentId: Int
    let score: Int
    let passed: Bool
    let createdAt: Date
    let results: [AssessmentQuestionResult]
}

// MARK: - Question Result
struct AssessmentQuestionResult: Codable, Identifiable {
    let questionId: Int
    let selectedOptionId: Int
    let isCorrect: Bool
    let correctOptionId: Int? // Optional, for showing correct answer if incorrect
    
    var id: Int { questionId }
}
