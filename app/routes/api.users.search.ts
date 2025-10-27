import { json, type LoaderFunctionArgs } from '@remix-run/node';
import { requireAuth } from '~/lib/auth.server';
import { prisma } from '~/lib/db.server';

// GET /api/users/search?q=query - Search for users
export async function loader({ request }: LoaderFunctionArgs) {
  try {
    const user = await requireAuth(request);

    const url = new URL(request.url);
    const query = url.searchParams.get('q');

    if (!query || query.length < 2) {
      return json({ users: [] });
    }

    const users = await prisma.user.findMany({
      where: {
        AND: [
          {
            OR: [
              { username: { contains: query, mode: 'insensitive' } },
              { displayName: { contains: query, mode: 'insensitive' } },
              { email: { contains: query, mode: 'insensitive' } },
            ],
          },
          {
            id: {
              not: user.id, // Exclude current user
            },
          },
        ],
      },
      select: {
        id: true,
        username: true,
        displayName: true,
        avatar: true,
        bio: true,
        isOnline: true,
        lastSeen: true,
      },
      take: 20,
    });

    return json({ users });
  } catch (error) {
    console.error('User search error:', error);
    return json({ error: 'Failed to search users' }, { status: 500 });
  }
}
