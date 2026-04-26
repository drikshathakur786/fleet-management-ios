//
//  Fleet_ManagementApp.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 02/01/26.
//

import SwiftUI
import Supabase

@main
struct Fleet_ManagementApp: App {
    @StateObject var viewModel = AuthViewModel.shared
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(viewModel)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var viewModel: AuthViewModel
    
    var body: some View {
        ContentView()
        .task {
            await viewModel.isUserAuthenticated()
        }
        .onChange(of: viewModel.isAuthenticated) { isAuthenticated in
            if let isAuthenticated = isAuthenticated {
                handleAuthChange(isAuthenticated)
            }
        }

        .onOpenURL { url in
            Task {
#if DEBUG
                // Avoid logging full deep-link URLs in production (they may contain auth tokens).
                print("Opened URL (scheme=\(url.scheme ?? "nil"), host=\(url.host ?? "nil"), path=\(url.path))")
#endif
                await viewModel.handleDeepLink(url)
            }
        }
        .sheet(isPresented: Binding(
            get: { viewModel.showResetPasswordSheet },
            set: { viewModel.showResetPasswordSheet = $0 }
        )) {
            ResetPasswordView()
                .onAppear { print("DEBUG: ResetPasswordView appeared") }
        }
    
    }
    
    func handleAuthChange(_ isAuthenticated: Bool) {
        Task {
            if isAuthenticated {
                if let user = try? await viewModel.supabase.auth.user() {
                    // Supabase user ID → force lowercase for RevenueCat
                    let userId = user.id.uuidString.lowercased()
                    
                    viewModel.showingAuthView = false
                }
            } else {
                print("Auth changed: Signing out of RevenueCat")
            }
        }
    }
}

