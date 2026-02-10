//
//  APIClient.swift
//  edum_front
//
//  Created by Казбек Ахметов on 02.02.2026.
//

import Foundation
import os.log

// MARK: - API Client
/// Base networking client with async/await
actor APIClient {
    static let shared = APIClient()
    
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    private let logger = os.Logger(subsystem: "com.edumarket.api", category: "APIClient")
    
    // Cached values to avoid actor isolation issues
    private let baseURL: String
    private let headers: [String: String]
    
    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
        
        self.decoder = JSONDecoder()
        self.decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder.dateDecodingStrategy = .iso8601
        
        self.encoder = JSONEncoder()
        self.encoder.keyEncodingStrategy = .convertToSnakeCase
        self.encoder.dateEncodingStrategy = .iso8601
        
        // Cache these values at init to avoid actor isolation issues
        self.baseURL = APIConfig.fullBaseURL
        self.headers = APIConfig.defaultHeaders
        
        // Log decoder config at init
        print("🔧 [APIClient] Initialized with baseURL: \(self.baseURL)")
        print("🔧 [APIClient] Decoder keyDecodingStrategy: convertFromSnakeCase")
        print("🔧 [APIClient] Decoder dateDecodingStrategy: iso8601")
    }

    // MARK: - Public API
    
    func get<T: Decodable>(
        path: String,
        queryItems: [URLQueryItem]? = nil,
        headers: [String: String]? = nil
    ) async throws -> T {
        let request = try buildRequest(
            path: path,
            method: .get,
            queryItems: queryItems,
            headers: headers
        )
        return try await perform(request, expectedType: T.self)
    }

    func post<T: Decodable, B: Encodable>(
        path: String,
        body: B,
        headers: [String: String]? = nil
    ) async throws -> T {
        var request = try buildRequest(
            path: path,
            method: .post,
            headers: headers
        )
        request.httpBody = try encodeBody(body)
        
        // Log request body
        if let bodyData = request.httpBody {
            logRequestBody(bodyData)
        }
        
        return try await perform(request, expectedType: T.self)
    }

    func post<B: Encodable>(
        path: String,
        body: B,
        headers: [String: String]? = nil,
        customSession: URLSession? = nil
    ) async throws {
        var request = try buildRequest(
            path: path,
            method: .post,
            headers: headers
        )
        request.httpBody = try encodeBody(body)
        
        // Log request body
        if let bodyData = request.httpBody {
            logRequestBody(bodyData)
        }
        
        try await performVoid(request, customSession: customSession)
    }

    func put<T: Decodable, B: Encodable>(
        path: String,
        body: B,
        headers: [String: String]? = nil
    ) async throws -> T {
        var request = try buildRequest(
            path: path,
            method: .put,
            headers: headers
        )
        request.httpBody = try encodeBody(body)
        
        // Log request body
        if let bodyData = request.httpBody {
            logRequestBody(bodyData)
        }
        
        return try await perform(request, expectedType: T.self)
    }

    func patch<T: Decodable, B: Encodable>(
        path: String,
        body: B,
        headers: [String: String]? = nil
    ) async throws -> T {
        var request = try buildRequest(
            path: path,
            method: .patch,
            headers: headers
        )
        request.httpBody = try encodeBody(body)
        
        // Log request body
        if let bodyData = request.httpBody {
            logRequestBody(bodyData)
        }
        
        return try await perform(request, expectedType: T.self)
    }

    func delete(
        path: String,
        headers: [String: String]? = nil
    ) async throws {
        let request = try buildRequest(
            path: path,
            method: .delete,
            headers: headers
        )
        try await performVoid(request)
    }

    // MARK: - Private Helpers
    
    private func buildRequest(
        path: String,
        method: HTTPMethod,
        queryItems: [URLQueryItem]? = nil,
        headers: [String: String]? = nil
    ) throws -> URLRequest {
        guard var components = URLComponents(string: baseURL + path) else {
            throw NetworkError.invalidURL
        }

        components.queryItems = queryItems?.isEmpty == false ? queryItems : nil

        guard let url = components.url else {
            throw NetworkError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.cachePolicy = .reloadIgnoringLocalCacheData

        self.headers.forEach {
            request.setValue($0.value, forHTTPHeaderField: $0.key)
        }

        headers?.forEach {
            request.setValue($0.value, forHTTPHeaderField: $0.key)
        }

        return request
    }

    private func encodeBody<B: Encodable>(_ body: B) throws -> Data {
        try encoder.encode(body)
    }
    
    // MARK: - Logging Helpers
    
    private func logRequestBody(_ data: Data) {
        print("📤 [REQUEST BODY] Size: \(data.count) bytes")
        if let bodyString = String(data: data, encoding: .utf8) {
            print("📤 [REQUEST BODY] Content: \(bodyString)")
        }
    }
    
    private func logResponseDetails(
        request: URLRequest,
        response: URLResponse?,
        data: Data
    ) {
        let method = request.httpMethod ?? "?"
        let url = request.url?.absoluteString ?? "?"
        
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        print("📥 [RESPONSE] \(method) \(url)")
        
        // HTTP Status
        if let httpResponse = response as? HTTPURLResponse {
            print("📥 [STATUS CODE] \(httpResponse.statusCode)")
            
            // Response Headers
            print("📥 [RESPONSE HEADERS]")
            for (key, value) in httpResponse.allHeaderFields {
                print("   \(key): \(value)")
            }
            
            // Content-Length check
            if let contentLength = httpResponse.allHeaderFields["Content-Length"] as? String {
                print("📥 [Content-Length Header] \(contentLength)")
            } else {
                print("⚠️ [Content-Length Header] NOT PRESENT")
            }
        } else {
            print("⚠️ [RESPONSE] Not an HTTPURLResponse")
        }
        
        // Response Body
        print("📥 [RESPONSE BODY] Size: \(data.count) bytes")
        
        if data.isEmpty {
            print("🚨 [RESPONSE BODY] EMPTY! This will cause decoding to fail.")
        } else if let bodyString = String(data: data, encoding: .utf8) {
            print("📥 [RESPONSE BODY] Content: \(bodyString)")
        } else {
            print("⚠️ [RESPONSE BODY] Could not decode as UTF-8 string")
            print("📥 [RESPONSE BODY] Raw bytes: \(data.map { String(format: "%02x", $0) }.joined())")
        }
        
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    }
    
    private func logDecodingError<T>(
        type: T.Type,
        data: Data,
        error: Error
    ) {
        print("🚨🚨🚨 [DECODING FAILED] 🚨🚨🚨")
        print("🚨 [Expected Type] \(String(describing: type))")
        print("🚨 [Data Size] \(data.count) bytes")
        
        if data.isEmpty {
            print("🚨 [ROOT CAUSE] Response body is EMPTY - nothing to decode!")
        } else if let bodyString = String(data: data, encoding: .utf8) {
            print("🚨 [Raw Body] \(bodyString)")
        }
        
        // Detailed error info
        if let decodingError = error as? DecodingError {
            switch decodingError {
            case .keyNotFound(let key, let context):
                print("🚨 [Error] Key not found: '\(key.stringValue)'")
                print("🚨 [Context] \(context.debugDescription)")
                print("🚨 [Path] \(context.codingPath.map { $0.stringValue }.joined(separator: "."))")
            case .typeMismatch(let type, let context):
                print("🚨 [Error] Type mismatch: expected \(type)")
                print("🚨 [Context] \(context.debugDescription)")
                print("🚨 [Path] \(context.codingPath.map { $0.stringValue }.joined(separator: "."))")
            case .valueNotFound(let type, let context):
                print("🚨 [Error] Value not found for type: \(type)")
                print("🚨 [Context] \(context.debugDescription)")
                print("🚨 [Path] \(context.codingPath.map { $0.stringValue }.joined(separator: "."))")
            case .dataCorrupted(let context):
                print("🚨 [Error] Data corrupted")
                print("🚨 [Context] \(context.debugDescription)")
                print("🚨 [Path] \(context.codingPath.map { $0.stringValue }.joined(separator: "."))")
            @unknown default:
                print("🚨 [Error] Unknown decoding error: \(decodingError)")
            }
        } else {
            print("🚨 [Error] \(error.localizedDescription)")
        }
        
        print("🚨🚨🚨 [END DECODING ERROR] 🚨🚨🚨")
    }

    private func perform<T: Decodable>(_ request: URLRequest, expectedType: T.Type) async throws -> T {
        let method = request.httpMethod ?? "GET"
        let path = request.url?.path ?? ""
        
        print("📤 [REQUEST] \(method) \(request.url?.absoluteString ?? "")")
        print("📤 [REQUEST HEADERS]")
        request.allHTTPHeaderFields?.forEach { print("   \($0.key): \($0.value)") }
        
        do {
            let (data, response) = try await session.data(for: request)
            
            // CRITICAL: Log everything about the response
            logResponseDetails(request: request, response: response, data: data)
            
            // Validate HTTP status
            try validateResponse(response, data: data)
            
            // Attempt decoding
            do {
                let decoded = try decoder.decode(T.self, from: data)
                print("✅ [DECODE SUCCESS] Type: \(String(describing: T.self))")
                return decoded
            } catch {
                // CRITICAL: Log decoding failure with full details
                logDecodingError(type: T.self, data: data, error: error)
                throw error
            }
            
        } catch {
            print("❌ [REQUEST FAILED] \(method) \(path)")
            print("❌ [ERROR] \(error)")
            throw error
        }
    }

    private func performVoid(_ request: URLRequest, customSession: URLSession? = nil) async throws {
        let method = request.httpMethod ?? "GET"
        let path = request.url?.path ?? ""
        
        print("📤 [REQUEST] \(method) \(request.url?.absoluteString ?? "")")
        
        do {
            let (data, response) = try await (customSession ?? session).data(for: request)
            
            // Log response details
            logResponseDetails(request: request, response: response, data: data)
            
            try validateResponse(response, data: data)
            
            print("✅ [REQUEST SUCCESS] \(method) \(path)")
        } catch {
            print("❌ [REQUEST FAILED] \(method) \(path)")
            print("❌ [ERROR] \(error)")
            throw error
        }
    }

    private func validateResponse(_ response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.unknown(NSError(domain: "Invalid response", code: -1))
        }

        switch httpResponse.statusCode {
        case 200...299:
            return
        case 400:
            let message = String(data: data, encoding: .utf8)
            throw NetworkError.badRequest(message)
        case 401:
            throw NetworkError.unauthorized
        case 403:
            throw NetworkError.forbidden
        case 404:
            throw NetworkError.notFound
        case 409:
            let message = String(data: data, encoding: .utf8)
            throw NetworkError.conflict(message)
        default:
            let message = String(data: data, encoding: .utf8)
            throw NetworkError.serverError(
                statusCode: httpResponse.statusCode,
                message: message
            )
        }
    }
}
