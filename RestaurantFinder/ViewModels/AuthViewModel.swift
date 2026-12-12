//
//  AuthViewModel.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/10/25.
//
import SwiftUI
import FirebaseCore
import FirebaseAuth
import GoogleSignIn
import GoogleSignInSwift

@MainActor
class AuthViewModel: ObservableObject {
    @Published var user: User?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    init() {
        Auth.auth().addStateDidChangeListener { _, user in
            self.user = user
        }
    }

    // MARK: - Email/Password Login
    func login(email: String, password: String) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            self.user = result.user
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func register(email: String, password: String) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            self.user = result.user
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func logout() {
        do {
            try Auth.auth().signOut()
            user = nil
            FavoritesManager.shared.clearFavorites()
        } catch {
            print("Logout failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Google Sign-In
    func signInWithGoogle() async {
        isLoading = true
        defer { isLoading = false }

        guard let rootVC = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first?.windows.first?.rootViewController else { return }

        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootVC)
            let idToken = try result.user.idToken?.tokenString
            let accessToken = result.user.accessToken.tokenString

            guard let idToken = idToken else {
                self.errorMessage = "Google ID Token not found."
                return
            }

            let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
            let authResult = try await Auth.auth().signIn(with: credential)
            self.user = authResult.user

        } catch {
            self.errorMessage = error.localizedDescription
        }
    }
}

