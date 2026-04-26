//
//  ContentView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 02/01/26.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    var body: some View {
        if authViewModel.isAuthenticated == true {
            if let role = authViewModel.userRole {
                switch role {
                case .admin:
                    AdminTabView()
                case .driver:
                    DriverTabView()
                case .maintainer:
                    MaintainerTabView()
                }
            } else {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Loading your role…")
                        .foregroundStyle(.secondary)
                        .font(.callout)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } else {
            if authViewModel.authAction == .signIn {
                LoginView()
            } else {
                SignUpView()
            }
        }
    }
}

#Preview {
    ContentView()
}
