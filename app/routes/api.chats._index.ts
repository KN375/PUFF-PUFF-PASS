import { json, type LoaderFunctionArgs, type ActionFunctionArgs } from '@remix-run/node';
import { requireAuth } from '~/lib/auth.server';
import { prisma } from '~/lib/db.server';
import { z } from 'zod';

// GET /api/chats - Get all user's chats
export async function loader({ request }: LoaderFunctionArgs) {
  try {
    const user = await requireAuth(request);

    const chats = await prisma.chat.findMany({
      where: {
        members: {
          some: {
            userId: user.id,
          },
        },
      },
      include: {
        members: {
          include: {
            user: {
              select: {
                id: true,
                username: true,
                displayName: true,
                avatar: true,
                isOnline: true,
                lastSeen: true,
              },
            },
          },
        },
        messages: {
          take: 1,
          orderBy: {
            createdAt: 'desc',
          },
          select: {
            id: true,
            encryptedContent: true,
            type: true,
            createdAt: true,
            hasBeenRead: true,
            sender: {
              select: {
                id: true,
                username: true,
              },
            },
          },
        },
        _count: {
          select: {
            messages: true,
          },
        },
      },
      orderBy: {
        updatedAt: 'desc',
      },
    });

    // Calculate unread count for each chat
    const chatsWithUnreadCount = await Promise.all(
      chats.map(async (chat) => {
        const member = chat.members.find((m) => m.userId === user.id);
        const unreadCount = await prisma.message.count({
          where: {
            chatId: chat.id,
            senderId: {
              not: user.id,
            },
            createdAt: {
              gt: member?.lastReadAt || new Date(0),
            },
          },
        });

        return {
          ...chat,
          unreadCount,
        };
      })
    );

    return json({ chats: chatsWithUnreadCount });
  } catch (error) {
    console.error('Get chats error:', error);
    return json({ error: 'Failed to fetch chats' }, { status: 500 });
  }
}

const createChatSchema = z.object({
  type: z.enum(['individual', 'group', 'secret']),
  recipientId: z.string().optional(),
  memberIds: z.array(z.string()).optional(),
  name: z.string().optional(),
  isSecret: z.boolean().optional(),
  selfDestructTimer: z.number().optional(),
});

// POST /api/chats - Create a new chat
export async function action({ request }: ActionFunctionArgs) {
  if (request.method !== 'POST') {
    return json({ error: 'Method not allowed' }, { status: 405 });
  }

  try {
    const user = await requireAuth(request);
    const body = await request.json();
    const validatedData = createChatSchema.parse(body);

    // For individual chats, check if chat already exists
    if (validatedData.type === 'individual' && validatedData.recipientId) {
      const existingChat = await prisma.chat.findFirst({
        where: {
          type: 'individual',
          members: {
            every: {
              OR: [
                { userId: user.id },
                { userId: validatedData.recipientId },
              ],
            },
          },
        },
        include: {
          members: {
            include: {
              user: {
                select: {
                  id: true,
                  username: true,
                  displayName: true,
                  avatar: true,
                  publicKey: true,
                  isOnline: true,
                  lastSeen: true,
                },
              },
            },
          },
        },
      });

      if (existingChat && existingChat.members.length === 2) {
        return json({ chat: existingChat });
      }
    }

    // Create new chat
    const chat = await prisma.chat.create({
      data: {
        type: validatedData.type,
        name: validatedData.name,
        isSecret: validatedData.isSecret || false,
        selfDestructTimer: validatedData.selfDestructTimer,
        members: {
          create: [
            {
              userId: user.id,
              role: validatedData.type === 'group' ? 'admin' : 'member',
            },
            ...(validatedData.recipientId
              ? [{ userId: validatedData.recipientId, role: 'member' }]
              : []),
            ...(validatedData.memberIds || []).map((id) => ({
              userId: id,
              role: 'member',
            })),
          ],
        },
      },
      include: {
        members: {
          include: {
            user: {
              select: {
                id: true,
                username: true,
                displayName: true,
                avatar: true,
                publicKey: true,
                isOnline: true,
                lastSeen: true,
              },
            },
          },
        },
      },
    });

    return json({ chat });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return json(
        { error: 'Validation error', details: error.errors },
        { status: 400 }
      );
    }

    console.error('Create chat error:', error);
    return json({ error: 'Failed to create chat' }, { status: 500 });
  }
}
