//
//  MainTabView.swift
//  SecureChat
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var chatViewModel: ChatViewModel
    
    var body: some View {
        TabView {
            ChatListView()
                .tabItem {
                    Label("Chats", systemImage: "message.fill")
                }
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .task {
            await chatViewModel.loadChats()
        }
    }
}
