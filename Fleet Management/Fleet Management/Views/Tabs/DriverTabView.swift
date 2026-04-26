//
//  DriverTabView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 07/01/26.
//

import SwiftUI

struct DriverTabView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        if #available(iOS 18.0, *) {
            TabView(selection: $selectedTab) {
                Tab("Home", systemImage: "house.fill", value: 0) {
                    NavigationStack {
                        DriverHomeView(selectedTab: $selectedTab)
                    }
                }
                
                Tab("Trips", systemImage: "map.fill", value: 1) {
                    NavigationStack {
                        TripListView()
                    }
                }
                
                Tab("Issues", systemImage: "exclamationmark.triangle.fill", value: 2) {
                    NavigationStack {
                        DriverReportedIssuesView()
                    }
                }
                
                Tab("Profile", systemImage: "person.circle.fill", value: 3) {
                    NavigationStack {
                        ProfileView()
                    }
                }
            }
            .tint(.purple)
        } else {
            TabView(selection: $selectedTab) {
                NavigationStack {
                    DriverHomeView(selectedTab: $selectedTab)
                }
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)
                
                NavigationStack {
                    TripListView()
                }
                .tabItem {
                    Label("Trips", systemImage: "map.fill")
                }
                .tag(1)
                
                NavigationStack {
                    DriverReportedIssuesView()
                }
                .tabItem {
                    Label("Issues", systemImage: "exclamationmark.triangle.fill")
                }
                .tag(2)
                
                NavigationStack {
                    ProfileView()
                }
                .tabItem {
                    Label("Profile", systemImage: "person.circle.fill")
                }
                .tag(3)
            }
            .tint(.purple)
        }
    }
}

#Preview {
    DriverTabView()
        .environmentObject(AuthViewModel.shared)
}


