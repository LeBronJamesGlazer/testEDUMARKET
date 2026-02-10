//
//  APIConfig.swift
//  edum_front
//
//  Created by Казбек Ахметов on 02.02.2026.
//

import Foundation

// MARK: - API Configuration
enum APIConfig {

    static let baseURL = "http://127.0.0.1:8000"
    static let apiVersion = "api/v1"

    nonisolated static let fullBaseURL: String = {
        if apiVersion.isEmpty {
            return baseURL
        }
        return "\(baseURL)/\(apiVersion)"
    }()

    nonisolated static let defaultHeaders: [String: String] = [
        "Content-Type": "application/json",
        "Accept": "application/json"
    ]

    static func authHeaders(token: String) -> [String: String] {
        var headers = defaultHeaders
        headers["Authorization"] = "Bearer \(token)"
        return headers
    }
}


// MARK: - Network Error
enum NetworkError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingError(Error)
    case encodingError(Error)
    case serverError(statusCode: Int, message: String?)
    case badRequest(String?)
    case unauthorized
    case forbidden
    case notFound
    case conflict(String?)
    case unknown(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .noData:
            return "No data received"
        case .decodingError(let error):
            return "Decoding error: \(error.localizedDescription)"
        case .encodingError(let error):
            return "Encoding error: \(error.localizedDescription)"
        case .serverError(let statusCode, let message):
            return "Server error (\(statusCode)): \(message ?? "Unknown")"
        case .badRequest(let message):
            return message ?? "Invalid request (400)"
        case .unauthorized:
            return "Unauthorized - please login again"
        case .forbidden:
            return "Access denied - you don't have permission"
        case .notFound:
            return "Resource not found"
        case .conflict(let message):
            return message ?? "Already exists"
        case .unknown(let error):
            return "Unknown error: \(error.localizedDescription)"
        }
    }
}

// MARK: - HTTP Method
enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case patch = "PATCH"
    case put = "PUT"
    case delete = "DELETE"
}
