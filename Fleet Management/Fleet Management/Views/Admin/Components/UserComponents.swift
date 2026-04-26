//
//  UserComponents.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 11/01/26.
//

import SwiftUI

// MARK: - User Card Component
struct UserCard: View {
    let user: UserInfo
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            Circle()
                .fill(roleColor(for: user.role).opacity(0.2))
                .frame(width: 50, height: 50)
                .overlay(
                    Text(user.email?.prefix(1).uppercased() ?? "?")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundStyle(roleColor(for: user.role))
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(user.email ?? "No Email")
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                HStack(spacing: 8) {
                    Text(user.role.capitalized)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(roleColor(for: user.role))
                        .cornerRadius(6)
                    
                    if let lastSignIn = user.last_sign_in {
                        Text("Active \(formatDate(lastSignIn))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Never logged in")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("User: \(user.email ?? "No Email"), role: \(user.role.capitalized)\(user.last_sign_in != nil ? ", active \(formatDate(user.last_sign_in!))" : ", never logged in")")
        .accessibilityHint("Double tap to view user details")
    }
    
    private func roleColor(for role: String) -> Color {
        switch role.lowercased() {
        case "admin": return .purple
        case "driver": return .blue
        case "maintainer": return .orange
        default: return .gray
        }
    }
    
    private func formatDate(_ isoString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = formatter.date(from: isoString) else { return "recently" }
        
        let now = Date()
        let interval = now.timeIntervalSince(date)
        
        if interval < 3600 {
            return "recently"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "\(hours)h ago"
        } else if interval < 604800 {
            let days = Int(interval / 86400)
            return "\(days)d ago"
        } else {
            let displayFormatter = DateFormatter()
            displayFormatter.dateStyle = .short
            return displayFormatter.string(from: date)
        }
    }
}

// MARK: - Filter Pill Component
struct FilterPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundStyle(isSelected ? .white : .purple)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.purple : Color.purple.opacity(0.1))
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.purple.opacity(isSelected ? 0 : 0.3), lineWidth: 1)
                )
        }
        .accessibilityLabel(title)
        .accessibilityHint(isSelected ? "Selected filter. Double tap to deselect" : "Double tap to filter by \(title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
