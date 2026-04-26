//
//  MaintainerTabView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 07/01/26.
//

import SwiftUI

struct MaintainerTabView: View {
    var body: some View {
        if #available(iOS 18.0, *) {
            // iOS 18+ Modern Tab API
            TabView {
                Tab("Dashboard", systemImage: "chart.bar.fill") {
                    NavigationStack {
                        MaintainerDashboardView()
                    }
                }
                
                Tab("Schedule", systemImage: "calendar.badge.clock") {
                    NavigationStack {
                        MaintainerScheduleView()
                    }
                }
                
                Tab("Vehicles", systemImage: "car.2.fill") {
                    NavigationStack {
                        MaintainerVehiclesView()
                    }
                }
                
                Tab("Inventory", systemImage: "shippingbox.fill") {
                    NavigationStack {
                        MaintainerInventoryView()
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
                    MaintainerDashboardView()
                }
                .tabItem {
                    Label("Dashboard", systemImage: "chart.bar.fill")
                }
                
                NavigationView {
                    MaintainerScheduleView()
                }
                .tabItem {
                    Label("Schedule", systemImage: "calendar.badge.clock")
                }
                
                NavigationView {
                    MaintainerVehiclesView()
                }
                .tabItem {
                    Label("Vehicles", systemImage: "car.2.fill")
                }
                
                NavigationView {
                    MaintainerInventoryView()
                }
                .tabItem {
                    Label("Inventory", systemImage: "shippingbox.fill")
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
    MaintainerTabView()
        .environmentObject(AuthViewModel.shared)
}


