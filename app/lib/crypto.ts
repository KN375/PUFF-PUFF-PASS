/**
 * E2E Encryption Utilities
 * Uses libsodium for secure encryption
 */

import sodium from 'libsodium-wrappers';

// Initialize sodium
await sodium.ready;

/**
 * Generate a key pair for E2E encryption
 * Returns { publicKey, privateKey } in base64 format
 */
export async function generateKeyPair(): Promise<{
  publicKey: string;
  privateKey: string;
}> {
  const keyPair = sodium.crypto_box_keypair();

  return {
    publicKey: sodium.to_base64(keyPair.publicKey),
    privateKey: sodium.to_base64(keyPair.privateKey),
  };
}

/**
 * Encrypt a message using the recipient's public key and sender's private key
 */
export function encryptMessage(
  message: string,
  recipientPublicKey: string,
  senderPrivateKey: string
): string {
  const recipientPublicKeyBytes = sodium.from_base64(recipientPublicKey);
  const senderPrivateKeyBytes = sodium.from_base64(senderPrivateKey);
  const messageBytes = sodium.from_string(message);

  const nonce = sodium.randombytes_buf(sodium.crypto_box_NONCEBYTES);

  const encryptedBytes = sodium.crypto_box_easy(
    messageBytes,
    nonce,
    recipientPublicKeyBytes,
    senderPrivateKeyBytes
  );

  // Combine nonce and encrypted message
  const combined = new Uint8Array(nonce.length + encryptedBytes.length);
  combined.set(nonce);
  combined.set(encryptedBytes, nonce.length);

  return sodium.to_base64(combined);
}

/**
 * Decrypt a message using the sender's public key and recipient's private key
 */
export function decryptMessage(
  encryptedMessage: string,
  senderPublicKey: string,
  recipientPrivateKey: string
): string {
  const senderPublicKeyBytes = sodium.from_base64(senderPublicKey);
  const recipientPrivateKeyBytes = sodium.from_base64(recipientPrivateKey);
  const combined = sodium.from_base64(encryptedMessage);

  // Extract nonce and encrypted message
  const nonce = combined.slice(0, sodium.crypto_box_NONCEBYTES);
  const encryptedBytes = combined.slice(sodium.crypto_box_NONCEBYTES);

  const decryptedBytes = sodium.crypto_box_open_easy(
    encryptedBytes,
    nonce,
    senderPublicKeyBytes,
    recipientPrivateKeyBytes
  );

  return sodium.to_string(decryptedBytes);
}

/**
 * Encrypt a message for a group chat
 * Uses symmetric encryption with a shared key
 */
export function encryptGroupMessage(
  message: string,
  sharedKey: string
): string {
  const sharedKeyBytes = sodium.from_base64(sharedKey);
  const messageBytes = sodium.from_string(message);
  const nonce = sodium.randombytes_buf(sodium.crypto_secretbox_NONCEBYTES);

  const encryptedBytes = sodium.crypto_secretbox_easy(
    messageBytes,
    nonce,
    sharedKeyBytes
  );

  // Combine nonce and encrypted message
  const combined = new Uint8Array(nonce.length + encryptedBytes.length);
  combined.set(nonce);
  combined.set(encryptedBytes, nonce.length);

  return sodium.to_base64(combined);
}

/**
 * Decrypt a group message
 */
export function decryptGroupMessage(
  encryptedMessage: string,
  sharedKey: string
): string {
  const sharedKeyBytes = sodium.from_base64(sharedKey);
  const combined = sodium.from_base64(encryptedMessage);

  // Extract nonce and encrypted message
  const nonce = combined.slice(0, sodium.crypto_secretbox_NONCEBYTES);
  const encryptedBytes = combined.slice(sodium.crypto_secretbox_NONCEBYTES);

  const decryptedBytes = sodium.crypto_secretbox_open_easy(
    encryptedBytes,
    nonce,
    sharedKeyBytes
  );

  return sodium.to_string(decryptedBytes);
}

/**
 * Generate a shared key for group chats
 */
export function generateSharedKey(): string {
  const key = sodium.crypto_secretbox_keygen();
  return sodium.to_base64(key);
}

/**
 * Hash data using SHA-256
 */
export function hashData(data: string): string {
  const dataBytes = sodium.from_string(data);
  const hash = sodium.crypto_generichash(32, dataBytes);
  return sodium.to_base64(hash);
}

/**
 * Generate a random string for verification codes, etc.
 */
export function generateRandomString(length: number = 32): string {
  const bytes = sodium.randombytes_buf(length);
  return sodium.to_base64(bytes).substring(0, length);
}

/**
 * Encrypt file data
 */
export function encryptFile(
  fileData: Uint8Array,
  recipientPublicKey: string,
  senderPrivateKey: string
): Uint8Array {
  const recipientPublicKeyBytes = sodium.from_base64(recipientPublicKey);
  const senderPrivateKeyBytes = sodium.from_base64(senderPrivateKey);
  const nonce = sodium.randombytes_buf(sodium.crypto_box_NONCEBYTES);

  const encryptedBytes = sodium.crypto_box_easy(
    fileData,
    nonce,
    recipientPublicKeyBytes,
    senderPrivateKeyBytes
  );

  // Combine nonce and encrypted data
  const combined = new Uint8Array(nonce.length + encryptedBytes.length);
  combined.set(nonce);
  combined.set(encryptedBytes, nonce.length);

  return combined;
}

/**
 * Decrypt file data
 */
export function decryptFile(
  encryptedData: Uint8Array,
  senderPublicKey: string,
  recipientPrivateKey: string
): Uint8Array {
  const senderPublicKeyBytes = sodium.from_base64(senderPublicKey);
  const recipientPrivateKeyBytes = sodium.from_base64(recipientPrivateKey);

  // Extract nonce and encrypted data
  const nonce = encryptedData.slice(0, sodium.crypto_box_NONCEBYTES);
  const encryptedBytes = encryptedData.slice(sodium.crypto_box_NONCEBYTES);

  const decryptedBytes = sodium.crypto_box_open_easy(
    encryptedBytes,
    nonce,
    senderPublicKeyBytes,
    recipientPrivateKeyBytes
  );

  return decryptedBytes;
}
