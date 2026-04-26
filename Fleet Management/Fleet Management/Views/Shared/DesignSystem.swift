//
//  DesignSystem.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 02/01/26.
//

import SwiftUI

// MARK: - Colors
extension Color {
    // Simple purple accent color to match the app
    static let appPurple = Color.purple
}

// MARK: - View Modifiers
struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading) // 👈 KEY LINE
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
    }
}

extension View {
    func cardStyle() -> some View {
        self.modifier(CardModifier())
    }
}

// MARK: - Reusable Components

struct ChipView: View {
    let text: String
    var icon: String? = nil
    
    var body: some View {
        HStack(spacing: 6) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.caption)
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(.subheadline)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.purple.opacity(0.1))
        .foregroundColor(.purple)
        .cornerRadius(8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(text)
    }
}

struct StandardButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    var isLoading: Bool = false
    
    var body: some View {
        Button(action: action) {
            HStack {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .accessibilityLabel("Loading")
                } else {
                    if let icon = icon {
                        Image(systemName: icon)
                            .font(.body)
                            .accessibilityHidden(true)
                    }
                    Text(title)
                        .font(.body)
                        .fontWeight(.semibold)
                }
            }
            .foregroundColor(.white)
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.purple)
            .cornerRadius(10)
        }
        .disabled(isLoading)
        .accessibilityLabel(isLoading ? "\(title), loading" : title)
        .accessibilityHint(isLoading ? "Please wait" : "Double tap to \(title.lowercased())")
    }
}

// MARK: - Page Header
struct PageHeader<Trailing: View>: View {
    let title: String
    let subtitle: String
    var symbolName: String? = nil
    @ViewBuilder var trailing: () -> Trailing
    
    init(
        title: String,
        subtitle: String,
        symbolName: String? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.subtitle = subtitle
        self.symbolName = symbolName
        self.trailing = trailing
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let symbolName {
                Image(systemName: symbolName)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.purple)
                    .frame(width: 44, height: 44)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .accessibilityHeading(.h1)
                
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            trailing()
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
}

// MARK: - Error Alert Modifier
extension View {
    func errorAlert(
        isPresented: Binding<Bool>,
        message: String?
    ) -> some View {
        self.alert("Error", isPresented: isPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message ?? "An error occurred")
        }
    }
}

