//
//  ChatDetailView.swift
//  SecureChat
//

import SwiftUI

struct ChatDetailView: View {
    let chat: Chat
    @EnvironmentObject var chatViewModel: ChatViewModel
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @State private var messageText = ""
    @State private var isTyping = false
    @State private var typingTimer: Timer?
    @FocusState private var isMessageFieldFocused: Bool
    
    private var otherUser: User? {
        guard let currentUser = authViewModel.currentUser else { return nil }
        return chat.members.first(where: { $0.userId != currentUser.id })?.user
    }
    
    var body: some View {
        ZStack {
            Color(red: 0.09, green: 0.10, blue: 0.10)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(chatViewModel.messages) { message in
                                MessageBubble(message: message)
                                    .id(message.id)
                            }
                            
                            // Typing Indicator
                            if !chatViewModel.typingUsers.isEmpty {
                                TypingIndicator()
                            }
                        }
                        .padding()
                    }
                    .onChange(of: chatViewModel.messages.count) { _ in
                        if let lastMessage = chatViewModel.messages.last {
                            withAnimation {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }
                
                // Message Input
                VStack(spacing: 0) {
                    Divider()
                        .background(Color(red: 0.14, green: 0.15, blue: 0.16))
                    
                    HStack(spacing: 12) {
                        // Text Field
                        TextField("Type a message...", text: $messageText, axis: .vertical)
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color(red: 0.14, green: 0.15, blue: 0.16))
                            .cornerRadius(20)
                            .lineLimit(1...5)
                            .focused($isMessageFieldFocused)
                            .onChange(of: messageText) { newValue in
                                handleTyping()
                            }
                        
                        // Send Button
                        Button(action: sendMessage) {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 32))
                                .foregroundColor(messageText.isEmpty ? .gray : .blue)
                        }
                        .disabled(messageText.isEmpty)
                    }
                    .padding()
                }
                .background(Color(red: 0.09, green: 0.10, blue: 0.10))
            }
        }
        .navigationTitle(chat.name ?? otherUser?.displayName ?? "Chat")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text(chat.name ?? otherUser?.displayName ?? "Chat")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    if chat.isSecret {
                        HStack(spacing: 4) {
                            Image(systemName: "lock.fill")
                                .font(.caption2)
                            Text("Secret Chat")
                                .font(.caption2)
                        }
                        .foregroundColor(.orange)
                    } else if otherUser?.isOnline == true {
                        Text("Online")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
            }
        }
        .task {
            chatViewModel.selectedChat = chat
            await chatViewModel.loadMessages(for: chat.id)
        }
        .onDisappear {
            chatViewModel.selectedChat = nil
            if isTyping {
                chatViewModel.stopTyping(in: chat.id)
            }
        }
    }
    
    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        Task {
            await chatViewModel.sendMessage(text: text, chatId: chat.id)
            messageText = ""
            
            if isTyping {
                chatViewModel.stopTyping(in: chat.id)
                isTyping = false
            }
        }
    }
    
    private func handleTyping() {
        if !isTyping && !messageText.isEmpty {
            chatViewModel.startTyping(in: chat.id)
            isTyping = true
        }
        
        typingTimer?.invalidate()
        typingTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { _ in
            if isTyping {
                chatViewModel.stopTyping(in: chat.id)
                isTyping = false
            }
        }
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: Message
    @EnvironmentObject var chatViewModel: ChatViewModel
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    
    private var isOwnMessage: Bool {
        message.senderId == authViewModel.currentUser?.id
    }
    
    private var decryptedText: String {
        chatViewModel.decryptMessage(message)
    }
    
    var body: some View {
        HStack {
            if isOwnMessage {
                Spacer()
            }
            
            VStack(alignment: isOwnMessage ? .trailing : .leading, spacing: 4) {
                Text(decryptedText)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(isOwnMessage ? Color.blue : Color(red: 0.14, green: 0.15, blue: 0.16))
                    .foregroundColor(.white)
                    .cornerRadius(18)
                
                Text(message.createdAt, style: .time)
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
            
            if !isOwnMessage {
                Spacer()
            }
        }
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var animationAmount = 0.0
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(Color.gray)
                    .frame(width: 8, height: 8)
                    .scaleEffect(animationAmount == Double(index) ? 1.3 : 1.0)
                    .animation(
                        .easeInOut(duration: 0.6)
                        .repeatForever()
                        .delay(Double(index) * 0.2),
                        value: animationAmount
                    )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(red: 0.14, green: 0.15, blue: 0.16))
        .cornerRadius(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            animationAmount = 1.0
        }
    }
}
