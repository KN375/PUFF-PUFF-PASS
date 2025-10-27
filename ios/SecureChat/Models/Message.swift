//
//  Message.swift
//  SecureChat
//

import Foundation

struct Message: Identifiable, Codable, Hashable {
    let id: String
    let chatId: String
    let senderId: String
    let encryptedContent: String
    let type: MessageType
    let replyToId: String?
    let isSecret: Bool
    let selfDestructAt: Date?
    var hasBeenRead: Bool
    let fileUrl: String?
    let fileName: String?
    let fileSize: Int?
    let fileMimeType: String?
    var isEdited: Bool
    var isDeleted: Bool
    let createdAt: Date
    let updatedAt: Date
    let sender: User
    let replyTo: Message?
    
    enum MessageType: String, Codable {
        case text
        case image
        case video
        case audio
        case file
        case call
    }
    
    enum CodingKeys: String, CodingKey {
        case id, chatId, senderId, encryptedContent, type, replyToId, isSecret
        case selfDestructAt, hasBeenRead, fileUrl, fileName, fileSize, fileMimeType
        case isEdited, isDeleted, createdAt, updatedAt, sender, replyTo
    }
}

struct MessagesResponse: Codable {
    let messages: [Message]
    let hasMore: Bool
}

struct SendMessageRequest: Codable {
    let chatId: String
    let encryptedContent: String
    let type: String
    let replyToId: String?
}
