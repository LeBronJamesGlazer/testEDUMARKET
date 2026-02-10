//
//  TokenManager.swift
//  edum_front
//
//  Secure token storage using Keychain
//

import Foundation
import Security

// MARK: - Token Manager
/// Manages authentication tokens using Keychain for secure storage
final class TokenManager {
    static let shared = TokenManager()
    
    private let service = "com.edum.app"
    private let tokenKey = "auth_access_token"
    private let userIdKey = "auth_user_id"
    
    private init() {}
    
    // MARK: - Token Storage
    
    var token: String? {
        get { getKeychainValue(for: tokenKey) }
    }
    
    func setToken(_ token: String) {
        setKeychainValue(token, for: tokenKey)
        Logger.logAuth(event: .tokenStored)
    }
    
    func clearToken() {
        deleteKeychainValue(for: tokenKey)
        deleteKeychainValue(for: userIdKey)
        Logger.logAuth(event: .tokenCleared)
    }
    
    // MARK: - User ID Storage
    
    var userId: Int? {
        get {
            guard let value = getKeychainValue(for: userIdKey) else { return nil }
            return Int(value)
        }
    }
    
    func setUserId(_ id: Int) {
        setKeychainValue(String(id), for: userIdKey)
    }
    
    // MARK: - Auth State
    
    var isAuthenticated: Bool {
        token != nil
    }
    
    func authHeaders() -> [String: String]? {
        guard let token = token else { return nil }
        return APIConfig.authHeaders(token: token)
    }
    
    // MARK: - Keychain Operations
    
    private func setKeychainValue(_ value: String, for key: String) {
        // Delete existing value first
        deleteKeychainValue(for: key)
        
        guard let data = value.data(using: .utf8) else { return }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
            print("⚠️ Keychain write error: \(status)")
        }
    }
    
    private func getKeychainValue(for key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        
        return value
    }
    
    private func deleteKeychainValue(for key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        
        SecItemDelete(query as CFDictionary)
    }
}
