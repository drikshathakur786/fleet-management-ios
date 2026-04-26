//
//  AuthViewModel.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 02/01/26.
//

import Foundation
import SwiftUI
import Supabase
import GoogleSignIn
import Combine

enum AuthAction: String, CaseIterable {
    case signUp = "Sign Up"
    case signIn = "Sign In"
}

enum UserRole: String, CaseIterable, Codable {
    case admin
    case driver
    case maintainer
    
    var displayName: String {
        switch self {
        case .admin: return "Fleet Manager"
        case .driver: return "Driver"
        case .maintainer: return "Maintenance Personal"
        }
    }
}

@MainActor
final class AuthViewModel: ObservableObject {
    
    // MARK: - Published States
    @Published var isAuthenticated: Bool? = nil
    @Published var authAction: AuthAction = .signIn
    
    @Published var showingAuthView = false
    @Published var name = ""
    @Published var email = ""
    @Published var password = ""
    @Published var userRole: UserRole? = nil
    
    @Published var errorMessage = ""
    @Published var showError = false
    @Published var showEmailConfirmationAlert = false
    @Published var showForgotPasswordSuccess = false
    
    @Published var showResetPasswordSheet = false
    @Published var mustSetPassword = false
    
    static let shared = AuthViewModel()
    
    private init() {}
    
    // MARK: - Validation
    var isValidEmail: Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
    
    var isValidPassword: Bool {
        return password.count >= 6
    }
    
    // MARK: - Supabase Client
    let supabase = SupabaseClient(
        supabaseURL: Secrets.projectURL,
        supabaseKey: Secrets.apiKey,
        options: .init(
            auth: .init(
                emitLocalSessionAsInitialSession: true
            )
        )
    )
    
}


// MARK: - Email Password Auth
extension AuthViewModel {
    
    func signIn() async throws {
        do {
            // In newer Supabase versions, we just await the call.
            _ = try await supabase.auth.signIn(email: self.email, password: self.password)
#if DEBUG
            print("Sign in successful")
#endif
            await self.isUserAuthenticated()
        } catch {
            self.errorMessage = error.localizedDescription
            self.showError = true
        }
    }
    
    func signUp() async throws {
        do {
            _ = try await supabase.auth.signUp(
                email: self.email,
                password: self.password,
                data: ["full_name": .string(self.name)],
                redirectTo: URL(string: "drikshathakur.fms://login")
            )
#if DEBUG
            print("Sign up request submitted")
#endif
            
            self.showEmailConfirmationAlert = true
        } catch {
            self.errorMessage = error.localizedDescription
            self.showError = true
        }
    }
    
    func signOut() async throws {
        try await supabase.auth.signOut()
        self.isAuthenticated = false
        self.userRole = nil
        self.mustSetPassword = false
        self.showResetPasswordSheet = false
    }

    /// Deletes the currently authenticated user's Supabase account.
    ///
    /// Server-side expectation:
    /// - A `public.delete_user()` RPC exists (SECURITY DEFINER) that deletes `auth.users` for `auth.uid()`.
    /// - The function is `GRANT EXECUTE`'d to `authenticated`.
    func deleteAccount() async throws {
        try await supabase.rpc("delete_user").execute()

        try? await supabase.auth.signOut()

        self.isAuthenticated = false
        self.name = ""
        self.email = ""
        self.password = ""
    }
    
    func forgotPassword() async throws {
        do {
            try await supabase.auth.resetPasswordForEmail(
                self.email,
                redirectTo: URL(string: "drikshathakur.fms://forgot-password")
            )
            
            self.showForgotPasswordSuccess = true
        } catch {
            self.errorMessage = error.localizedDescription
            self.showError = true
        }
    }
}


// MARK: - OAuth Flow
extension AuthViewModel {
    
    func signInWithGoogle(presenting viewController: UIViewController) async throws {
        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: viewController)
        
        guard let idToken = result.user.idToken?.tokenString else {
            throw URLError(.badServerResponse)
        }
        
        try await supabase.auth.signInWithIdToken(
            credentials: .init(
                provider: .google,
                idToken: idToken
            )
        )
        
        await self.isUserAuthenticated()
    }

    func signInWithApple(idToken: String, fullName: PersonNameComponents?) async throws {
        try await supabase.auth.signInWithIdToken(
            credentials: .init(
                provider: .apple,
                idToken: idToken
            )
        )
        
        // Apple only provides the user's full name on the first sign-in
        // Save it to user metadata if available
        if let fullName = fullName {
            var nameParts: [String] = []
            if let givenName = fullName.givenName {
                nameParts.append(givenName)
            }
            if let middleName = fullName.middleName {
                nameParts.append(middleName)
            }
            if let familyName = fullName.familyName {
                nameParts.append(familyName)
            }
            
            let fullNameString = nameParts.joined(separator: " ")
            
            if !fullNameString.isEmpty {
                try await supabase.auth.update(
                    user: UserAttributes(
                        data: [
                            "full_name": .string(fullNameString),
                            "given_name": .string(fullName.givenName ?? ""),
                            "family_name": .string(fullName.familyName ?? "")
                        ]
                    )
                )
            }
        }
        
        await self.isUserAuthenticated()
    }
}


// MARK: - Deep Link Handling
extension AuthViewModel {
    
    func handleDeepLink(_ url: URL) async {
        let urlString = url.absoluteString.lowercased()
        
        if urlString.contains("forgot-password") {
            await resetPasswordDeepLink(url)
        } else if urlString.contains("login") {
            await loginDeepLink(url)
        } else if urlString.contains("invite") {
            await inviteDeepLink(url)
        } else {
#if DEBUG
            // Avoid logging full URL; just log that it was unrecognized.
            print("Unknown deep link received")
#endif
        }
    }
    
