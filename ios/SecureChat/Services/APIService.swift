//
//  APIService.swift
//  SecureChat
//
//  API service for communicating with backend
//

import Foundation

class APIService {
    static let shared = APIService()
    
    private let baseURL = "http://localhost:3000" // Change to your server URL
    private var authToken: String?
    
    private init() {
        // Load saved token
        self.authToken = KeychainService.shared.getToken()
    }
    
    // MARK: - Authentication
    
    func signup(credentials: SignupCredentials) async throws -> AuthResponse {
        let url = URL(string: "\(baseURL)/api/auth/signup")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(credentials)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
        
        let authResponse = try JSONDecoder().decode(AuthResponse.self, from: data)
        
        // Save token and private key
        self.authToken = authResponse.token
        KeychainService.shared.saveToken(authResponse.token)
        
        if let privateKey = authResponse.privateKey {
            KeychainService.shared.savePrivateKey(privateKey)
        }
        
        return authResponse
    }
    
    func login(credentials: UserCredentials) async throws -> AuthResponse {
        let url = URL(string: "\(baseURL)/api/auth/login")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(credentials)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.invalidCredentials
        }
        
        let authResponse = try JSONDecoder().decode(AuthResponse.self, from: data)
        
        // Save token
        self.authToken = authResponse.token
        KeychainService.shared.saveToken(authResponse.token)
        
        return authResponse
    }
    
    func logout() async throws {
        guard let token = authToken else { return }
        
        let url = URL(string: "\(baseURL)/api/auth/logout")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (_, _) = try await URLSession.shared.data(for: request)
        
        // Clear local data
        self.authToken = nil
        KeychainService.shared.clearAll()
    }
    
    // MARK: - Chats
    
    func getChats() async throws -> [Chat] {
        guard let token = authToken else { throw APIError.notAuthenticated }
        
        let url = URL(string: "\(baseURL)/api/chats")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let chatListResponse = try decoder.decode(ChatListResponse.self, from: data)
        
        return chatListResponse.chats
    }
    
    func createChat(request: CreateChatRequest) async throws -> Chat {
        guard let token = authToken else { throw APIError.notAuthenticated }
        
        let url = URL(string: "\(baseURL)/api/chats")!
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(request)
        
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let chatResponse = try decoder.decode([String: Chat].self, from: data)
        
        guard let chat = chatResponse["chat"] else {
            throw APIError.invalidResponse
        }
        
        return chat
    }
    
    func getMessages(chatId: String, limit: Int = 50, before: String? = nil) async throws -> MessagesResponse {
        guard let token = authToken else { throw APIError.notAuthenticated }
        
        var urlComponents = URLComponents(string: "\(baseURL)/api/chats/\(chatId)/messages")!
        urlComponents.queryItems = [
            URLQueryItem(name: "limit", value: "\(limit)")
        ]
        if let before = before {
            urlComponents.queryItems?.append(URLQueryItem(name: "before", value: before))
        }
        
        var request = URLRequest(url: urlComponents.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let messagesResponse = try decoder.decode(MessagesResponse.self, from: data)
        
        return messagesResponse
    }
    
    // MARK: - Users
    
    func searchUsers(query: String) async throws -> [User] {
        guard let token = authToken else { throw APIError.notAuthenticated }
        
        var urlComponents = URLComponents(string: "\(baseURL)/api/users/search")!
        urlComponents.queryItems = [URLQueryItem(name: "q", value: query)]
        
        var request = URLRequest(url: urlComponents.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let userResponse = try decoder.decode([String: [User]].self, from: data)
        
        return userResponse["users"] ?? []
    }
}

// MARK: - Errors

enum APIError: LocalizedError {
    case notAuthenticated
    case invalidCredentials
    case serverError
    case invalidResponse
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Not authenticated"
        case .invalidCredentials:
            return "Invalid username or password"
        case .serverError:
            return "Server error occurred"
        case .invalidResponse:
            return "Invalid server response"
        case .networkError:
            return "Network connection error"
        }
    }
}
