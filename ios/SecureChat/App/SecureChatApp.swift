//
//  SecureChatApp.swift
//  SecureChat
//
//  A secure E2E encrypted messaging app inspired by Telegram and Signal
//

import SwiftUI

@main
struct SecureChatApp: App {
    @StateObject private var authViewModel = AuthenticationViewModel()
    @StateObject private var chatViewModel = ChatViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authViewModel)
                .environmentObject(chatViewModel)
                .preferredColorScheme(.dark)
        }
    }
}
