import { Server as SocketIOServer } from 'socket.io';
import type { Server } from 'http';
import { verifyToken } from './auth.server';
import { prisma } from './db.server';

export interface SocketUser {
  userId: string;
  username: string;
  socketId: string;
}

// Store active connections: userId -> socketId
const activeConnections = new Map<string, string>();

// Store typing indicators: chatId -> Set of userIds
const typingIndicators = new Map<string, Set<string>>();

export function setupWebSocket(httpServer: Server) {
  const io = new SocketIOServer(httpServer, {
    cors: {
      origin: process.env.CORS_ORIGIN || '*',
      credentials: true,
    },
  });

  // Authentication middleware
  io.use(async (socket, next) => {
    try {
      const token = socket.handshake.auth.token;

      if (!token) {
        return next(new Error('Authentication error: No token provided'));
      }

      const payload = verifyToken(token);

      if (!payload) {
        return next(new Error('Authentication error: Invalid token'));
      }

      // Attach user info to socket
      socket.data.user = payload;
      next();
    } catch (error) {
      next(new Error('Authentication error'));
    }
  });

  io.on('connection', async (socket) => {
    const user = socket.data.user;
    console.log(`User connected: ${user.username} (${socket.id})`);

    // Store active connection
    activeConnections.set(user.userId, socket.id);

    // Update user online status
    await prisma.user.update({
      where: { id: user.userId },
      data: { isOnline: true, lastSeen: new Date() },
    });

    // Notify user's contacts that they are online
    socket.broadcast.emit('user:online', {
      userId: user.userId,
      username: user.username,
    });

    // Join user's chat rooms
    const chatMembers = await prisma.chatMember.findMany({
      where: { userId: user.userId },
      select: { chatId: true },
    });

    chatMembers.forEach((member) => {
      socket.join(`chat:${member.chatId}`);
    });

    // Handle sending messages
    socket.on('message:send', async (data) => {
      try {
        const { chatId, encryptedContent, type, replyToId } = data;

        // Verify user is a member of the chat
        const membership = await prisma.chatMember.findUnique({
          where: {
            chatId_userId: {
              chatId,
              userId: user.userId,
            },
          },
        });

        if (!membership) {
          socket.emit('error', { message: 'You are not a member of this chat' });
          return;
        }

        // Save message to database
        const message = await prisma.message.create({
          data: {
            chatId,
            senderId: user.userId,
            encryptedContent,
            type: type || 'text',
            replyToId,
          },
          include: {
            sender: {
              select: {
                id: true,
                username: true,
                displayName: true,
                avatar: true,
              },
            },
          },
        });

        // Send message to all members in the chat room
        io.to(`chat:${chatId}`).emit('message:new', message);

        // Update chat's updatedAt
        await prisma.chat.update({
          where: { id: chatId },
          data: { updatedAt: new Date() },
        });
      } catch (error) {
        console.error('Message send error:', error);
        socket.emit('error', { message: 'Failed to send message' });
      }
    });

    // Handle typing indicators
    socket.on('typing:start', async (data) => {
      const { chatId } = data;

      if (!typingIndicators.has(chatId)) {
        typingIndicators.set(chatId, new Set());
      }

      typingIndicators.get(chatId)!.add(user.userId);

      socket.to(`chat:${chatId}`).emit('typing:update', {
        chatId,
        userId: user.userId,
        username: user.username,
        isTyping: true,
      });
    });

    socket.on('typing:stop', async (data) => {
      const { chatId } = data;

      if (typingIndicators.has(chatId)) {
        typingIndicators.get(chatId)!.delete(user.userId);
      }

      socket.to(`chat:${chatId}`).emit('typing:update', {
        chatId,
        userId: user.userId,
        username: user.username,
        isTyping: false,
      });
    });

    // Handle message read receipts
    socket.on('message:read', async (data) => {
      try {
        const { chatId, messageId } = data;

        await prisma.message.update({
          where: { id: messageId },
          data: { hasBeenRead: true },
        });

        // Update last read timestamp for the user
        await prisma.chatMember.update({
          where: {
            chatId_userId: {
              chatId,
              userId: user.userId,
            },
          },
          data: { lastReadAt: new Date() },
        });

        socket.to(`chat:${chatId}`).emit('message:read', {
          chatId,
          messageId,
          userId: user.userId,
        });
      } catch (error) {
        console.error('Message read error:', error);
      }
    });

    // Handle WebRTC signaling for calls
    socket.on('call:offer', async (data) => {
      const { recipientId, offer, callType } = data;

      const recipientSocketId = activeConnections.get(recipientId);

      if (recipientSocketId) {
        io.to(recipientSocketId).emit('call:incoming', {
          callerId: user.userId,
          callerName: user.username,
          offer,
          callType,
        });
      }
    });

    socket.on('call:answer', async (data) => {
      const { callerId, answer } = data;

      const callerSocketId = activeConnections.get(callerId);

      if (callerSocketId) {
        io.to(callerSocketId).emit('call:answered', {
          answer,
          responderId: user.userId,
        });
      }
    });

    socket.on('call:ice-candidate', async (data) => {
      const { recipientId, candidate } = data;

      const recipientSocketId = activeConnections.get(recipientId);

      if (recipientSocketId) {
        io.to(recipientSocketId).emit('call:ice-candidate', {
          candidate,
          senderId: user.userId,
        });
      }
    });

    socket.on('call:reject', async (data) => {
      const { callerId } = data;

      const callerSocketId = activeConnections.get(callerId);

      if (callerSocketId) {
        io.to(callerSocketId).emit('call:rejected', {
          responderId: user.userId,
        });
      }
    });

    socket.on('call:end', async (data) => {
      const { recipientId } = data;

      const recipientSocketId = activeConnections.get(recipientId);

      if (recipientSocketId) {
        io.to(recipientSocketId).emit('call:ended', {
          senderId: user.userId,
        });
      }
    });

    // Handle disconnection
    socket.on('disconnect', async () => {
      console.log(`User disconnected: ${user.username} (${socket.id})`);

      // Remove from active connections
      activeConnections.delete(user.userId);

      // Clear typing indicators
      typingIndicators.forEach((users, chatId) => {
        if (users.has(user.userId)) {
          users.delete(user.userId);
          io.to(`chat:${chatId}`).emit('typing:update', {
            chatId,
            userId: user.userId,
            isTyping: false,
          });
        }
      });

      // Update user online status
      await prisma.user.update({
        where: { id: user.userId },
        data: { isOnline: false, lastSeen: new Date() },
      });

      // Notify user's contacts that they are offline
      socket.broadcast.emit('user:offline', {
        userId: user.userId,
        username: user.username,
      });
    });
  });

  return io;
}

export { activeConnections };
