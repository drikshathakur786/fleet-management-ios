//
//  GreetingHeader.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 22/01/26.
//

import SwiftUI

// MARK: - Greeting Header
struct GreetingHeader: View {
    let role: String?
    let subtitle: String
    
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let timeGreeting: String
        switch hour {
        case 0..<12: timeGreeting = "Good Morning"
        case 12..<17: timeGreeting = "Good Afternoon"
        default: timeGreeting = "Good Evening"
        }
        
        if let role = role {
            return "\(timeGreeting), \(role)"
        } else {
            return timeGreeting
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greeting)
                .font(.system(.largeTitle, design: .rounded))
                .fontWeight(.bold)
                .foregroundStyle(.primary)
                .accessibilityHeading(.h1)
            
            Text(subtitle)
                .font(.system(.largeTitle, design: .rounded))
                .fontWeight(.bold)
                .foregroundStyle(.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.top, 8)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack(spacing: 20) {
        GreetingHeader(role: "Fleet Manager", subtitle: "Let's track your fleet")
        GreetingHeader(role: "Driver", subtitle: "Ready for your trips")
        GreetingHeader(role: nil, subtitle: "Welcome")
    }
    .padding()
}
