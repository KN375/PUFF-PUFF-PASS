import { json, type ActionFunctionArgs } from '@remix-run/node';
import { z } from 'zod';
import { prisma } from '~/lib/db.server';
import { hashPassword, createSession } from '~/lib/auth.server';
import { generateKeyPair } from '~/lib/crypto';

const signupSchema = z.object({
  username: z
    .string()
    .min(3, 'Username must be at least 3 characters')
    .max(30, 'Username must be at most 30 characters')
    .regex(
      /^[a-zA-Z0-9_]+$/,
      'Username can only contain letters, numbers, and underscores'
    ),
  email: z.string().email('Invalid email address'),
  password: z
    .string()
    .min(8, 'Password must be at least 8 characters')
    .regex(
      /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)/,
      'Password must contain at least one uppercase letter, one lowercase letter, and one number'
    ),
  displayName: z.string().min(1).max(100).optional(),
});

export async function action({ request }: ActionFunctionArgs) {
  if (request.method !== 'POST') {
    return json({ error: 'Method not allowed' }, { status: 405 });
  }

  try {
    const body = await request.json();
    const validatedData = signupSchema.parse(body);

    // Check if username already exists
    const existingUsername = await prisma.user.findUnique({
      where: { username: validatedData.username },
    });

    if (existingUsername) {
      return json(
        { error: 'Username already taken' },
        { status: 400 }
      );
    }

    // Check if email already exists
    const existingEmail = await prisma.user.findUnique({
      where: { email: validatedData.email },
    });

    if (existingEmail) {
      return json(
        { error: 'Email already registered' },
        { status: 400 }
      );
    }

    // Hash password
    const hashedPassword = await hashPassword(validatedData.password);

    // Generate E2E encryption key pair
    const keyPair = await generateKeyPair();

    // Create user
    const user = await prisma.user.create({
      data: {
        username: validatedData.username,
        email: validatedData.email,
        password: hashedPassword,
        displayName: validatedData.displayName || validatedData.username,
        publicKey: keyPair.publicKey,
      },
      select: {
        id: true,
        username: true,
        email: true,
        displayName: true,
        avatar: true,
        publicKey: true,
        createdAt: true,
      },
    });

    // Get client info
    const ipAddress = request.headers.get('x-forwarded-for') ||
                      request.headers.get('x-real-ip') ||
                      'unknown';
    const userAgent = request.headers.get('user-agent') || 'unknown';

    // Create session
    const token = await createSession(
      user.id,
      undefined,
      ipAddress,
      userAgent
    );

    return json({
      success: true,
      user,
      token,
      privateKey: keyPair.privateKey, // Send private key ONCE - user must store it securely
    });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return json(
        { error: 'Validation error', details: error.errors },
        { status: 400 }
      );
    }

    console.error('Signup error:', error);
    return json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}
