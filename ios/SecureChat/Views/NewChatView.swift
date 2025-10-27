//
//  NewChatView.swift
//  SecureChat
//

import SwiftUI

struct NewChatView: View {
    @Binding var isPresented: Bool
    @EnvironmentObject var chatViewModel: ChatViewModel
    @State private var searchText = ""
    @State private var searchResults: [User] = []
    @State private var isSearching = false
    @State private var isSecretChat = false
    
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
                        
                        TextField("Search users...", text: $searchText)
                            .foregroundColor(.white)
                            .onChange(of: searchText) { newValue in
                                Task {
                                    await searchUsers(query: newValue)
                                }
                            }
                        
                        if !searchText.isEmpty {
                            Button(action: {
                                searchText = ""
                                searchResults = []
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .padding()
                    .background(Color(red: 0.14, green: 0.15, blue: 0.16))
                    .cornerRadius(12)
                    .padding()
                    
                    // Secret Chat Toggle
                    Toggle(isOn: $isSecretChat) {
                        HStack {
                            Image(systemName: "lock.shield.fill")
                                .foregroundColor(.orange)
                            Text("Secret Chat")
                                .foregroundColor(.white)
                        }
                    }
                    .padding()
                    .tint(.orange)
                    
                    // Results
                    if isSearching {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if searchResults.isEmpty && !searchText.isEmpty {
                        VStack(spacing: 20) {
                            Image(systemName: "person.crop.circle.badge.questionmark")
                                .font(.system(size: 60))
                                .foregroundColor(.gray)
                            
                            Text("No users found")
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List(searchResults) { user in
                            Button(action: {
                                Task {
                                    await startChat(with: user)
                                }
                            }) {
                                UserRow(user: user)
                            }
                            .listRowBackground(Color(red: 0.09, green: 0.10, blue: 0.10))
                        }
                        .listStyle(.plain)
                    }
                }
            }
            .navigationTitle("New Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                    .foregroundColor(.blue)
                }
            }
        }
    }
    
    private func searchUsers(query: String) async {
        guard query.count >= 2 else {
            searchResults = []
            return
        }
        
        isSearching = true
        
        do {
            searchResults = try await APIService.shared.searchUsers(query: query)
        } catch {
            print("Search error: \(error)")
        }
        
        isSearching = false
    }
    
    private func startChat(with user: User) async {
        await chatViewModel.createChat(with: user.id, isSecret: isSecretChat)
        isPresented = false
    }
}

// MARK: - User Row

struct UserRow: View {
    let user: User
    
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
                    .frame(width: 50, height: 50)
                    .overlay(
                        Text(user.displayName?.prefix(1).uppercased() ?? user.username.prefix(1).uppercased())
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                    )
                
                if user.isOnline {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 12, height: 12)
                        .overlay(
                            Circle()
                                .stroke(Color(red: 0.09, green: 0.10, blue: 0.10), lineWidth: 2)
                        )
                }
            }
            
            // User Info
            VStack(alignment: .leading, spacing: 4) {
                Text(user.displayName ?? user.username)
                    .font(.headline)
                    .foregroundColor(.white)
                
                Text("@\(user.username)")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
        }
        .padding(.vertical, 8)
    }
}
