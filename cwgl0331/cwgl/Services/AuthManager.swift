
//
//  AuthManager.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//


import Foundation
import FirebaseAuth
import FirebaseFirestore

// MARK: - User Model
struct User {
    let uid: String
    let email: String
    let displayName: String?
    let createdAt: Date
    
    init(uid: String, email: String, displayName: String? = nil, createdAt: Date = Date()) {
        self.uid = uid
        self.email = email
        self.displayName = displayName
        self.createdAt = createdAt
    }
    
    // Build from a Firebase user
    init(from firebaseUser: FirebaseAuth.User) {
        self.uid = firebaseUser.uid
        self.email = firebaseUser.email ?? ""
        self.displayName = firebaseUser.displayName
        self.createdAt = firebaseUser.metadata.creationDate ?? Date()
    }
    
    // Convert to a Firestore dictionary
    func toDictionary() -> [String: Any] {
        return [
            "uid": uid,
            "email": email,
            "displayName": displayName ?? "",
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}

// MARK: - Auth Result
enum AuthResult {
    case success(User)
    case failure(AuthError)
}

// MARK: - Auth Error
enum AuthError: Error, LocalizedError {
    case invalidEmail
    case weakPassword
    case passwordMismatch
    case emailAlreadyInUse
    case userNotFound
    case wrongPassword
    case networkError
    case unknown(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidEmail:
            return "Please enter a valid email address."
        case .weakPassword:
            return "Your password must be at least 6 characters long."
        case .passwordMismatch:
            return "The passwords do not match."
        case .emailAlreadyInUse:
            return "This email address is already registered."
        case .userNotFound:
            return "No account was found for this email address."
        case .wrongPassword:
            return "The password is incorrect."
        case .networkError:
            return "Network connection failed."
        case .unknown(let message):
            return message
        }
    }
}

// MARK: - Auth Manager
class AuthManager: ObservableObject {
    static let shared = AuthManager()
    
    @Published var currentUser: User?
    @Published var isAuthenticated = false
    
    private let auth = Auth.auth()
    private let db = Firestore.firestore()
    
    private init() {
        // Watch auth state changes
        auth.addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                if let user = user {
                    self?.currentUser = User(from: user)
                    self?.isAuthenticated = true
                } else {
                    self?.currentUser = nil
                    self?.isAuthenticated = false
                }
            }
        }
    }
    
    // MARK: - Register
    func register(email: String, password: String, confirmPassword: String, completion: @escaping (AuthResult) -> Void) {
        // Validate input
        guard isValidEmail(email) else {
            completion(.failure(.invalidEmail))
            return
        }
        
        guard password.count >= 6 else {
            completion(.failure(.weakPassword))
            return
        }
        
        guard password == confirmPassword else {
            completion(.failure(.passwordMismatch))
            return
        }
        
        // Register with Firebase
        auth.createUser(withEmail: email, password: password) { [weak self] result, error in
            if let error = error {
                let authError = self?.mapFirebaseError(error) ?? .unknown(error.localizedDescription)
                completion(.failure(authError))
                return
            }
            
            guard let firebaseUser = result?.user else {
                completion(.failure(.unknown("Registration failed.")))
                return
            }
            
            let user = User(from: firebaseUser)
            
            // Save the user in Firestore
            self?.saveUserToFirestore(user) { result in
                switch result {
                case .success:
                    completion(.success(user))
                case .failure(let error):
                    let baseMessage = "Your authentication account was created, but saving the user profile to Firestore failed: \(error.localizedDescription)"
                    self?.rollbackIncompleteRegistration(for: firebaseUser) { rollbackSucceeded in
                        if rollbackSucceeded {
                            completion(.failure(.unknown(baseMessage + " The auth account has been rolled back, so you can try registering again after fixing Firestore.")))
                        } else {
                            completion(.failure(.unknown(baseMessage + " The auth account could not be rolled back automatically.")))
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Login
    func login(email: String, password: String, completion: @escaping (AuthResult) -> Void) {
        // Validate input
        guard isValidEmail(email) else {
            completion(.failure(.invalidEmail))
            return
        }
        
        guard !password.isEmpty else {
            completion(.failure(.weakPassword))
            return
        }
        
        // Sign in with Firebase
        auth.signIn(withEmail: email, password: password) { [weak self] result, error in
            if let error = error {
                let authError = self?.mapFirebaseError(error) ?? .unknown(error.localizedDescription)
                completion(.failure(authError))
                return
            }
            
            guard let firebaseUser = result?.user else {
                completion(.failure(.unknown("Login failed.")))
                return
            }
            
            let user = User(from: firebaseUser)
            completion(.success(user))
        }
    }
    
    // MARK: - Logout
    func logout() {
        do {
            try auth.signOut()
        } catch {
            print("Sign-out failed: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Private Helpers
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format:"SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    private func mapFirebaseError(_ error: Error) -> AuthError {
        guard let authError = error as NSError? else {
            return .unknown(error.localizedDescription)
        }
        
        switch authError.code {
        case AuthErrorCode.invalidEmail.rawValue:
            return .invalidEmail
        case AuthErrorCode.weakPassword.rawValue:
            return .weakPassword
        case AuthErrorCode.emailAlreadyInUse.rawValue:
            return .emailAlreadyInUse
        case AuthErrorCode.userNotFound.rawValue:
            return .userNotFound
        case AuthErrorCode.wrongPassword.rawValue:
            return .wrongPassword
        case AuthErrorCode.networkError.rawValue:
            return .networkError
        default:
            return .unknown(authError.localizedDescription)
        }
    }
    
    private func saveUserToFirestore(_ user: User, completion: @escaping (Result<Void, Error>) -> Void) {
        db.collection("users").document(user.uid).setData(user.toDictionary()) { error in
            if let error {
                print("Failed to save user profile to Firestore: \(error.localizedDescription)")
                completion(.failure(error))
            } else {
                completion(.success(()))
            }
        }
    }

    private func rollbackIncompleteRegistration(for firebaseUser: FirebaseAuth.User, completion: @escaping (Bool) -> Void) {
        firebaseUser.delete { error in
            if let error {
                print("Failed to roll back incomplete auth registration: \(error.localizedDescription)")
                completion(false)
            } else {
                completion(true)
            }
        }
    }
}
