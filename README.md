# 🔐 Secure Chat - E2E Encrypted Messaging Platform

A world-class secure chat and calling platform with end-to-end encryption, inspired by Telegram and Signal.

## 📱 Platforms

### iOS Native App (Swift + SwiftUI)
Native iPhone app with full E2E encryption
- **Location**: `/ios` directory
- **Details**: See [iOS README](ios/README.md)
- **Requirements**: iOS 16+, Xcode 15+

### Web App (React + Remix)
Web-based chat application
- **Location**: `/app` directory
- **Tech**: React 18, Remix, TypeScript, Tailwind CSS

## ✨ Key Features

### 🔒 World-Class Security
- **End-to-End Encryption**: 
  - iOS: CryptoKit with Curve25519 + AES-GCM
  - Web: libsodium (NaCl) with public-key cryptography
- **Secret Chats**: Self-destructing messages with screenshot protection
- **Secure Storage**: 
  - iOS: Keychain Services
  - Web: LocalStorage with encryption
- **JWT Authentication**: Secure token-based sessions
- **Session Management**: Auto-cleanup and device tracking

### 💬 Chat Features
- **Individual Chats**: One-on-one encrypted conversations
- **Group Chats**: Multi-user encrypted chats (coming soon)
- **Real-time Messaging**: Instant delivery via WebSocket
- **Typing Indicators**: See when someone is typing
- **Online Status**: Real-time user presence
- **Message History**: Encrypted message storage
- **Read Receipts**: Message delivery confirmation
- **User Search**: Find and connect with users

### 📞 Calling Features (Coming Soon)
- **Voice Calls**: E2E encrypted audio via WebRTC + CallKit
- **Video Calls**: Encrypted video conferencing
- **Screen Sharing**: Secure screen sharing

### 🎨 Beautiful UI/UX
- **iOS**: Native SwiftUI with dark theme
- **Web**: Modern dark theme inspired by Telegram
- **Responsive**: Optimized for all screen sizes
- **Smooth Animations**: Beautiful transitions and effects
- **Intuitive**: Easy to use interface

## 🛠️ Tech Stack

### iOS App
- **UI**: SwiftUI
- **Encryption**: CryptoKit (Curve25519, AES-GCM)
- **Storage**: iOS Keychain
- **Networking**: URLSession + WebSocket
- **Architecture**: MVVM with Combine

### Backend
- **Runtime**: Node.js 18+
- **Framework**: Remix (Full-stack)
- **Database**: PostgreSQL with Prisma ORM
- **Real-time**: Socket.io (WebSocket)
- **Auth**: JWT + bcrypt
- **Encryption**: libsodium

### Web Frontend
- **Framework**: React 18 + Remix
- **Language**: TypeScript
- **Styling**: Tailwind CSS
- **Real-time**: Socket.io Client

## 📦 Quick Start

### iOS App

1. **Prerequisites**
   - Xcode 15+
   - iOS 16+ device/simulator
   - Running backend server

2. **Open Project**
   ```bash
   cd ios
   open SecureChat.xcodeproj
   ```

3. **Configure**
   - Update server URLs in `APIService.swift` and `WebSocketService.swift`
   - Select target device/simulator
   - Press `Cmd + R` to run

For detailed iOS setup, see [iOS README](ios/README.md)

### Backend Server

1. **Install Dependencies**
   ```bash
   npm install
   ```

2. **Configure Environment**
   ```bash
   cp .env.example .env
   # Edit .env with your database URL and secrets
   ```

3. **Setup Database**
   ```bash
   npm run db:push
   ```

4. **Start Services**
   ```bash
   # Terminal 1: Web/API server
   npm run dev

   # Terminal 2: WebSocket server
   node websocket-server.js
   ```

## 🏗️ Project Structure

```
PUFF-PUFF-PASS/
├── ios/                          # iOS Native App
│   ├── SecureChat/
│   │   ├── App/                  # App entry point
│   │   ├── Models/               # Data models
│   │   ├── Views/                # SwiftUI views
│   │   ├── ViewModels/           # Business logic
│   │   ├── Services/             # API, WebSocket, Crypto
│   │   └── Utils/                # Utilities
│   ├── Info.plist
│   └── README.md                 # iOS-specific docs
│
├── app/                          # Web App (Remix)
│   ├── lib/                      # Server utilities
│   │   ├── auth.server.ts        # Authentication
│   │   ├── crypto.ts             # E2E encryption
│   │   ├── db.server.ts          # Database
│   │   └── websocket.server.ts   # WebSocket
│   ├── routes/                   # API & Pages
│   │   ├── api.*.ts              # REST API endpoints
│   │   ├── auth.*.tsx            # Auth pages
│   │   └── chat.tsx              # Chat UI
│   └── styles/                   # CSS
│
├── prisma/
│   └── schema.prisma             # Database schema
│
├── websocket-server.js           # WebSocket server
├── package.json
└── README.md                     # This file
```

## 🔐 Security Architecture

### Encryption Flow

1. **Key Generation**
   - User signs up
   - System generates public/private key pair
   - Private key stored locally (never leaves device)
   - Public key shared with server

