//
//  AuthenticationViewModel.swift
//  SecureChat
//

import Foundation
import SwiftUI

@MainActor
class AuthenticationViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    init() {
        // Check if user is already logged in
        if let user = KeychainService.shared.getUser(),
           KeychainService.shared.getToken() != nil {
            self.currentUser = user
            self.isAuthenticated = true
            
            // Connect WebSocket
            if let token = KeychainService.shared.getToken() {
                WebSocketService.shared.connect(token: token)
            }
        }
    }
    
    // MARK: - Sign Up
    
    func signUp(username: String, email: String, password: String, displayName: String?) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let credentials = SignupCredentials(
                username: username,
                email: email,
                password: password,
                displayName: displayName
            )
            
            let response = try await APIService.shared.signup(credentials: credentials)
            
            self.currentUser = response.user
            self.isAuthenticated = true
            
            // Save user data
            KeychainService.shared.saveUser(response.user)
            
            // Connect WebSocket
            WebSocketService.shared.connect(token: response.token)
            
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    // MARK: - Log In
    
    func logIn(username: String, password: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let credentials = UserCredentials(username: username, password: password)
            let response = try await APIService.shared.login(credentials: credentials)
            
            self.currentUser = response.user
            self.isAuthenticated = true
            
            // Save user data
            KeychainService.shared.saveUser(response.user)
            
            // Connect WebSocket
            WebSocketService.shared.connect(token: response.token)
            
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    // MARK: - Log Out
    
    func logOut() async {
        isLoading = true
        
        do {
            try await APIService.shared.logout()
            
            // Disconnect WebSocket
            WebSocketService.shared.disconnect()
            
            // Clear local data
            self.currentUser = nil
            self.isAuthenticated = false
            
        } catch {
            print("Logout error: \(error)")
        }
        
        isLoading = false
    }
}
