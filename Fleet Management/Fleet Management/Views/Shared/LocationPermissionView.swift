//
//  LocationPermissionView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import SwiftUI
import CoreLocation

struct LocationPermissionView: View {
    @ObservedObject private var locationManager = LocationManager.shared
    @Environment(\.dismiss) var dismiss
    @State private var hasRequestedPermission = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Spacer()
                
                // Icon
                Image(systemName: "location.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.purple)
                
                // Title
                Text("Location Access Required")
                    .font(.title)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                
                // Description
                Text("To monitor when you enter or exit your route area, we need location access. This allows us to alert you if you go off-route, even when the app is not actively open.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                // Features
                VStack(alignment: .leading, spacing: 16) {
                    FeatureRow(
                        icon: "map.fill",
                        title: "Route Tracking",
                        description: "Monitor your progress along the assigned route"
                    )
                    
                    FeatureRow(
                        icon: "shield.checkered",
                        title: "Safety Monitoring",
                        description: "Ensure you stay within designated areas"
                    )
                    
                    FeatureRow(
                        icon: "chart.line.uptrend.xyaxis",
                        title: "Trip Analytics",
                        description: "Accurate distance and time tracking"
                    )
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
                
                // Action Button
                Button(action: {
                    // Request Always permission for geofence monitoring
                    hasRequestedPermission = true
                    locationManager.requestAlwaysAuthorization()
                }) {
                    Text("Enable Location Access")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple)
                        .cornerRadius(12)
                }
                .padding(.horizontal)
                
                // Status Text
                Text(statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                // Settings Button (if denied)
                if locationManager.authorizationStatus == .denied {
                    Button(action: {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        Text("Open Settings")
                            .font(.subheadline)
                            .foregroundStyle(.purple)
                    }
                }
                
                // Skip button if permission already requested
                if hasRequestedPermission {
                    Button(action: {
                        dismiss()
                    }) {
                        Text("I'll do this later")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)
                }
            }
            .padding(.vertical)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
            .onChange(of: locationManager.authorizationStatus) { _, newStatus in
                if newStatus == .authorizedAlways || newStatus == .authorizedWhenInUse {
                    dismiss()
                }
            }
        }
    }
    
    private var statusText: String {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            return "Tap the button above to grant location access"
        case .denied:
            return "Location access is currently denied. Please enable it in Settings."
        case .restricted:
            return "Location access is restricted on this device"
        case .authorizedWhenInUse:
            return "Please select \"Always Allow\" for background tracking"
        case .authorizedAlways:
            return "Location access granted"
        @unknown default:
            return ""
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.purple)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    LocationPermissionView()
}
