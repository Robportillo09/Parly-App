//
//  AuthViewModel.swift
//  Parly
//
//  Created by Robert Portillo on 10/31/25.
//

import Foundation
import FirebaseAuth
import Combine

final class AuthViewModel: ObservableObject {
    static let authStateDidChangeNotification = Notification.Name("AuthStateDidChange")
    
    private var authStateListenerHandle: AuthStateDidChangeListenerHandle?
    @Published var userId: String?

    init() {
        self.userId = Auth.auth().currentUser?.uid
        authStateListenerHandle = Auth.auth().addStateDidChangeListener { _, user in
            self.userId = user?.uid
            NotificationCenter.default.post(name: AuthViewModel.authStateDidChangeNotification, object: nil)
        }
    }

    func signUp(email: String, password: String) async throws {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        self.userId = result.user.uid
        NotificationCenter.default.post(name: AuthViewModel.authStateDidChangeNotification, object: nil)
    }

    func signIn(email: String, password: String) async throws {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        self.userId = result.user.uid
        NotificationCenter.default.post(name: AuthViewModel.authStateDidChangeNotification, object: nil)
    }

    func signOut() throws {
        try Auth.auth().signOut()
        self.userId = nil
        NotificationCenter.default.post(name: AuthViewModel.authStateDidChangeNotification, object: nil)
    }

    deinit {
        if let handle = authStateListenerHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }
}
