//
//  StatusBadges.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 22/01/26.
//

import SwiftUI

// MARK: - Vehicle Status Badge
struct VehicleStatusBadge: View {
    let status: VehicleStatus
    
    var body: some View {
        Text(status.displayName)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(statusColor)
            .cornerRadius(8)
    }
    
    private var statusColor: Color {
        switch status {
        case .available: return .green
        case .inUse: return .blue
        case .maintenance: return .orange
        case .outOfService: return .red
        }
    }
}

// MARK: - Trip Status Badge
struct TripStatusBadge: View {
    let status: TripStatus
    
    var body: some View {
        Text(status.displayName)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(statusColor)
            .cornerRadius(8)
            .accessibilityLabel("Trip status: \(status.displayName)")
    }
    
    private var statusColor: Color {
        switch status {
        case .scheduled: return .orange
        case .inProgress: return .blue
        case .completed: return .green
        case .cancelled: return .red
        }
    }
}

// MARK: - Maintenance Status Badge
struct MaintenanceStatusBadge: View {
    let status: MaintenanceStatus
    
    var body: some View {
        Text(status.displayName)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(statusColor)
            .cornerRadius(8)
            .accessibilityLabel("Maintenance status: \(status.displayName)")
    }
    
    private var statusColor: Color {
        switch status {
        case .scheduled: return .blue
        case .inProgress: return .orange
        case .completed: return .green
        case .overdue: return .red
        case .deferred: return .gray
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        VStack(alignment: .leading, spacing: 8) {
            Text("Vehicle Status")
                .font(.headline)
            HStack {
                VehicleStatusBadge(status: .available)
                VehicleStatusBadge(status: .inUse)
                VehicleStatusBadge(status: .maintenance)
                VehicleStatusBadge(status: .outOfService)
            }
        }
        
        VStack(alignment: .leading, spacing: 8) {
            Text("Trip Status")
                .font(.headline)
            HStack {
                TripStatusBadge(status: .scheduled)
                TripStatusBadge(status: .inProgress)
                TripStatusBadge(status: .completed)
                TripStatusBadge(status: .cancelled)
            }
        }
        
        VStack(alignment: .leading, spacing: 8) {
            Text("Maintenance Status")
                .font(.headline)
            HStack {
                MaintenanceStatusBadge(status: .scheduled)
                MaintenanceStatusBadge(status: .inProgress)
                MaintenanceStatusBadge(status: .completed)
                MaintenanceStatusBadge(status: .overdue)
                MaintenanceStatusBadge(status: .deferred)
            }
        }
    }
    .padding()
}
