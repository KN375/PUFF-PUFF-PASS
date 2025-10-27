import { json, type ActionFunctionArgs } from '@remix-run/node';
import { prisma } from '~/lib/db.server';
import { getUserFromRequest, invalidateSession } from '~/lib/auth.server';

export async function action({ request }: ActionFunctionArgs) {
  if (request.method !== 'POST') {
    return json({ error: 'Method not allowed' }, { status: 405 });
  }

  try {
    const user = await getUserFromRequest(request);

    if (!user) {
      return json({ error: 'Not authenticated' }, { status: 401 });
    }

    // Update user online status
    await prisma.user.update({
      where: { id: user.id },
      data: {
        isOnline: false,
        lastSeen: new Date(),
      },
    });

    // Get token from header
    const authHeader = request.headers.get('Authorization');
    if (authHeader && authHeader.startsWith('Bearer ')) {
      const token = authHeader.substring(7);
      await invalidateSession(token);
    }

    return json({ success: true, message: 'Logged out successfully' });
  } catch (error) {
    console.error('Logout error:', error);
    return json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}
