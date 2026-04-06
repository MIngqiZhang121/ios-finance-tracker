//
//  KeychainHelper.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import Foundation
import Security
import UIKit
import FirebaseAuth

class KeychainHelper {
    static let shared = KeychainHelper()
    
    private init() {}
    
    // MARK: - Avatar Storage
    
    /// Save avatar data to the keychain
    /// - Parameters:
    ///   - avatarData: Avatar image data
    ///   - userId: User ID
    /// - Returns: `true` if saved successfully
    func saveAvatarData(_ avatarData: Data, forUserId userId: String) -> Bool {
        let key = "avatar_\(userId)"
        
        print("KeychainHelper: Preparing to save data, key: \(key), size: \(avatarData.count)")
        
        // Remove existing data
        let deleteResult = deleteAvatarData(forUserId: userId)
        print("KeychainHelper: Removed old data result: \(deleteResult)")
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: avatarData,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        print("KeychainHelper: Adding new data to the keychain")
        let status = SecItemAdd(query as CFDictionary, nil)
        let success = status == errSecSuccess
        
        print("KeychainHelper: Keychain operation status: \(status), success: \(success)")
        
        return success
    }
    
    /// Load avatar data from the keychain
    /// - Parameter userId: User ID
    /// - Returns: Avatar data, or `nil` if missing
    func loadAvatarData(forUserId userId: String) -> Data? {
        let key = "avatar_\(userId)"
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        if status == errSecSuccess {
            return result as? Data
        }
        return nil
    }
    
    /// Delete avatar data for a user
    /// - Parameter userId: User ID
    /// - Returns: `true` if delete succeeded
    func deleteAvatarData(forUserId userId: String) -> Bool {
        let key = "avatar_\(userId)"
        
        print("KeychainHelper: Preparing to delete old data, key: \(key)")
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        let success = status == errSecSuccess || status == errSecItemNotFound
        
        print("KeychainHelper: Delete operation status: \(status), success: \(success)")
        
        return success
    }
    
    /// Check whether avatar data exists
    /// - Parameter userId: User ID
    /// - Returns: `true` if avatar data exists
    func hasAvatarData(forUserId userId: String) -> Bool {
        return loadAvatarData(forUserId: userId) != nil
    }
    
    // MARK: - Helper Methods
    
    /// Clear all avatar data for debug or reset use
    func clearAllAvatarData() -> Bool {
        // Keychain does not support wildcard queries
        // Keep this as a placeholder API
        print("Warning: clearAllAvatarData requires a concrete user ID before data can be deleted")
        return true
    }
}

// MARK: - Extensions for UIImage

extension KeychainHelper {
    
    /// Save a `UIImage` to the keychain
    /// - Parameters:
    ///   - image: Image to save
    ///   - userId: User ID
    ///   - compressionQuality: JPEG compression quality (0.0 - 1.0)
    /// - Returns: `true` if saved successfully
    func saveAvatarImage(_ image: UIImage, forUserId userId: String, compressionQuality: CGFloat = 0.8) -> Bool {
        print("KeychainHelper: Starting image compression, quality: \(compressionQuality)")
        
        guard let imageData = image.jpegData(compressionQuality: compressionQuality) else {
            print("KeychainHelper: Image compression failed")
            return false
        }
        
        print("KeychainHelper: Image compression succeeded, size: \(imageData.count) bytes")
        
        let result = saveAvatarData(imageData, forUserId: userId)
        print("KeychainHelper: Save to keychain result: \(result)")
        
        return result
    }
    
    /// Load a `UIImage` from the keychain
    /// - Parameter userId: User ID
    /// - Returns: Avatar image, or `nil` if missing
    func loadAvatarImage(forUserId userId: String) -> UIImage? {
        guard let imageData = loadAvatarData(forUserId: userId) else {
            return nil
        }
        return UIImage(data: imageData)
    }
}

// MARK: - UIImage Extension for Avatar Management

extension UIImage {
    
    /// Save the avatar to the keychain
    /// - Parameters:
    ///   - compressionQuality: JPEG compression quality (0.0 - 1.0)
    /// - Returns: `true` if saved successfully
    func saveAvatarImage(compressionQuality: CGFloat = 0.8) -> Bool {
        guard let currentUserId = getCurrentUserId() else {
            print("UIImage.saveAvatarImage: Unable to get the current user ID")
            return false
        }
        
        return KeychainHelper.shared.saveAvatarImage(self, forUserId: currentUserId, compressionQuality: compressionQuality)
    }
    
    /// Load the avatar from the keychain
    /// - Returns: Avatar image, or `nil` if missing
    static func loadAvatarImage() -> UIImage? {
        guard let currentUserId = getCurrentUserId() else {
            print("UIImage.loadAvatarImage: Unable to get the current user ID")
            return nil
        }
        
        return KeychainHelper.shared.loadAvatarImage(forUserId: currentUserId)
    }
    
    /// Helper to get the current user ID
    private static func getCurrentUserId() -> String? {
        // Requires `FirebaseAuth`
        guard let currentUser = FirebaseAuth.Auth.auth().currentUser else {
            return nil
        }
        return currentUser.uid
    }
    
    /// Helper to get the current user ID (instance version)
    private func getCurrentUserId() -> String? {
        return UIImage.getCurrentUserId()
    }
}
