//
//  AuthenticationView.swift
//  SecureChat
//

import SwiftUI

struct AuthenticationView: View {
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @State private var isSignUp = false
    
    var body: some View {
        ZStack {
            // Background
            Color(red: 0.09, green: 0.10, blue: 0.10)
                .ignoresSafeArea()
            
            if isSignUp {
                SignUpView(isSignUp: $isSignUp)
            } else {
                LoginView(isSignUp: $isSignUp)
            }
        }
    }
}

// MARK: - Login View

struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @Binding var isSignUp: Bool
    
    @State private var username = ""
    @State private var password = ""
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // Logo and Title
            VStack(spacing: 12) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)
                
                Text("Secure Chat")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(.white)
                
                Text("End-to-end encrypted messaging")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            .padding(.bottom, 40)
            
            // Form
            VStack(spacing: 16) {
                CustomTextField(
                    icon: "person.fill",
                    placeholder: "Username or Email",
                    text: $username
                )
                
                CustomTextField(
                    icon: "lock.fill",
                    placeholder: "Password",
                    text: $password,
                    isSecure: true
                )
                
                if let error = authViewModel.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(.horizontal)
                }
                
                Button(action: {
                    Task {
                        await authViewModel.logIn(username: username, password: password)
                    }
                }) {
                    if authViewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Text("Log In")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color.blue)
                .cornerRadius(12)
                .disabled(authViewModel.isLoading || username.isEmpty || password.isEmpty)
            }
            .padding(.horizontal, 32)
            
            Spacer()
            
            // Sign Up Link
            HStack {
                Text("Don't have an account?")
                    .foregroundColor(.gray)
                
                Button("Sign Up") {
                    isSignUp = true
                }
                .foregroundColor(.blue)
                .fontWeight(.semibold)
            }
            .padding(.bottom, 40)
            
            // Security Notice
            HStack(spacing: 8) {
                Image(systemName: "lock.shield")
                    .font(.caption)
                Text("Protected by end-to-end encryption")
                    .font(.caption)
            }
            .foregroundColor(.gray)
            .padding(.bottom, 20)
        }
    }
}

// MARK: - Sign Up View

struct SignUpView: View {
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @Binding var isSignUp: Bool
    
    @State private var username = ""
    @State private var email = ""
    @State private var displayName = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 12) {
                    Image(systemName: "person.badge.plus.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.blue)
                    
                    Text("Create Account")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                    
                    Text("Join the most secure messaging platform")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                .padding(.top, 60)
                .padding(.bottom, 20)
                
                // Form
                VStack(spacing: 16) {
                    CustomTextField(
                        icon: "person.fill",
                        placeholder: "Username",
                        text: $username
                    )
                    
                    CustomTextField(
                        icon: "envelope.fill",
                        placeholder: "Email",
                        text: $email
                    )
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    
                    CustomTextField(
                        icon: "person.text.rectangle",
                        placeholder: "Display Name (optional)",
                        text: $displayName
                    )
                    
                    CustomTextField(
                        icon: "lock.fill",
                        placeholder: "Password",
                        text: $password,
                        isSecure: true
                    )
                    
                    CustomTextField(
                        icon: "lock.fill",
                        placeholder: "Confirm Password",
                        text: $confirmPassword,
                        isSecure: true
                    )
                    
                    if let error = authViewModel.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal)
                    }
                    
                    Button(action: {
                        Task {
                            await authViewModel.signUp(
                                username: username,
                                email: email,
                                password: password,
                                displayName: displayName.isEmpty ? nil : displayName
                            )
                        }
                    }) {
                        if authViewModel.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("Sign Up")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color.blue)
                    .cornerRadius(12)
                    .disabled(authViewModel.isLoading || !isFormValid)
                }
                .padding(.horizontal, 32)
                
                // Login Link
                HStack {
                    Text("Already have an account?")
                        .foregroundColor(.gray)
                    
                    Button("Log In") {
                        isSignUp = false
                    }
                    .foregroundColor(.blue)
                    .fontWeight(.semibold)
                }
                .padding(.top, 20)
                
                // Security Notice
                HStack(spacing: 8) {
                    Image(systemName: "key.fill")
                        .font(.caption)
                    Text("Encryption keys will be generated upon signup")
                        .font(.caption)
                }
                .foregroundColor(.gray)
                .padding(.bottom, 40)
            }
        }
    }
    
    private var isFormValid: Bool {
        !username.isEmpty &&
        !email.isEmpty &&
        !password.isEmpty &&
        password.count >= 8 &&
        password == confirmPassword
    }
}

// MARK: - Custom Text Field

struct CustomTextField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.gray)
                .frame(width: 20)
            
            if isSecure {
                SecureField(placeholder, text: $text)
                    .foregroundColor(.white)
            } else {
                TextField(placeholder, text: $text)
                    .foregroundColor(.white)
                    .textInputAutocapitalization(.never)
            }
        }
        .padding()
        .background(Color(red: 0.14, green: 0.15, blue: 0.16))
        .cornerRadius(12)
    }
}

struct AuthenticationView_Previews: PreviewProvider {
    static var previews: some View {
        AuthenticationView()
            .environmentObject(AuthenticationViewModel())
    }
}
