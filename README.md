# 🔐 Secure Chat - E2E Encrypted Messaging App

A world-class secure chat and calling application with end-to-end encryption, inspired by Telegram and Signal.

## ✨ Features

### 🔒 Security Features
- **End-to-End Encryption (E2E)**: All messages are encrypted using libsodium (NaCl) with public-key cryptography
- **Secret Chats**: Self-destructing messages with screenshot protection
- **Secure Authentication**: JWT-based auth with bcrypt password hashing
- **Private Keys**: Client-side key storage for maximum security
- **Session Management**: Secure token-based sessions with automatic cleanup

### 💬 Chat Features
- **Individual Chats**: One-on-one encrypted conversations
- **Group Chats**: Coming soon - Multi-user encrypted chats
- **Real-time Messaging**: Instant message delivery via WebSocket
- **Typing Indicators**: See when someone is typing
- **Online Status**: Real-time user presence
- **Message History**: Encrypted message storage
- **Read Receipts**: Track message delivery status

### 📞 Calling Features (Coming Soon)
- **Voice Calls**: E2E encrypted audio calls via WebRTC
- **Video Calls**: Encrypted video conferencing
- **Screen Sharing**: Secure screen sharing

### 🎨 UI/UX
- **Modern Design**: Dark theme inspired by Telegram and Signal
- **Responsive**: Works on desktop and mobile
- **Real-time Updates**: Live chat updates without refresh
- **Smooth Animations**: Beautiful message animations
- **User-friendly**: Intuitive interface

## 🛠️ Tech Stack

### Frontend
- **React 18** - UI library
- **Remix** - Full-stack web framework
- **TypeScript** - Type safety
- **Tailwind CSS** - Styling
- **Socket.io Client** - Real-time communication

### Backend
- **Node.js** - Runtime
- **Remix** - Server-side framework
- **Prisma** - Database ORM
- **PostgreSQL** - Database
- **Socket.io** - WebSocket server
- **JWT** - Authentication
- **bcryptjs** - Password hashing
- **libsodium** - Encryption library

## 📦 Installation

### Prerequisites
- Node.js 18+
- PostgreSQL database
- npm or yarn

### Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd PUFF-PUFF-PASS
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Set up database**
   - Create a PostgreSQL database
   - Copy `.env.example` to `.env`
   - Update `DATABASE_URL` with your database credentials

   ```bash
   cp .env.example .env
   # Edit .env with your database URL
   ```

4. **Generate Prisma client and push schema**
   ```bash
   npm run db:push
   ```

5. **Start the development server**
   ```bash
   npm run dev
   ```

6. **In a separate terminal, start the WebSocket server**
   ```bash
   node websocket-server.js
   ```

The app will be available at `http://localhost:3000`

## 🔧 Environment Variables

Create a `.env` file with the following variables:

```env
# Database
DATABASE_URL="postgresql://user:password@localhost:5432/secure_chat"

# JWT Secret (use a strong random string)
JWT_SECRET="your-super-secret-jwt-key-change-this-in-production-min-32-chars"

# Session Secret (use a strong random string)
SESSION_SECRET="your-super-secret-session-key-change-this-in-production-min-32-chars"

# Application
NODE_ENV="development"
PORT=3000

# WebSocket
WEBSOCKET_PORT=3001

# WebRTC (for calls)
STUN_SERVER="stun:stun.l.google.com:19302"
```

## 🚀 Usage

### Creating an Account
1. Navigate to the signup page
2. Enter username, email, and password
3. Click "Sign Up"
4. **IMPORTANT**: Your private encryption key will be generated and stored locally. Make sure to backup this key!

### Starting a Chat
1. Log in to your account
2. Use the search bar to find other users
3. Click on a user to start a new chat
4. Type your message and press Enter or click Send

### Secret Chats
Secret chats feature:
- Self-destructing messages
- Screenshot protection
- No message forwarding
- Enhanced privacy

To start a secret chat:
1. Create a new chat
2. Enable "Secret Chat" mode
3. Set self-destruct timer (optional)

## 🔐 Security Architecture

### Encryption Flow

1. **Key Generation**: 
   - Each user gets a public/private key pair on signup
   - Private key is stored locally (never sent to server)
   - Public key is stored on server

2. **Message Encryption**:
   - Sender encrypts message with recipient's public key
   - Encrypted message is sent to server
   - Server stores encrypted message (cannot decrypt)
   - Recipient decrypts with their private key

3. **Key Exchange**:
   - Uses Elliptic Curve Diffie-Hellman (ECDH)
   - Perfect Forward Secrecy
   - Session keys for each conversation

### Authentication Flow

1. **Signup**:
   - Password is hashed with bcrypt (12 rounds)
   - JWT token generated with user claims
   - Session stored in database

2. **Login**:
   - Password verified against hash
   - JWT token issued
   - User marked as online

3. **Authorization**:
   - JWT verified on each request
   - User session validated
   - Auto logout on token expiry

## 📱 API Endpoints

### Authentication
- `POST /api/auth/signup` - Create new account
- `POST /api/auth/login` - Login to account
- `POST /api/auth/logout` - Logout from account

### Chats
- `GET /api/chats` - Get user's chats
- `POST /api/chats` - Create new chat
- `GET /api/chats/:chatId/messages` - Get chat messages

### Users
- `GET /api/users/search?q=query` - Search for users

### WebSocket Events

#### Client → Server
- `message:send` - Send a message
- `typing:start` - Start typing indicator
- `typing:stop` - Stop typing indicator
- `message:read` - Mark message as read
- `call:offer` - Initiate call
- `call:answer` - Answer call
- `call:ice-candidate` - WebRTC ICE candidate
- `call:reject` - Reject call
- `call:end` - End call

#### Server → Client
- `message:new` - New message received
- `typing:update` - Typing indicator update
- `user:online` - User came online
- `user:offline` - User went offline
- `call:incoming` - Incoming call
- `call:answered` - Call answered
- `call:rejected` - Call rejected
- `call:ended` - Call ended

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📄 License

This project is licensed under the MIT License.

## ⚠️ Security Notice

This is a demonstration project. For production use:
1. Use environment-specific secrets
2. Implement rate limiting
3. Add CAPTCHA on signup/login
4. Use HTTPS only
5. Implement 2FA
6. Regular security audits
7. Proper key management system
8. Database encryption at rest
9. Regular backups
10. DDoS protection

## 🔮 Roadmap

- [ ] Group chats with shared key encryption
- [ ] Voice & video calls via WebRTC
- [ ] File sharing with encryption
- [ ] Message forwarding
- [ ] Message reactions
- [ ] Push notifications
- [ ] Desktop app (Electron)
- [ ] Mobile apps (React Native)
- [ ] Two-factor authentication (2FA)
- [ ] Disappearing messages timer
- [ ] Voice messages
- [ ] Stickers and GIFs
- [ ] Channel/Broadcast mode
- [ ] Admin features for groups

## 💡 Inspiration

This project is inspired by:
- **Telegram**: User interface and secret chats
- **Signal**: Privacy-first approach and E2E encryption
- **WhatsApp**: Real-time messaging experience

## 🙏 Acknowledgments

- [libsodium](https://libsodium.gitbook.io/) - Encryption library
- [Socket.io](https://socket.io/) - Real-time communication
- [Prisma](https://www.prisma.io/) - Database ORM
- [Remix](https://remix.run/) - Full-stack framework
- [Tailwind CSS](https://tailwindcss.com/) - Styling
