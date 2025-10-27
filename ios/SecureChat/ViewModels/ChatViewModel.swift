//
//  ChatViewModel.swift
//  SecureChat
//

import Foundation
import SwiftUI
import Combine

@MainActor
class ChatViewModel: ObservableObject {
    @Published var chats: [Chat] = []
    @Published var selectedChat: Chat?
    @Published var messages: [Message] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var typingUsers: Set<String> = []
    
    private var cancellables = Set<AnyCancellable>()
    private let webSocketService = WebSocketService.shared
    
    init() {
        observeWebSocket()
    }
    
    // MARK: - Observe WebSocket
    
    private func observeWebSocket() {
        // New messages
        webSocketService.$receivedMessage
            .compactMap { $0 }
            .sink { [weak self] message in
                self?.handleNewMessage(message)
            }
            .store(in: &cancellables)
        
        // Typing updates
        webSocketService.$typingUpdate
            .compactMap { $0 }
            .sink { [weak self] (chatId, userId, isTyping) in
                self?.handleTypingUpdate(chatId: chatId, userId: userId, isTyping: isTyping)
            }
            .store(in: &cancellables)
        
        // User online/offline
        webSocketService.$userOnline
            .compactMap { $0 }
            .sink { [weak self] (userId, _) in
                self?.updateUserOnlineStatus(userId: userId, isOnline: true)
            }
            .store(in: &cancellables)
        
        webSocketService.$userOffline
            .compactMap { $0 }
            .sink { [weak self] (userId, _) in
                self?.updateUserOnlineStatus(userId: userId, isOnline: false)
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Load Chats
    
    func loadChats() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let loadedChats = try await APIService.shared.getChats()
            self.chats = loadedChats.sorted { $0.updatedAt > $1.updatedAt }
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    // MARK: - Load Messages
    
    func loadMessages(for chatId: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await APIService.shared.getMessages(chatId: chatId)
            self.messages = response.messages
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    // MARK: - Create Chat
    
    func createChat(with userId: String, isSecret: Bool = false) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let request = CreateChatRequest(
                type: isSecret ? "secret" : "individual",
                recipientId: userId,
                memberIds: nil,
                name: nil,
                isSecret: isSecret,
                selfDestructTimer: isSecret ? 60 : nil
            )
            
            let chat = try await APIService.shared.createChat(request: request)
            
            // Check if chat already exists
            if !chats.contains(where: { $0.id == chat.id }) {
                self.chats.insert(chat, at: 0)
            }
            
            self.selectedChat = chat
            
            // Load messages
            await loadMessages(for: chat.id)
            
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    // MARK: - Send Message
    
    func sendMessage(text: String, chatId: String) async {
        guard let currentUser = KeychainService.shared.getUser(),
              let privateKey = KeychainService.shared.getPrivateKey(),
              let chat = chats.first(where: { $0.id == chatId }),
              let recipient = chat.members.first(where: { $0.userId != currentUser.id })?.user else {
            return
        }
        
        do {
            // Encrypt message
            let encryptedContent = try CryptoService.shared.encryptMessage(
                text,
                recipientPublicKey: recipient.publicKey,
                senderPrivateKey: privateKey
            )
            
            // Send via WebSocket
            webSocketService.sendMessage(
                chatId: chatId,
                encryptedContent: encryptedContent,
                type: "text"
            )
            
        } catch {
            print("Failed to send message: \(error)")
            self.errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Typing Indicators
    
    func startTyping(in chatId: String) {
        webSocketService.sendTypingStart(chatId: chatId)
    }
    
    func stopTyping(in chatId: String) {
        webSocketService.sendTypingStop(chatId: chatId)
    }
    
    // MARK: - Decrypt Message
    
    func decryptMessage(_ message: Message) -> String {
        guard let privateKey = KeychainService.shared.getPrivateKey() else {
            return "[Encrypted]"
        }
        
        do {
            let decrypted = try CryptoService.shared.decryptMessage(
                message.encryptedContent,
                senderPublicKey: message.sender.publicKey,
                recipientPrivateKey: privateKey
            )
            return decrypted
        } catch {
            print("Decryption error: \(error)")
            return "[Decryption failed]"
        }
    }
    
    // MARK: - Private Handlers
    
    private func handleNewMessage(_ message: Message) {
        // Add to messages if this is the selected chat
        if message.chatId == selectedChat?.id {
            if !messages.contains(where: { $0.id == message.id }) {
                messages.append(message)
            }
        }
        
        // Update chat list
        if let index = chats.firstIndex(where: { $0.id == message.chatId }) {
            var updatedChat = chats[index]
            updatedChat.messages = [message]
            updatedChat.unreadCount += 1
            
            chats.remove(at: index)
            chats.insert(updatedChat, at: 0)
        }
    }
    
    private func handleTypingUpdate(chatId: String, userId: String, isTyping: Bool) {
        guard chatId == selectedChat?.id else { return }
        
        if isTyping {
            typingUsers.insert(userId)
        } else {
            typingUsers.remove(userId)
        }
    }
    
    private func updateUserOnlineStatus(userId: String, isOnline: Bool) {
        for (index, chat) in chats.enumerated() {
            var updatedChat = chat
            var membersChanged = false
            
            for (memberIndex, member) in chat.members.enumerated() {
                if member.userId == userId {
                    var updatedUser = member.user
                    updatedUser.isOnline = isOnline
                    updatedUser.lastSeen = Date()
                    
                    var updatedMember = member
                    updatedMember.user = updatedUser
                    
                    updatedChat.members[memberIndex] = updatedMember
                    membersChanged = true
                }
            }
            
            if membersChanged {
                chats[index] = updatedChat
                
                if selectedChat?.id == chat.id {
                    selectedChat = updatedChat
                }
            }
        }
    }
}
