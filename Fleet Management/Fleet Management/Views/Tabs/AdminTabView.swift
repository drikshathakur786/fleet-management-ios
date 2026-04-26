//
//  AdminTabView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 07/01/26.
//

import SwiftUI

struct AdminTabView: View {
    var body: some View {
        if #available(iOS 18.0, *) {
            // iOS 18+ Modern Tab API
            TabView {
                Tab("Home", systemImage: "house.fill") {
                    NavigationStack {
                        AdminHomeView()
                    }
                }
                
                Tab("Tracking", systemImage: "chart.line.uptrend.xyaxis") {
                    NavigationStack {
                        AdminTrackingView()
                    }
                }
                
                Tab("Issues", systemImage: "exclamationmark.triangle.fill") {
                    NavigationStack {
                        AdminIssuesView()
                    }
                }
                
                Tab("Users", systemImage: "person.2.fill") {
                    NavigationStack {
                        AdminUsersView()
                    }
                }
                
                Tab("Profile", systemImage: "person.circle.fill") {
                    NavigationStack {
                        ProfileView()
                    }
                }
            }
        } else {
            // iOS 17 and below fallback
            TabView {
                NavigationView {
                    AdminHomeView()
                }
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                
                NavigationView {
                    AdminTrackingView()
                }
                .tabItem {
                    Label("Tracking", systemImage: "chart.line.uptrend.xyaxis")
                }
                
                NavigationView {
                    AdminIssuesView()
                }
                .tabItem {
                    Label("Issues", systemImage: "exclamationmark.triangle.fill")
                }
                
                NavigationView {
                    AdminUsersView()
                }
                .tabItem {
                    Label("Users", systemImage: "person.2.fill")
                }

                NavigationView {
                    ProfileView()
                }
                .tabItem {
                    Label("Profile", systemImage: "person.circle.fill")
                }
            }
        }
    }
}

#Preview {
    AdminTabView()
}
