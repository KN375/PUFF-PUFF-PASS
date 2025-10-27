//
//  ChatListView.swift
//  SecureChat
//

import SwiftUI

struct ChatListView: View {
    @EnvironmentObject var chatViewModel: ChatViewModel
    @State private var searchText = ""
    @State private var showingNewChat = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.09, green: 0.10, blue: 0.10)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Search Bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        
                        TextField("Search", text: $searchText)
                            .foregroundColor(.white)
                        
                        if !searchText.isEmpty {
                            Button(action: { searchText = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .padding()
                    .background(Color(red: 0.14, green: 0.15, blue: 0.16))
                    .cornerRadius(12)
                    .padding()
                    
                    // Chat List
                    if chatViewModel.chats.isEmpty {
                        EmptyChatListView()
                    } else {
                        List {
                            ForEach(filteredChats) { chat in
                                NavigationLink(destination: ChatDetailView(chat: chat)) {
                                    ChatRow(chat: chat)
                                }
                                .listRowBackground(Color(red: 0.09, green: 0.10, blue: 0.10))
                            }
                        }
                        .listStyle(.plain)
                        .refreshable {
                            await chatViewModel.loadChats()
                        }
                    }
                }
            }
            .navigationTitle("Secure Chat")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingNewChat = true }) {
                        Image(systemName: "square.and.pencil")
                            .foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $showingNewChat) {
                NewChatView(isPresented: $showingNewChat)
            }
        }
    }
    
    private var filteredChats: [Chat] {
        if searchText.isEmpty {
            return chatViewModel.chats
        } else {
            return chatViewModel.chats.filter { chat in
                if let name = chat.name {
                    return name.localizedCaseInsensitiveContains(searchText)
                }
                return chat.members.contains { member in
                    member.user.displayName?.localizedCaseInsensitiveContains(searchText) ?? false ||
                    member.user.username.localizedCaseInsensitiveContains(searchText)
                }
            }
        }
    }
}

// MARK: - Chat Row

struct ChatRow: View {
    let chat: Chat
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    
    private var otherUser: User? {
        guard let currentUser = authViewModel.currentUser else { return nil }
        return chat.members.first(where: { $0.userId != currentUser.id })?.user
    }
    
    private var displayName: String {
        if let name = chat.name {
            return name
        }
        return otherUser?.displayName ?? otherUser?.username ?? "Unknown"
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 56, height: 56)
                    .overlay(
                        Text(displayName.prefix(1).uppercased())
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                    )
                
                if otherUser?.isOnline == true {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 14, height: 14)
                        .overlay(
                            Circle()
                                .stroke(Color(red: 0.09, green: 0.10, blue: 0.10), lineWidth: 2)
                        )
                }
            }
            
            // Chat Info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(displayName)
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    if chat.unreadCount > 0 {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 20, height: 20)
                            .overlay(
                                Text("\(chat.unreadCount)")
                                    .font(.caption2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                            )
                    }
                }
                
                HStack {
                    if chat.isSecret {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                    
                    Text("[Encrypted message]")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if let lastMessage = chat.messages.first {
                        Text(lastMessage.createdAt, style: .relative)
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Empty Chat List

struct EmptyChatListView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "message.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.gray)
            
            Text("No chats yet")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            
            Text("Tap the + button to start a new conversation")
                .font(.subheadline)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ChatListView_Previews: PreviewProvider {
    static var previews: some View {
        ChatListView()
            .environmentObject(ChatViewModel())
            .environmentObject(AuthenticationViewModel())
    }
}
