import { json, type LoaderFunctionArgs } from '@remix-run/node';
import { requireAuth } from '~/lib/auth.server';
import { prisma } from '~/lib/db.server';

// GET /api/chats/:chatId/messages - Get messages for a chat
export async function loader({ request, params }: LoaderFunctionArgs) {
  try {
    const user = await requireAuth(request);
    const { chatId } = params;

    if (!chatId) {
      return json({ error: 'Chat ID is required' }, { status: 400 });
    }

    // Verify user is a member of the chat
    const membership = await prisma.chatMember.findUnique({
      where: {
        chatId_userId: {
          chatId,
          userId: user.id,
        },
      },
    });

    if (!membership) {
      return json(
        { error: 'You are not a member of this chat' },
        { status: 403 }
      );
    }

    // Parse pagination parameters
    const url = new URL(request.url);
    const limit = parseInt(url.searchParams.get('limit') || '50');
    const before = url.searchParams.get('before'); // Cursor-based pagination

    // Get messages
    const messages = await prisma.message.findMany({
      where: {
        chatId,
        ...(before && {
          createdAt: {
            lt: new Date(before),
          },
        }),
      },
      include: {
        sender: {
          select: {
            id: true,
            username: true,
            displayName: true,
            avatar: true,
            publicKey: true,
          },
        },
        replyTo: {
          select: {
            id: true,
            encryptedContent: true,
            type: true,
            sender: {
              select: {
                id: true,
                username: true,
                displayName: true,
              },
            },
          },
        },
      },
      orderBy: {
        createdAt: 'desc',
      },
      take: limit,
    });

    // Check for secret chat and self-destruct
    const chat = await prisma.chat.findUnique({
      where: { id: chatId },
      select: {
        isSecret: true,
        selfDestructTimer: true,
      },
    });

    if (chat?.isSecret && chat.selfDestructTimer) {
      // Mark messages for self-destruction
      const now = new Date();
      const messagesToDestroy = messages.filter((msg) => {
        if (!msg.selfDestructAt) return false;
        return msg.selfDestructAt <= now;
      });

      if (messagesToDestroy.length > 0) {
        await prisma.message.updateMany({
          where: {
            id: {
              in: messagesToDestroy.map((m) => m.id),
            },
          },
          data: {
            isDeleted: true,
            encryptedContent: '[Message deleted]',
          },
        });
      }
    }

    return json({
      messages: messages.reverse(), // Return in chronological order
      hasMore: messages.length === limit,
    });
  } catch (error) {
    console.error('Get messages error:', error);
    return json({ error: 'Failed to fetch messages' }, { status: 500 });
  }
}
