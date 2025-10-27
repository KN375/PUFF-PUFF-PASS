# 🔐 Secure Chat - iOS App

Native iOS app with end-to-end encryption, inspired by Telegram and Signal.

## ✨ Features

### 🔒 Security
- **E2E Encryption**: CryptoKit with Curve25519 key agreement
- **Secure Storage**: iOS Keychain for tokens and private keys
- **Secret Chats**: Self-destructing messages
- **JWT Authentication**: Secure token-based auth

### 💬 Chat Features
- Individual encrypted chats
- Real-time messaging via WebSocket
- Typing indicators
- Online/offline status
- Message encryption/decryption
- User search

### 🎨 UI/UX
- SwiftUI modern design
- Dark theme
- Smooth animations
- Native iOS experience
- iPad support (coming soon)
- Mac Catalyst support (coming soon)

## 🛠️ Tech Stack

- **SwiftUI** - Modern declarative UI
- **CryptoKit** - Apple's cryptography framework
- **Combine** - Reactive programming
- **URLSession** - Networking and WebSocket
- **iOS Keychain** - Secure storage
- **iOS 16+** - Latest iOS features

## 📦 Setup

### Requirements
- Xcode 15+
- iOS 16+ device or simulator
- macOS Ventura+ (for development)
- Active backend server (see main README)

### Installation

1. **Open in Xcode**
   ```bash
   cd ios
   open SecureChat.xcodeproj
   ```
   
   Or drag the `ios` folder to Xcode.

2. **Configure Backend URL**
   
   Edit `APIService.swift`:
   ```swift
   private let baseURL = "http://your-server.com" // Change this
   ```
   
   Edit `WebSocketService.swift`:
   ```swift
   private let baseURL = "ws://your-server.com:3001" // Change this
   ```

3. **Build and Run**
   - Select a simulator or device
   - Press `Cmd + R` to build and run

### For Mac (Catalyst)

1. In Xcode, select "My Mac (Designed for iPad)"
2. Build and run

## 📱 Project Structure

```
ios/SecureChat/
├── App/
│   └── SecureChatApp.swift          # Main app entry point
├── Models/
│   ├── User.swift                    # User model
│   ├── Chat.swift                    # Chat model
│   └── Message.swift                 # Message model
├── Views/
│   ├── ContentView.swift             # Root view
│   ├── AuthenticationView.swift     # Login/Signup
│   ├── MainTabView.swift            # Tab navigation
│   ├── ChatListView.swift           # Chat list
│   ├── ChatDetailView.swift         # Message view
│   ├── NewChatView.swift            # New chat creation
│   └── SettingsView.swift           # Settings
├── ViewModels/
│   ├── AuthenticationViewModel.swift # Auth logic
│   └── ChatViewModel.swift          # Chat logic
├── Services/
│   ├── APIService.swift             # REST API
│   ├── WebSocketService.swift      # Real-time messaging
│   ├── CryptoService.swift          # E2E encryption
│   └── KeychainService.swift       # Secure storage
└── Utils/
    └── (Utilities and extensions)
```

## 🔐 Security Implementation

### Key Generation
- Uses Curve25519 for ECDH key agreement
- Private keys stored in iOS Keychain
- Public keys shared with server

### Message Encryption Flow
1. **Sender**: 
   - Performs ECDH with recipient's public key
   - Derives symmetric key using HKDF
   - Encrypts message with AES-GCM
   - Sends encrypted message

2. **Receiver**:
   - Performs ECDH with sender's public key
   - Derives same symmetric key
   - Decrypts message with AES-GCM
   - Displays plaintext

### Secure Storage
- Tokens: iOS Keychain (kSecAttrAccessibleWhenUnlockedThisDeviceOnly)
- Private keys: iOS Keychain (same security level)
- User data: Keychain with JSON encoding

## 🚀 Building for Release

### 1. Update Bundle Identifier
```swift
// In Xcode project settings
Bundle Identifier: com.yourcompany.securechat
```

### 2. Configure Signing
- Select your Development Team
- Configure automatic or manual signing
- Add required capabilities:
  - Keychain Sharing
  - Background Modes (for VoIP)

### 3. Build Configuration
```bash
# Debug
xcodebuild -scheme SecureChat -configuration Debug

# Release
xcodebuild -scheme SecureChat -configuration Release
```

### 4. App Store Submission
- Archive the app (Product > Archive)
- Validate and upload via Xcode Organizer
- Submit for review

## 📋 Requirements Checklist

- [x] E2E encryption with CryptoKit
- [x] Secure authentication
- [x] Real-time messaging
- [x] User search
- [x] Chat list
- [x] Message view with encryption
- [x] Typing indicators
- [x] Secret chats
- [x] Settings screen
- [ ] Group chats
- [ ] Voice calls (WebRTC)
- [ ] Video calls (WebRTC)
- [ ] File sharing
- [ ] Push notifications
- [ ] 2FA
- [ ] iPad optimization
- [ ] Mac Catalyst

## 🐛 Known Issues

1. **WebSocket Connection**: Requires local network permission for localhost
2. **Background Updates**: Needs Background Modes capability for persistent connection
3. **Simulator vs Device**: Some Keychain features differ between simulator and real device

## 💡 Tips

### Debugging
- Use `print()` statements in Services
- Check Network logs in Xcode
- Monitor WebSocket connection in Console

### Testing
- Use iOS Simulator for quick testing
- Test on real device for Keychain and biometrics
- Use multiple simulators for chat testing

### Performance
- Messages are lazy-loaded
- Images should be cached (future enhancement)
- WebSocket auto-reconnects on failure

## 📄 License

MIT License - See main project LICENSE file

## 🙏 Acknowledgments

- Apple's CryptoKit framework
- SwiftUI for modern UI
- Inspired by Telegram and Signal

---

**Note**: This is a demonstration app. For production:
1. Use proper certificate pinning
2. Implement proper error handling
3. Add comprehensive logging
4. Implement retry logic
5. Add offline support
6. Implement proper key backup
7. Add biometric authentication
8. Implement rate limiting
9. Add proper analytics
10. Regular security audits
