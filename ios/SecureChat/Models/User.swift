//
//  User.swift
//  SecureChat
//

import Foundation

struct User: Identifiable, Codable, Hashable {
    let id: String
    let username: String
    let email: String
    var displayName: String?
    var avatar: String?
    var bio: String?
    var publicKey: String
    var isOnline: Bool
    var lastSeen: Date
    var twoFactorEnabled: Bool
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id, username, email, displayName, avatar, bio, publicKey, isOnline, lastSeen, twoFactorEnabled, createdAt
    }
}

struct UserCredentials: Codable {
    let username: String
    let password: String
}

struct SignupCredentials: Codable {
    let username: String
    let email: String
    let password: String
    let displayName: String?
}

struct AuthResponse: Codable {
    let success: Bool
    let user: User
    let token: String
    let privateKey: String?
}
