//
//  Buttons.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 02/01/26.
//

import Foundation
import SwiftUI
import AuthenticationServices
import Supabase

struct ContinueWithGoogleButton: View {
    @Environment(\.colorScheme) var colorScheme
    @EnvironmentObject var viewModel: AuthViewModel
    
    var body: some View {
        Button(action: loginWithGoogleAction) {
            HStack(spacing: 12) {
                Image(.googleLogo)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                    .accessibilityHidden(true)

                Text("Continue with Google")
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(colorScheme == .light ? .black : .white)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color(.secondarySystemBackground))
            .cornerRadius(10)
        }
        .accessibilityLabel("Continue with Google")
        .accessibilityHint("Sign in using your Google account")
    }
    
    func loginWithGoogleAction() {
        Task {
            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let rootViewController = windowScene.windows.first?.rootViewController else {
#if DEBUG
                print("Could not find root view controller")
#endif
                return
            }
            
            do {
                try await viewModel.signInWithGoogle(presenting: rootViewController)
                #if DEBUG
                print("Sign in with Google successful")
                #endif
            } catch {
#if DEBUG
                print("Sign in with Google failed: \(error.localizedDescription)")
#endif
            }
        }
    }
}


struct ContinueWithAppleButton: View {
    @Environment(\.colorScheme) var colorScheme
    @EnvironmentObject var viewModel: AuthViewModel
    
    var body: some View {
        SignInWithAppleButton { request in
            request.requestedScopes = [.email, .fullName]
        } onCompletion: { result in
            loginWithAppleAction(result: result)
        }
        .signInWithAppleButtonStyle(colorScheme == .light ? .black : .white)
        .frame(height: 50)
        .cornerRadius(10)
        .accessibilityLabel("Continue with Apple")
        .accessibilityHint("Sign in using your Apple ID")
    }
    
    func loginWithAppleAction(result: Result<ASAuthorization, Error>) {
        Task {
            do {
                guard let credential = try result.get().credential as? ASAuthorizationAppleIDCredential else {
                    return
                }
                
                guard let idToken = credential.identityToken.flatMap({ String(data: $0, encoding: .utf8) }) else {
                    return
                }
                
                
                try await viewModel.signInWithApple(idToken: idToken, fullName: credential.fullName)
#if DEBUG
                print("Sign in with Apple successful")
#endif
            } catch {
#if DEBUG
                print("Sign in with Apple failed: \(error.localizedDescription)")
#endif
            }
        }
    }
}


struct ContinueWithEmail: View {
    @EnvironmentObject var viewModel: AuthViewModel
    
    var type: ContinueType
    var isDisabled: Bool = false
    var action: () -> Void {
        switch type {
        case .login: return login
        case .signUp: return signUp
        }
    }
    
    enum ContinueType: String {
        case signUp = "Sign Up"
        case login = "Login"
    }
    
    var body: some View {
        Button(action: action) {
            Text(type.rawValue)
                .font(.body)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue.opacity(isDisabled ? 0.6 : 1))
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .cornerRadius(10)
        }
        .disabled(isDisabled)
        .accessibilityLabel(type.rawValue)
        .accessibilityHint(isDisabled ? "Button is disabled" : "Double tap to \(type == .login ? "sign in" : "create account")")
        .accessibilityValue(isDisabled ? "Disabled" : "")
    }
    
    func login() {
        Task {
            try? await viewModel.signIn()
        }
    }
    
    func signUp() {
        Task {
            try? await viewModel.signUp()
        }
    }
}

