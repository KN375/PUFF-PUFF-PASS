//
//  SettingsView.swift
//  SecureChat
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @EnvironmentObject var chatViewModel: ChatViewModel
    @State private var showingLogoutAlert = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.09, green: 0.10, blue: 0.10)
                    .ignoresSafeArea()
                
                List {
                    // Profile Section
                    Section {
                        if let user = authViewModel.currentUser {
                            HStack(spacing: 16) {
                                // Avatar
                                Circle()
                                    .fill(LinearGradient(
                                        colors: [.blue, .purple],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ))
                                    .frame(width: 70, height: 70)
                                    .overlay(
                                        Text(user.displayName?.prefix(1).uppercased() ?? user.username.prefix(1).uppercased())
                                            .font(.largeTitle)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.white)
                                    )
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(user.displayName ?? user.username)
                                        .font(.title3)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.white)
                                    
                                    Text("@\(user.username)")
                                        .font(.subheadline)
                                        .foregroundColor(.gray)
                                    
                                    if let bio = user.bio {
                                        Text(bio)
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                            .lineLimit(2)
                                    }
                                }
                            }
                            .padding(.vertical, 8)
                        }
                    }
                    .listRowBackground(Color(red: 0.14, green: 0.15, blue: 0.16))
                    
                    // Security Section
                    Section(header: Text("Security").foregroundColor(.gray)) {
                        HStack {
                            Image(systemName: "lock.shield.fill")
                                .foregroundColor(.blue)
                            Text("End-to-End Encryption")
                                .foregroundColor(.white)
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        }
                        
                        Button(action: {}) {
                            HStack {
                                Image(systemName: "key.fill")
                                    .foregroundColor(.blue)
                                Text("Backup Private Key")
                                    .foregroundColor(.white)
                            }
                        }
                        
                        if authViewModel.currentUser?.twoFactorEnabled == true {
                            HStack {
                                Image(systemName: "number.circle.fill")
                                    .foregroundColor(.blue)
                                Text("Two-Factor Authentication")
                                    .foregroundColor(.white)
                                Spacer()
                                Text("Enabled")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            }
                        }
                    }
                    .listRowBackground(Color(red: 0.14, green: 0.15, blue: 0.16))
                    
                    // Preferences Section
                    Section(header: Text("Preferences").foregroundColor(.gray)) {
                        HStack {
                            Image(systemName: "bell.fill")
                                .foregroundColor(.blue)
                            Text("Notifications")
                                .foregroundColor(.white)
                        }
                        
                        HStack {
                            Image(systemName: "paintbrush.fill")
                                .foregroundColor(.blue)
                            Text("Appearance")
                                .foregroundColor(.white)
                        }
                        
                        HStack {
                            Image(systemName: "globe")
                                .foregroundColor(.blue)
                            Text("Language")
                                .foregroundColor(.white)
                            Spacer()
                            Text("English")
                                .foregroundColor(.gray)
                        }
                    }
                    .listRowBackground(Color(red: 0.14, green: 0.15, blue: 0.16))
                    
                    // About Section
                    Section(header: Text("About").foregroundColor(.gray)) {
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.blue)
                            Text("Version")
                                .foregroundColor(.white)
                            Spacer()
                            Text("1.0.0")
                                .foregroundColor(.gray)
                        }
                        
                        Button(action: {}) {
                            HStack {
                                Image(systemName: "doc.text.fill")
                                    .foregroundColor(.blue)
                                Text("Privacy Policy")
                                    .foregroundColor(.white)
                            }
                        }
                        
                        Button(action: {}) {
                            HStack {
                                Image(systemName: "checkmark.shield.fill")
                                    .foregroundColor(.blue)
                                Text("Terms of Service")
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .listRowBackground(Color(red: 0.14, green: 0.15, blue: 0.16))
                    
                    // Logout Section
                    Section {
                        Button(action: { showingLogoutAlert = true }) {
                            HStack {
                                Spacer()
                                Text("Log Out")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.red)
                                Spacer()
                            }
                        }
                    }
                    .listRowBackground(Color(red: 0.14, green: 0.15, blue: 0.16))
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .alert("Log Out", isPresented: $showingLogoutAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Log Out", role: .destructive) {
                    Task {
                        await authViewModel.logOut()
                    }
                }
            } message: {
                Text("Are you sure you want to log out?")
            }
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
            .environmentObject(AuthenticationViewModel())
            .environmentObject(ChatViewModel())
    }
}
