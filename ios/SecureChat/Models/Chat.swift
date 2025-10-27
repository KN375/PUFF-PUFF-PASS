//
//  Chat.swift
//  SecureChat
//

import Foundation

struct Chat: Identifiable, Codable, Hashable {
    let id: String
    let type: ChatType
    var name: String?
    var avatar: String?
    let isSecret: Bool
    var selfDestructTimer: Int?
    let createdAt: Date
    let updatedAt: Date
    var members: [ChatMember]
    var messages: [Message]
    var unreadCount: Int
    
    enum ChatType: String, Codable {
        case individual
        case group
        case secret
    }
}

struct ChatMember: Identifiable, Codable, Hashable {
    let id: String
    let chatId: String
    let userId: String
    let role: String
    let isMuted: Bool
    let isPinned: Bool
    let joinedAt: Date
    let lastReadAt: Date
    let user: User
}

struct CreateChatRequest: Codable {
    let type: String
    let recipientId: String?
    let memberIds: [String]?
    let name: String?
    let isSecret: Bool?
    let selfDestructTimer: Int?
}

struct ChatListResponse: Codable {
    let chats: [Chat]
}
