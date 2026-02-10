//
//  ProviderModels.swift
//  edum_front
//
//  Models for Provider usage (includes private fields like isCorrect)
//

import Foundation

// MARK: - Safe Provider Provider Models

struct ProviderAssessmentQuestion: Codable, Identifiable {
    let id: Int
    let questionText: String
    let explanation: String?
    let orderIndex: Int
    let generatedByAi: Bool?
    let answerOptions: [ProviderOption]
    
    // Explicit CodingKeys without raw values to allow 'convertFromSnakeCase' to do the work.
    // If standard synthesis works (snake_case JSON -> camelCase Property), we don't need raw values.
    // However, to keep it explicit for the reader (or if properties diverge), we can clean it up.
    // Given 'convertFromSnakeCase' is ON:
    // JSON 'question_text' -> Decoder 'questionText' -> Struct 'questionText'. Matches.
    // JSON 'order_index' -> Decoder 'orderIndex' -> Struct 'orderIndex'. Matches.
    // JSON 'generated_by_ai' -> Decoder 'generatedByAi' -> Struct 'generatedByAi'. Matches.
    // JSON 'answer_options' -> Decoder 'answerOptions' -> Struct 'answerOptions'. Matches.
    // So we can remove explicit CodingKeys or keep them without string values.
    // Removing them is cleaner if names match.
}

struct ProviderOption: Codable, Identifiable {
    let id: Int
    let answerText: String
    let isCorrect: Bool
    
    // For encoding check if needed, but normally isCorrect is sent in POST/PUT
}
