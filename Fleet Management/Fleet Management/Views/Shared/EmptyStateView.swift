//
//  EmptyStateView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 22/01/26.
//

import SwiftUI

// MARK: - Empty State View
struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundStyle(.purple.opacity(0.3))
            
            Text(title)
                .font(.headline)
                .foregroundStyle(.secondary)
            
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.purple)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 40)
            }
        }
        .padding(40)
    }
}

#Preview {
    VStack {
        EmptyStateView(
            icon: "car.fill",
            title: "No vehicles found",
            message: "Add vehicles to start tracking"
        )
        
        EmptyStateView(
            icon: "bell.slash.fill",
            title: "No notifications",
            message: "All caught up!",
            actionTitle: "Refresh",
            action: {}
        )
    }
}
