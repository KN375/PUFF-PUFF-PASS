//
//  KeychainService.swift
//  SecureChat
//
//  Secure storage for tokens and keys using iOS Keychain
//

import Foundation
import Security

class KeychainService {
    static let shared = KeychainService()
    
    private let tokenKey = "auth_token"
    private let privateKeyKey = "private_key"
    private let userKey = "current_user"
    
    private init() {}
    
    // MARK: - Token Management
    
    func saveToken(_ token: String) {
        save(token, forKey: tokenKey)
    }
    
    func getToken() -> String? {
        return get(forKey: tokenKey)
    }
    
    func deleteToken() {
        delete(forKey: tokenKey)
    }
    
    // MARK: - Private Key Management
    
    func savePrivateKey(_ privateKey: String) {
        save(privateKey, forKey: privateKeyKey)
    }
    
    func getPrivateKey() -> String? {
        return get(forKey: privateKeyKey)
    }
    
    func deletePrivateKey() {
        delete(forKey: privateKeyKey)
    }
    
    // MARK: - User Data
    
    func saveUser(_ user: User) {
        if let encoded = try? JSONEncoder().encode(user),
           let jsonString = String(data: encoded, encoding: .utf8) {
            save(jsonString, forKey: userKey)
        }
    }
    
    func getUser() -> User? {
        guard let jsonString = get(forKey: userKey),
              let data = jsonString.data(using: .utf8) else {
            return nil
        }
        
        return try? JSONDecoder().decode(User.self, from: data)
    }
    
    func deleteUser() {
        delete(forKey: userKey)
    }
    
    // MARK: - Clear All
    
    func clearAll() {
        deleteToken()
        deletePrivateKey()
        deleteUser()
    }
    
    // MARK: - Private Keychain Operations
    
    private func save(_ value: String, forKey key: String) {
        guard let data = value.data(using: .utf8) else { return }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        // Delete any existing item
        SecItemDelete(query as CFDictionary)
        
        // Add new item
        let status = SecItemAdd(query as CFDictionary, nil)
        
        if status != errSecSuccess {
            print("Keychain save error: \(status)")
        }
    }
    
    private func get(forKey key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var dataTypeRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)
        
        if status == errSecSuccess,
           let data = dataTypeRef as? Data,
           let value = String(data: data, encoding: .utf8) {
            return value
        }
        
        return nil
    }
    
    private func delete(forKey key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        
        SecItemDelete(query as CFDictionary)
    }
}
