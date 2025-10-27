//
//  WebSocketService.swift
//  SecureChat
//
//  Real-time messaging via WebSocket
//

import Foundation

class WebSocketService: NSObject, ObservableObject {
    static let shared = WebSocketService()
    
    @Published var isConnected = false
    @Published var receivedMessage: Message?
    @Published var typingUpdate: (chatId: String, userId: String, isTyping: Bool)?
    @Published var userOnline: (userId: String, username: String)?
    @Published var userOffline: (userId: String, username: String)?
    
    private var webSocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession!
    private let baseURL = "ws://localhost:3001" // Change to your WebSocket server URL
    
    override private init() {
        super.init()
        urlSession = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
    }
    
    // MARK: - Connection
    
    func connect(token: String) {
        guard let url = URL(string: baseURL) else { return }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        webSocketTask = urlSession.webSocketTask(with: request)
        webSocketTask?.resume()
        
        receiveMessage()
        
        // Send auth message
        sendAuthMessage(token: token)
        
        isConnected = true
    }
    
    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        isConnected = false
    }
    
    // MARK: - Send Messages
    
    private func sendAuthMessage(token: String) {
        let authMessage: [String: Any] = [
            "type": "auth",
            "token": token
        ]
        
        send(message: authMessage)
    }
    
    func sendMessage(chatId: String, encryptedContent: String, type: String = "text", replyToId: String? = nil) {
        let message: [String: Any] = [
            "type": "message:send",
            "data": [
                "chatId": chatId,
                "encryptedContent": encryptedContent,
                "type": type,
                "replyToId": replyToId as Any
            ]
        ]
        
        send(message: message)
    }
    
    func sendTypingStart(chatId: String) {
        let message: [String: Any] = [
            "type": "typing:start",
            "data": ["chatId": chatId]
        ]
        
        send(message: message)
    }
    
    func sendTypingStop(chatId: String) {
        let message: [String: Any] = [
            "type": "typing:stop",
            "data": ["chatId": chatId]
        ]
        
        send(message: message)
    }
    
    func sendMessageRead(chatId: String, messageId: String) {
        let message: [String: Any] = [
            "type": "message:read",
            "data": [
                "chatId": chatId,
                "messageId": messageId
            ]
        ]
        
        send(message: message)
    }
    
    // MARK: - Private Methods
    
    private func send(message: [String: Any]) {
        guard let jsonData = try? JSONSerialization.data(withJSONObject: message),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            return
        }
        
        let message = URLSessionWebSocketTask.Message.string(jsonString)
        webSocketTask?.send(message) { error in
            if let error = error {
                print("WebSocket send error: \(error)")
            }
        }
    }
    
    private func receiveMessage() {
        webSocketTask?.receive { [weak self] result in
            switch result {
            case .success(let message):
                switch message {
                case .string(let text):
                    self?.handleReceivedMessage(text)
                case .data(let data):
                    if let text = String(data: data, encoding: .utf8) {
                        self?.handleReceivedMessage(text)
                    }
                @unknown default:
                    break
                }
                
                // Continue listening
                self?.receiveMessage()
                
            case .failure(let error):
                print("WebSocket receive error: \(error)")
                self?.isConnected = false
            }
        }
    }
    
    private func handleReceivedMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String else {
            return
        }
        
        switch type {
        case "message:new":
            if let messageData = json["data"] as? [String: Any],
               let messageJson = try? JSONSerialization.data(withJSONObject: messageData) {
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                if let message = try? decoder.decode(Message.self, from: messageJson) {
                    DispatchQueue.main.async {
                        self.receivedMessage = message
                    }
                }
            }
            
        case "typing:update":
            if let data = json["data"] as? [String: Any],
               let chatId = data["chatId"] as? String,
               let userId = data["userId"] as? String,
               let isTyping = data["isTyping"] as? Bool {
                DispatchQueue.main.async {
                    self.typingUpdate = (chatId, userId, isTyping)
                }
            }
            
        case "user:online":
            if let data = json["data"] as? [String: Any],
               let userId = data["userId"] as? String,
               let username = data["username"] as? String {
                DispatchQueue.main.async {
                    self.userOnline = (userId, username)
                }
            }
            
        case "user:offline":
            if let data = json["data"] as? [String: Any],
               let userId = data["userId"] as? String,
               let username = data["username"] as? String {
                DispatchQueue.main.async {
                    self.userOffline = (userId, username)
                }
            }
            
        default:
            break
        }
    }
}

// MARK: - URLSessionWebSocketDelegate

extension WebSocketService: URLSessionWebSocketDelegate {
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        print("WebSocket connected")
        isConnected = true
    }
    
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        print("WebSocket disconnected")
        isConnected = false
    }
}
