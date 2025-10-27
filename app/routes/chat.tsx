import { useEffect, useState, useRef } from 'react';
import { useNavigate } from '@remix-run/react';
import { io, Socket } from 'socket.io-client';
import { encryptMessage, decryptMessage } from '~/lib/crypto';

interface User {
  id: string;
  username: string;
  displayName: string;
  avatar?: string;
  publicKey: string;
  isOnline: boolean;
  lastSeen: Date;
}

interface Chat {
  id: string;
  type: string;
  name?: string;
  isSecret: boolean;
  members: Array<{
    user: User;
  }>;
  messages: Array<any>;
  unreadCount: number;
}

interface Message {
  id: string;
  chatId: string;
  senderId: string;
  encryptedContent: string;
  type: string;
  createdAt: string;
  sender: User;
}

export default function ChatPage() {
  const navigate = useNavigate();
  const [user, setUser] = useState<User | null>(null);
  const [token, setToken] = useState<string | null>(null);
  const [privateKey, setPrivateKey] = useState<string | null>(null);
  
  const [chats, setChats] = useState<Chat[]>([]);
  const [selectedChat, setSelectedChat] = useState<Chat | null>(null);
  const [messages, setMessages] = useState<Message[]>([]);
  const [messageText, setMessageText] = useState('');
  const [isTyping, setIsTyping] = useState(false);
  const [typingUsers, setTypingUsers] = useState<Set<string>>(new Set());
  
  const [searchQuery, setSearchQuery] = useState('');
  const [searchResults, setSearchResults] = useState<User[]>([]);
  const [showSearch, setShowSearch] = useState(false);
  
  const [socket, setSocket] = useState<Socket | null>(null);
  const messagesEndRef = useRef<HTMLDivElement>(null);
  const typingTimeoutRef = useRef<NodeJS.Timeout>();

  // Initialize user and socket
  useEffect(() => {
    const storedToken = localStorage.getItem('token');
    const storedUser = localStorage.getItem('user');
    const storedPrivateKey = localStorage.getItem('privateKey');

    if (!storedToken || !storedUser || !storedPrivateKey) {
      navigate('/auth/login');
      return;
    }

    setToken(storedToken);
    setUser(JSON.parse(storedUser));
    setPrivateKey(storedPrivateKey);

    // Initialize WebSocket connection
    const newSocket = io('ws://localhost:3001', {
      auth: { token: storedToken },
    });

    newSocket.on('connect', () => {
      console.log('Connected to WebSocket');
    });

    newSocket.on('message:new', (message: Message) => {
      handleNewMessage(message);
    });

    newSocket.on('typing:update', ({ chatId, userId, isTyping }) => {
      if (selectedChat?.id === chatId) {
        setTypingUsers((prev) => {
          const newSet = new Set(prev);
          if (isTyping) {
            newSet.add(userId);
          } else {
            newSet.delete(userId);
          }
          return newSet;
        });
      }
    });

    newSocket.on('user:online', ({ userId }) => {
      updateUserOnlineStatus(userId, true);
    });

    newSocket.on('user:offline', ({ userId }) => {
      updateUserOnlineStatus(userId, false);
    });

    setSocket(newSocket);

    return () => {
      newSocket.close();
    };
  }, []);

  // Fetch chats
  useEffect(() => {
    if (!token) return;

    fetch('/api/chats', {
      headers: {
        Authorization: `Bearer ${token}`,
      },
    })
      .then((res) => res.json())
      .then((data) => {
        if (data.chats) {
          setChats(data.chats);
        }
      })
      .catch((err) => console.error('Failed to fetch chats:', err));
  }, [token]);

  // Fetch messages when chat is selected
  useEffect(() => {
    if (!selectedChat || !token) return;

    fetch(`/api/chats/${selectedChat.id}/messages`, {
      headers: {
        Authorization: `Bearer ${token}`,
      },
    })
      .then((res) => res.json())
      .then((data) => {
        if (data.messages) {
          setMessages(data.messages);
          scrollToBottom();
        }
      })
      .catch((err) => console.error('Failed to fetch messages:', err));
  }, [selectedChat, token]);

  // Auto-scroll to bottom
  useEffect(() => {
    scrollToBottom();
  }, [messages]);

  const scrollToBottom = () => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  };

  const handleNewMessage = (message: Message) => {
    if (selectedChat && message.chatId === selectedChat.id) {
      setMessages((prev) => [...prev, message]);
    }

    // Update chat list
    setChats((prev) =>
      prev.map((chat) =>
        chat.id === message.chatId
          ? { ...chat, messages: [message], unreadCount: chat.unreadCount + 1 }
          : chat
      )
    );
  };

  const updateUserOnlineStatus = (userId: string, isOnline: boolean) => {
    setChats((prev) =>
      prev.map((chat) => ({
        ...chat,
        members: chat.members.map((member) =>
          member.user.id === userId
            ? { ...member, user: { ...member.user, isOnline } }
            : member
        ),
      }))
    );
  };

  const handleSendMessage = async (e: React.FormEvent) => {
    e.preventDefault();
    
    if (!messageText.trim() || !selectedChat || !privateKey || !user) return;

    try {
      // Get recipient's public key
      const recipient = selectedChat.members.find((m) => m.user.id !== user.id)?.user;
      
      if (!recipient) {
        console.error('No recipient found');
        return;
      }

      // Encrypt message
      const encryptedContent = encryptMessage(
        messageText,
        recipient.publicKey,
        privateKey
      );

      // Send via WebSocket
      socket?.emit('message:send', {
        chatId: selectedChat.id,
        encryptedContent,
        type: 'text',
      });

      setMessageText('');
      
      // Stop typing indicator
      if (typingTimeoutRef.current) {
        clearTimeout(typingTimeoutRef.current);
      }
      socket?.emit('typing:stop', { chatId: selectedChat.id });
    } catch (error) {
      console.error('Failed to send message:', error);
    }
  };

  const handleTyping = () => {
    if (!isTyping && selectedChat) {
      setIsTyping(true);
      socket?.emit('typing:start', { chatId: selectedChat.id });
    }

    if (typingTimeoutRef.current) {
      clearTimeout(typingTimeoutRef.current);
    }

    typingTimeoutRef.current = setTimeout(() => {
      setIsTyping(false);
      socket?.emit('typing:stop', { chatId: selectedChat.id });
    }, 3000);
  };

  const searchUsers = async (query: string) => {
    if (!token || query.length < 2) {
      setSearchResults([]);
      return;
    }

    try {
      const res = await fetch(`/api/users/search?q=${encodeURIComponent(query)}`, {
        headers: {
          Authorization: `Bearer ${token}`,
        },
      });
      const data = await res.json();
      setSearchResults(data.users || []);
    } catch (error) {
      console.error('Search failed:', error);
    }
  };

  const startChat = async (recipientId: string) => {
    if (!token) return;

    try {
      const res = await fetch('/api/chats', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${token}`,
        },
        body: JSON.stringify({
          type: 'individual',
          recipientId,
        }),
      });

      const data = await res.json();
      
      if (data.chat) {
        setChats((prev) => {
          const exists = prev.find((c) => c.id === data.chat.id);
          return exists ? prev : [data.chat, ...prev];
        });
        setSelectedChat(data.chat);
        setShowSearch(false);
        setSearchQuery('');
      }
    } catch (error) {
      console.error('Failed to create chat:', error);
    }
  };

  const decryptMessageContent = (message: Message): string => {
    if (!privateKey || !user) return '[Encrypted]';

    try {
      const senderPublicKey = message.sender.publicKey;
      return decryptMessage(message.encryptedContent, senderPublicKey, privateKey);
    } catch (error) {
      console.error('Decryption failed:', error);
      return '[Decryption failed]';
    }
  };

  const handleLogout = async () => {
    if (token) {
      await fetch('/api/auth/logout', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${token}`,
        },
      });
    }

    localStorage.removeItem('token');
    localStorage.removeItem('user');
    localStorage.removeItem('privateKey');
    navigate('/auth/login');
  };

  if (!user) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-dark-50">
        <div className="text-center">
          <div className="h-12 w-12 animate-spin rounded-full border-4 border-primary-500 border-t-transparent mx-auto"></div>
          <p className="mt-4 text-gray-400">Loading...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="flex h-screen bg-dark-50">
      {/* Sidebar - Chat List */}
      <div className="w-80 border-r border-dark-300 flex flex-col">
        {/* Header */}
        <div className="h-16 bg-dark-100 border-b border-dark-300 flex items-center justify-between px-4">
          <h1 className="text-xl font-bold text-primary-500">Secure Chat</h1>
          <button
            onClick={handleLogout}
            className="p-2 hover:bg-dark-200 rounded-lg transition-colors"
            title="Logout"
          >
            <svg className="w-5 h-5 text-gray-400" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M17 16l4-4m0 0l-4-4m4 4H7m6 4v1a3 3 0 01-3 3H6a3 3 0 01-3-3V7a3 3 0 013-3h4a3 3 0 013 3v1" />
            </svg>
          </button>
        </div>

        {/* Search */}
        <div className="p-3 border-b border-dark-300">
          <div className="relative">
            <input
              type="text"
              placeholder="Search users..."
              value={searchQuery}
              onChange={(e) => {
                setSearchQuery(e.target.value);
                searchUsers(e.target.value);
                setShowSearch(e.target.value.length >= 2);
              }}
              className="w-full bg-dark-200 border border-dark-300 rounded-lg px-4 py-2 pl-10 text-sm text-gray-100 placeholder-gray-500 focus:border-primary-500 focus:outline-none"
            />
            <svg className="absolute left-3 top-2.5 w-4 h-4 text-gray-500" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
            </svg>
          </div>

          {/* Search Results Dropdown */}
          {showSearch && searchResults.length > 0 && (
            <div className="absolute z-10 mt-2 w-72 bg-dark-100 border border-dark-300 rounded-lg shadow-xl max-h-64 overflow-y-auto">
              {searchResults.map((searchUser) => (
                <button
                  key={searchUser.id}
                  onClick={() => startChat(searchUser.id)}
                  className="w-full flex items-center space-x-3 p-3 hover:bg-dark-200 transition-colors"
                >
                  <div className="w-10 h-10 rounded-full bg-primary-600 flex items-center justify-center text-white font-semibold">
                    {searchUser.displayName?.charAt(0) || searchUser.username.charAt(0)}
                  </div>
                  <div className="text-left">
                    <div className="font-medium text-gray-200">{searchUser.displayName}</div>
                    <div className="text-sm text-gray-500">@{searchUser.username}</div>
                  </div>
                </button>
              ))}
            </div>
          )}
        </div>

        {/* Chat List */}
        <div className="flex-1 overflow-y-auto chat-scrollbar">
          {chats.length === 0 ? (
            <div className="p-8 text-center text-gray-500">
              <p>No chats yet</p>
              <p className="text-sm mt-2">Search for users to start chatting</p>
            </div>
          ) : (
            chats.map((chat) => {
              const otherMember = chat.members.find((m) => m.user.id !== user.id)?.user;
              const lastMessage = chat.messages[0];

              return (
                <button
                  key={chat.id}
                  onClick={() => setSelectedChat(chat)}
                  className={`w-full flex items-center space-x-3 p-4 hover:bg-dark-200 transition-colors border-b border-dark-300 ${
                    selectedChat?.id === chat.id ? 'bg-dark-200' : ''
                  }`}
                >
                  <div className="relative">
                    <div className="w-12 h-12 rounded-full bg-primary-600 flex items-center justify-center text-white font-semibold">
                      {otherMember?.displayName?.charAt(0) || '?'}
                    </div>
                    {otherMember?.isOnline && (
                      <div className="absolute bottom-0 right-0 w-3 h-3 bg-green-500 rounded-full border-2 border-dark-100"></div>
                    )}
                  </div>
                  <div className="flex-1 text-left min-w-0">
                    <div className="flex items-center justify-between">
                      <div className="font-medium text-gray-200 truncate">
                        {chat.name || otherMember?.displayName || 'Unknown'}
                      </div>
                      {chat.unreadCount > 0 && (
                        <div className="bg-primary-600 text-white text-xs rounded-full px-2 py-0.5 min-w-[20px] text-center">
                          {chat.unreadCount}
                        </div>
                      )}
                    </div>
                    {lastMessage && (
                      <div className="text-sm text-gray-500 truncate">
                        {lastMessage.type === 'text' ? '[Encrypted message]' : `[${lastMessage.type}]`}
                      </div>
                    )}
                  </div>
                </button>
              );
            })
          )}
        </div>
      </div>

      {/* Main Chat Area */}
      <div className="flex-1 flex flex-col">
        {selectedChat ? (
          <>
            {/* Chat Header */}
            <div className="h-16 bg-dark-100 border-b border-dark-300 flex items-center justify-between px-6">
              <div className="flex items-center space-x-3">
                {(() => {
                  const otherMember = selectedChat.members.find((m) => m.user.id !== user.id)?.user;
                  return (
                    <>
                      <div className="relative">
                        <div className="w-10 h-10 rounded-full bg-primary-600 flex items-center justify-center text-white font-semibold">
                          {otherMember?.displayName?.charAt(0) || '?'}
                        </div>
                        {otherMember?.isOnline && (
                          <div className="absolute bottom-0 right-0 w-3 h-3 bg-green-500 rounded-full border-2 border-dark-100"></div>
                        )}
                      </div>
                      <div>
                        <div className="font-medium text-gray-200">
                          {selectedChat.name || otherMember?.displayName || 'Unknown'}
                        </div>
                        <div className="text-sm text-gray-500">
                          {otherMember?.isOnline ? 'Online' : 'Offline'}
                        </div>
                      </div>
                    </>
                  );
                })()}
              </div>
              
              {selectedChat.isSecret && (
                <div className="flex items-center space-x-2 bg-primary-600/20 px-3 py-1.5 rounded-lg">
                  <svg className="w-4 h-4 text-primary-500" fill="currentColor" viewBox="0 0 20 20">
                    <path fillRule="evenodd" d="M5 9V7a5 5 0 0110 0v2a2 2 0 012 2v5a2 2 0 01-2 2H5a2 2 0 01-2-2v-5a2 2 0 012-2zm8-2v2H7V7a3 3 0 016 0z" clipRule="evenodd" />
                  </svg>
                  <span className="text-sm text-primary-500 font-medium">Secret Chat</span>
                </div>
              )}
            </div>

            {/* Messages */}
            <div className="flex-1 overflow-y-auto chat-scrollbar p-6 space-y-4 bg-chat-pattern">
              {messages.map((message) => {
                const isOwn = message.senderId === user.id;
                const decryptedContent = decryptMessageContent(message);

                return (
                  <div
                    key={message.id}
                    className={`flex ${isOwn ? 'justify-end' : 'justify-start'} message-animate`}
                  >
                    <div className={`max-w-md px-4 py-2 rounded-2xl ${
                      isOwn
                        ? 'bg-primary-600 text-white'
                        : 'bg-dark-100 text-gray-100'
                    }`}>
                      <div className="text-sm">{decryptedContent}</div>
                      <div className={`text-xs mt-1 ${
                        isOwn ? 'text-primary-200' : 'text-gray-500'
                      }`}>
                        {new Date(message.createdAt).toLocaleTimeString([], {
                          hour: '2-digit',
                          minute: '2-digit',
                        })}
                      </div>
                    </div>
                  </div>
                );
              })}

              {/* Typing Indicator */}
              {typingUsers.size > 0 && (
                <div className="flex justify-start">
                  <div className="bg-dark-100 px-4 py-3 rounded-2xl">
                    <div className="flex space-x-1">
                      <div className="w-2 h-2 bg-gray-500 rounded-full typing-dot"></div>
                      <div className="w-2 h-2 bg-gray-500 rounded-full typing-dot"></div>
                      <div className="w-2 h-2 bg-gray-500 rounded-full typing-dot"></div>
                    </div>
                  </div>
                </div>
              )}

              <div ref={messagesEndRef} />
            </div>

            {/* Message Input */}
            <div className="border-t border-dark-300 bg-dark-100 p-4">
              <form onSubmit={handleSendMessage} className="flex items-center space-x-3">
                <input
                  type="text"
                  value={messageText}
                  onChange={(e) => {
                    setMessageText(e.target.value);
                    handleTyping();
                  }}
                  placeholder="Type a message..."
                  className="flex-1 bg-dark-200 border border-dark-300 rounded-lg px-4 py-3 text-gray-100 placeholder-gray-500 focus:border-primary-500 focus:outline-none focus:ring-2 focus:ring-primary-500/20"
                />
                <button
                  type="submit"
                  disabled={!messageText.trim()}
                  className="bg-primary-600 text-white rounded-lg p-3 hover:bg-primary-700 focus:outline-none focus:ring-2 focus:ring-primary-500 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
                >
                  <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 19l9 2-9-18-9 18 9-2zm0 0v-8" />
                  </svg>
                </button>
              </form>
            </div>
          </>
        ) : (
          <div className="flex-1 flex items-center justify-center bg-chat-pattern">
            <div className="text-center">
              <div className="w-24 h-24 bg-dark-100 rounded-full flex items-center justify-center mx-auto mb-4">
                <svg className="w-12 h-12 text-gray-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M8 12h.01M12 12h.01M16 12h.01M21 12c0 4.418-4.03 8-9 8a9.863 9.863 0 01-4.255-.949L3 20l1.395-3.72C3.512 15.042 3 13.574 3 12c0-4.418 4.03-8 9-8s9 3.582 9 8z" />
                </svg>
              </div>
              <h2 className="text-xl font-semibold text-gray-200">Select a chat to start messaging</h2>
              <p className="text-gray-500 mt-2">Search for users to begin a conversation</p>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
