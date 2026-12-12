//
//  LoginView.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/10/25.
//
import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) var dismiss

    @State private var email: String = ""
    @State private var password: String = ""
    @State private var isRegisterMode: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text(isRegisterMode ? "Register" : "Login")
                    .font(.largeTitle)
                    .padding(.top, 20)
                    .bold()

                // MARK: - Email & Password
                VStack(spacing: 12) {
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)

                    SecureField("Password", text: $password)
                        .textContentType(.password)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)
                }
                .padding(.horizontal)

                // MARK: - Login/Register Button
                Button(action: {
                    Task {
                        if isRegisterMode {
                            await authVM.register(email: email, password: password)
                        } else {
                            await authVM.login(email: email, password: password)
                        }
                    }
                }) {
                    Text(isRegisterMode ? "Register" : "Login")
                        .bold()
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(10)
                }
                .padding(.horizontal)
                .disabled(authVM.isLoading)

                if let error = authVM.errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                // MARK: - Toggle between Login/Register
                Button(action: { isRegisterMode.toggle() }) {
                    Text(isRegisterMode ? "Already have an account? Login" : "Don't have an account? Register")
                        .font(.subheadline)
                        .foregroundColor(.blue)
                }

                Divider().padding(.vertical)

                // MARK: - Google Sign-In
                VStack(spacing: 12) {
                    Button(action: {
                        Task { await authVM.signInWithGoogle() }
                    }) {
                        HStack {
                            Image(systemName: "globe")
                            Text("Sign in with Google")
                                .bold()
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red)
                        .cornerRadius(10)
                    }
                    .disabled(authVM.isLoading)
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top)
            .overlay {
                if authVM.isLoading {
                    ProgressView("Please wait...")
                        .padding()
                        .background(.ultraThinMaterial)
                        .cornerRadius(12)
                        .shadow(radius: 4)
                }
            }
            .onChange(of: authVM.user) { newUser in
                if newUser != nil {
                    dismiss()
                }
            }
        }
    }
}



