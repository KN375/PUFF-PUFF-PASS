//
//  CryptoService.swift
//  SecureChat
//
//  E2E Encryption service using CryptoKit
//

import Foundation
import CryptoKit

class CryptoService {
    static let shared = CryptoService()
    
    private init() {}
    
    // MARK: - Key Generation
    
    /// Generate a new key pair for E2E encryption
    func generateKeyPair() -> (publicKey: String, privateKey: String) {
        let privateKey = Curve25519.KeyAgreement.PrivateKey()
        let publicKey = privateKey.publicKey
        
        let privateKeyData = privateKey.rawRepresentation
        let publicKeyData = publicKey.rawRepresentation
        
        return (
            publicKey: publicKeyData.base64EncodedString(),
            privateKey: privateKeyData.base64EncodedString()
        )
    }
    
    // MARK: - Message Encryption/Decryption
    
    /// Encrypt a message using recipient's public key
    func encryptMessage(_ message: String, recipientPublicKey: String, senderPrivateKey: String) throws -> String {
        guard let messageData = message.data(using: .utf8),
              let publicKeyData = Data(base64Encoded: recipientPublicKey),
              let privateKeyData = Data(base64Encoded: senderPrivateKey) else {
            throw CryptoError.invalidInput
        }
        
        // Recreate keys
        let privateKey = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: privateKeyData)
        let publicKey = try Curve25519.KeyAgreement.PublicKey(rawRepresentation: publicKeyData)
        
        // Perform key agreement
        let sharedSecret = try privateKey.sharedSecretFromKeyAgreement(with: publicKey)
        
        // Derive symmetric key
        let symmetricKey = sharedSecret.hkdfDerivedSymmetricKey(
            using: SHA256.self,
            salt: Data(),
            sharedInfo: Data(),
            outputByteCount: 32
        )
        
        // Encrypt with AES-GCM
        let sealedBox = try AES.GCM.seal(messageData, using: symmetricKey)
        
        guard let combined = sealedBox.combined else {
            throw CryptoError.encryptionFailed
        }
        
        return combined.base64EncodedString()
    }
    
    /// Decrypt a message using sender's public key
    func decryptMessage(_ encryptedMessage: String, senderPublicKey: String, recipientPrivateKey: String) throws -> String {
        guard let encryptedData = Data(base64Encoded: encryptedMessage),
              let publicKeyData = Data(base64Encoded: senderPublicKey),
              let privateKeyData = Data(base64Encoded: recipientPrivateKey) else {
            throw CryptoError.invalidInput
        }
        
        // Recreate keys
        let privateKey = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: privateKeyData)
        let publicKey = try Curve25519.KeyAgreement.PublicKey(rawRepresentation: publicKeyData)
        
        // Perform key agreement
        let sharedSecret = try privateKey.sharedSecretFromKeyAgreement(with: publicKey)
        
        // Derive symmetric key
        let symmetricKey = sharedSecret.hkdfDerivedSymmetricKey(
            using: SHA256.self,
            salt: Data(),
            sharedInfo: Data(),
            outputByteCount: 32
        )
        
        // Decrypt with AES-GCM
        let sealedBox = try AES.GCM.SealedBox(combined: encryptedData)
        let decryptedData = try AES.GCM.open(sealedBox, using: symmetricKey)
        
        guard let decryptedString = String(data: decryptedData, encoding: .utf8) else {
            throw CryptoError.decryptionFailed
        }
        
        return decryptedString
    }
    
    // MARK: - Group Message Encryption
    
    /// Generate a shared key for group chats
    func generateSharedKey() -> String {
        let key = SymmetricKey(size: .bits256)
        return key.withUnsafeBytes { Data($0).base64EncodedString() }
    }
    
    /// Encrypt message for group chat
    func encryptGroupMessage(_ message: String, sharedKey: String) throws -> String {
        guard let messageData = message.data(using: .utf8),
              let keyData = Data(base64Encoded: sharedKey) else {
            throw CryptoError.invalidInput
        }
        
        let symmetricKey = SymmetricKey(data: keyData)
        let sealedBox = try AES.GCM.seal(messageData, using: symmetricKey)
        
        guard let combined = sealedBox.combined else {
            throw CryptoError.encryptionFailed
        }
        
        return combined.base64EncodedString()
    }
    
    /// Decrypt group message
    func decryptGroupMessage(_ encryptedMessage: String, sharedKey: String) throws -> String {
        guard let encryptedData = Data(base64Encoded: encryptedMessage),
              let keyData = Data(base64Encoded: sharedKey) else {
            throw CryptoError.invalidInput
        }
        
        let symmetricKey = SymmetricKey(data: keyData)
        let sealedBox = try AES.GCM.SealedBox(combined: encryptedData)
        let decryptedData = try AES.GCM.open(sealedBox, using: symmetricKey)
        
        guard let decryptedString = String(data: decryptedData, encoding: .utf8) else {
            throw CryptoError.decryptionFailed
        }
        
        return decryptedString
    }
    
    // MARK: - Hashing
    
    /// Hash data using SHA-256
    func hashData(_ data: String) -> String {
        let inputData = Data(data.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Errors

enum CryptoError: LocalizedError {
    case invalidInput
    case encryptionFailed
    case decryptionFailed
    case keyGenerationFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "Invalid input data"
        case .encryptionFailed:
            return "Failed to encrypt message"
        case .decryptionFailed:
            return "Failed to decrypt message"
        case .keyGenerationFailed:
            return "Failed to generate encryption keys"
        }
    }
}