    func resetPasswordDeepLink(_ url: URL) async {
        do {
            try await supabase.auth.session(from: url)
            await fetchUserInfo()
            // If we successfully get a session from the URL, it means the user clicked the reset link
            // and is now authenticated with a recovery token. We can show the reset password sheet.
            self.showResetPasswordSheet = true
        } catch {
#if DEBUG
            print("Deep link error: \(error)")
#endif
        }
    }
    
    func loginDeepLink(_ url: URL) async {
        do {
            let session = try await supabase.auth.session(from: url)
            self.isAuthenticated = !session.isExpired
            
            // Fetch user info
            await fetchUserInfo()
            await fetchUserRole()
            
        } catch {
            self.isAuthenticated = false
        }
    }
    
    func inviteDeepLink(_ url: URL) async {
        print("DEBUG: Processing invite deep link: \(url)")
        do {
            let session = try await supabase.auth.session(from: url)
            print("DEBUG: Session obtained from deep link. User ID: \(session.user.id)")
            self.isAuthenticated = !session.isExpired
            
            await fetchUserInfo()
            await fetchUserRole()
        } catch {
            print("DEBUG: SDK session(from:) failed: \(error). Attempting manual parsing.")
            // Fallback: Parse fragment manually for implicit flow
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: true),
               let fragment = components.fragment {
                
                let params = fragment.components(separatedBy: "&")
                    .map { $0.components(separatedBy: "=") }
                    .reduce(into: [String: String]()) { dict, pair in
                        if pair.count == 2 {
                            dict[pair[0]] = pair[1]
                        }
                    }
                
                if let accessToken = params["access_token"],
                   let refreshToken = params["refresh_token"] {
                    do {
                        print("DEBUG: Manual parsing successful. Setting session.")
                        let session = try await supabase.auth.setSession(accessToken: accessToken, refreshToken: refreshToken)
                        self.isAuthenticated = true // Session is valid if set successfully
                        await fetchUserInfo()
                        await fetchUserRole()
                        return
                    } catch {
                        print("DEBUG: Failed to set session manually: \(error)")
                    }
                }
            }
            
            self.isAuthenticated = false
        }
    }
    
    func updatePassword(password: String) async throws {
        do {
            try await supabase.auth.update(user: UserAttributes(password: password))
            // If this was a first-login password setup, clear the server-side flag.
            if self.mustSetPassword {
                // Best-effort; if it fails we still let the user proceed, but they'll be asked again next launch.
                try? await supabase.rpc("clear_must_set_password").execute()
            }
            self.showResetPasswordSheet = false
            self.mustSetPassword = false
        } catch {
            self.errorMessage = error.localizedDescription
            self.showError = true
            throw error
        }
    }
}


// MARK: - User Data and Session
extension AuthViewModel {
    func fetchUserInfo() async {
        if let user = try? await supabase.auth.user() {
            self.email = user.email ?? ""
            
            if let fullNameJson = user.userMetadata["full_name"],
               case let .string(fullName) = fullNameJson {
                self.name = fullName
            }
        }
    }

    private struct ProfileRoleRow: Decodable {
        let role: String?
        let must_set_password: Bool?
    }
    
    func fetchUserRole() async {
        do {
            let user = try await supabase.auth.user()
            
            let row: ProfileRoleRow = try await supabase
                .from("profiles")
                .select("role, must_set_password")
                .eq("id", value: user.id)
                .single()
                .execute()
                .value
            guard let role = row.role?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !role.isEmpty
            else {
                self.userRole = nil
                // Still evaluate must_set_password even if role isn't assigned yet.
                let mustSet = row.must_set_password ?? false
                self.mustSetPassword = mustSet
                if mustSet {
                    self.showResetPasswordSheet = true
                }
                return
            }
            self.userRole = UserRole(rawValue: role.lowercased())

            // Enforce first-login password setup.
            let mustSet = row.must_set_password ?? false
            self.mustSetPassword = mustSet
                if mustSet {
                    print("DEBUG: must_set_password is TRUE. Showing reset sheet.")
                    // Add a small delay to allow the root view to transition (Login -> Content)
                    // before trying to present the sheet.
                    try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s
                    self.showResetPasswordSheet = true
                } else {
                    print("DEBUG: must_set_password is FALSE.")
                }
            } catch {
                print("DEBUG: Error fetching user role: \(error)")
                self.userRole = nil
#if DEBUG
            print("Failed to fetch must_set_password: \(error)")
#endif
            // Don't change `mustSetPassword` on failure; keep whatever the UI currently expects.
#if DEBUG
            print("Failed to fetch user role: \(error)")
#endif
        }
    }
    
    func isUserAuthenticated() async {
        do {
            // 1. Check if we have a local session
            let session = try await supabase.auth.session
            
            // 2. If the local token is expired, we are definitely not logged in
            if session.isExpired {
                self.isAuthenticated = false
                return
            }
            
            // 3. CRITICAL STEP: Verify against the server
            // We try to fetch the user. If they are deleted, this throws an error.
            let _ = try await supabase.auth.user()
            
            // 4. If we survive the line above, the user is real and valid
            self.isAuthenticated = true
            
            // 5. Fetch details
            await fetchUserInfo()
            await fetchUserRole()
            
        } catch {
            // 6. If ANY error occurs (e.g. User Not Found, Token Invalid), log out
#if DEBUG
            print("Session verification failed: \(error)")
#endif
            self.isAuthenticated = false
            
            // Optional: Clean up any stuck local data
            try? await supabase.auth.signOut()
        }
    }
}