2. **Message Encryption**
   ```
   Sender Device:
   1. Get recipient's public key
   2. Perform ECDH key agreement
   3. Derive symmetric key (HKDF)
   4. Encrypt with AES-GCM
   5. Send encrypted message
   
   Server:
   - Stores encrypted message (cannot decrypt)
   - Forwards to recipient
   
   Recipient Device:
   1. Receive encrypted message
   2. Perform ECDH with sender's public key
   3. Derive same symmetric key
   4. Decrypt with AES-GCM
   5. Display plaintext
   ```

3. **Secret Chats**
   - Additional layer of security
   - Self-destruct timers
   - Screenshot protection (iOS)
   - No message forwarding

### Authentication Flow

1. **Signup**
   - Password hashed with bcrypt (12 rounds)
   - JWT token generated
   - Keys generated
   - Session created

2. **Login**
   - Password verified
   - JWT issued
   - WebSocket connection established

3. **Session Management**
   - Tokens stored securely (Keychain/encrypted storage)
   - Auto-refresh on expiry
   - Multi-device support

## 📱 Platform-Specific Features

| Feature | iOS | Web |
|---------|-----|-----|
| E2E Encryption | ✅ CryptoKit | ✅ libsodium |
| Authentication | ✅ | ✅ |
| Real-time Chat | ✅ | ✅ |
| Secret Chats | ✅ | ✅ |
| Typing Indicators | ✅ | ✅ |
| User Search | ✅ | ✅ |
| Push Notifications | 🔄 Coming | 🔄 Coming |
| Voice Calls | 🔄 Coming | ⏳ Planned |
| Video Calls | 🔄 Coming | ⏳ Planned |
| Group Chats | ⏳ Planned | ⏳ Planned |
| File Sharing | ⏳ Planned | ⏳ Planned |
| Biometric Auth | ⏳ Planned | N/A |
| Mac App | 🔄 Catalyst | N/A |
| iPad Optimization | ⏳ Planned | N/A |

## 🚀 API Endpoints

### Authentication
```
POST /api/auth/signup      - Create account
POST /api/auth/login       - Login
POST /api/auth/logout      - Logout
```

### Chats
```
GET  /api/chats                    - Get user's chats
POST /api/chats                    - Create chat
GET  /api/chats/:id/messages       - Get messages
```

### Users
```
GET  /api/users/search?q=query     - Search users
```

### WebSocket Events

**Client → Server**
- `message:send` - Send message
- `typing:start` / `typing:stop` - Typing indicator
- `message:read` - Mark as read
- `call:*` - Call signaling

**Server → Client**
- `message:new` - New message
- `typing:update` - Typing status
- `user:online` / `user:offline` - Presence
- `call:*` - Call events

## 🔮 Roadmap

### Phase 1 (Current)
- [x] iOS native app
- [x] E2E encryption
- [x] Real-time messaging
- [x] Secret chats
- [x] User search

### Phase 2
- [ ] Group chats
- [ ] Voice & video calls
- [ ] Push notifications
- [ ] File sharing
- [ ] Message reactions

### Phase 3
- [ ] iPad optimization
- [ ] Mac Catalyst app
- [ ] Android app
- [ ] Desktop apps (Electron)
- [ ] Message forwarding

### Phase 4
- [ ] Channels/Broadcasts
- [ ] Bots API
- [ ] Stickers & GIFs
- [ ] Voice messages
- [ ] Stories

## ⚠️ Production Checklist

Before deploying to production:

### iOS
- [ ] Update bundle identifier
- [ ] Configure signing certificates
- [ ] Enable required capabilities
- [ ] Implement certificate pinning
- [ ] Add biometric authentication
- [ ] Implement proper error handling
- [ ] Add crash reporting
- [ ] Enable push notifications
- [ ] App Store assets and metadata

### Backend
- [ ] Use strong secrets (JWT_SECRET, SESSION_SECRET)
- [ ] Enable HTTPS only
- [ ] Implement rate limiting
- [ ] Add CAPTCHA
- [ ] Database encryption at rest
- [ ] Regular backups
- [ ] DDoS protection
- [ ] Security audits
- [ ] Monitoring and alerts
- [ ] CDN for static assets

## 🐛 Debugging

### iOS
```bash
# View console logs
# In Xcode: View > Debug Area > Activate Console

# Network debugging
# In Xcode: Debug > Attach to Process
```

### Backend
```bash
# Check WebSocket connections
# View console output when messages are sent

# Database inspection
npm run db:studio
```

## 📚 Documentation

- [iOS App README](ios/README.md) - iOS-specific documentation
- [API Documentation](docs/API.md) - REST API reference (coming soon)
- [WebSocket Protocol](docs/WEBSOCKET.md) - Real-time events (coming soon)
- [Security White Paper](docs/SECURITY.md) - Encryption details (coming soon)

## 🤝 Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Write/update tests
5. Submit a pull request

## 📄 License

MIT License - See [LICENSE](LICENSE) file

## 💡 Inspiration

This project is inspired by:
- **Telegram**: UI/UX and secret chats
- **Signal**: Privacy-first approach
- **WhatsApp**: Ease of use
- **Apple iMessage**: Native integration

## 🙏 Acknowledgments

- Apple's CryptoKit framework
- libsodium encryption library
- Socket.io for real-time communication
- Prisma for database management
- SwiftUI for modern iOS UI
- Remix for full-stack framework
- The open-source community

---

**Built with ❤️ and 🔐**

For questions or support, please open an issue on GitHub.
