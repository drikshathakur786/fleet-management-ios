//
//  DriverHomeView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct DriverReportedIssuesView: View {
    @StateObject private var maintenanceViewModel = MaintenanceViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @Environment(\.colorScheme) var colorScheme
    @State private var showingReportIssue = false
    @State private var isLoading = true
    
    var myReportedIssues: [MaintenanceRecord] {
        maintenanceViewModel.maintenanceRecords.filter { record in
            // Filter for issues reported by current driver (can be expanded with user tracking)
            record.status == .scheduled || record.status == .inProgress
        }
    }
    
    var body: some View {
        ZStack {
            // Background
            Color(UIColor.systemBackground)
                .ignoresSafeArea()
            
            if isLoading {
                ProgressView()
                    .tint(.purple)
                    .scaleEffect(1.5)
            } else {
                ScrollView {
                    VStack(spacing: 20) {
                        if myReportedIssues.isEmpty {
                        // Empty state
                        VStack(spacing: 16) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.green)
                            
                            Text("No Active Issues")
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text("All your reported issues have been resolved")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 100)
                    } else {
                        // Issues list
                        ForEach(myReportedIssues) { issue in
                            IssueCard(issue: issue, vehicle: vehicleViewModel.vehicles.first(where: { $0.id == issue.vehicleId }))
                        }
                        }
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("Issues")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    showingReportIssue = true
                }) {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Report Issue")
                .accessibilityHint("Double tap to report a new vehicle issue")
            }
        }
        .sheet(isPresented: $showingReportIssue) {
            ReportIssueView()
        }
        .task {
            // Only fetch if not already loaded
            if maintenanceViewModel.maintenanceRecords.isEmpty {
                await maintenanceViewModel.fetchMaintenanceRecords()
            }
            if vehicleViewModel.vehicles.isEmpty {
                await vehicleViewModel.fetchVehicles()
            }
            isLoading = false
        }
    }
}

struct IssueCard: View {
    let issue: MaintenanceRecord
    let vehicle: Vehicle?
    @Environment(\.colorScheme) var colorScheme
    
    var statusColor: Color {
        switch issue.status {
        case .scheduled:
            return .orange
        case .inProgress:
            return .blue
        case .completed:
            return .green
        case .overdue:
            return .red
        case .deferred:
            return .gray
        }
    }
    
    var statusText: String {
        switch issue.status {
        case .scheduled:
            return "Pending Review"
        case .inProgress:
            return "In Progress"
        case .completed:
            return "Completed"
        case .overdue:
            return "Overdue"
        case .deferred:
            return "Deferred"
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header: Vehicle Info & Status
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    if let vehicle = vehicle {
                        Text("\(vehicle.make) \(vehicle.model)")
                            .font(.headline)
                            .fontWeight(.bold) // Stronger emphasis
                            .foregroundColor(.primary)
                        
                        Text(vehicle.licensePlate)
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(6)
                    }
                }
                
                Spacer()
                
                // Status badge
                Text(statusText)
                    .font(.caption)
                    .fontWeight(.bold)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(statusColor.opacity(0.1))
                    .foregroundColor(statusColor)
                    .clipShape(Capsule())
            }
            
            // Content Section
            VStack(alignment: .leading, spacing: 12) {
                // Issue Type Header with Icon
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(statusColor.opacity(0.1))
                            .frame(width: 40, height: 40)
                        
                        Image(systemName: maintenanceTypeIcon(issue.maintenanceType))
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(statusColor)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(issue.maintenanceType.displayName)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                        
                        Text("Maintenance Type")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                
                // Description
                if let description = issue.description, !description.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("DESCRIPTION")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.secondary)
                            .padding(.leading, 2)
                        
                        Text(description)
                            .font(.body) // Use standard body font
                            .foregroundColor(.primary)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.primary.opacity(0.04)) // Subtle background
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.primary.opacity(0.05), lineWidth: 1)
                            )
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 4)
                }
            }
            
            // Footer: Date & Progress
            HStack(alignment: .center) {
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(formattedDate(issue.scheduledDate))
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if issue.status == .inProgress {
                   HStack(spacing: 6) {
                       ProgressView()
                          .scaleEffect(0.8)
                       Text("Processing")
                           .font(.caption)
                           .foregroundColor(.secondary)
                   }
                }
            }
            .padding(.top, 4)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.06), radius: 15, x: 0, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.primary.opacity(0.03), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Issue: \(issue.title), type \(issue.maintenanceType.displayName), status \(statusText)\(vehicle != nil ? ", vehicle \(vehicle!.vehicleNumber)" : ""), scheduled \(formattedDate(issue.scheduledDate))\(issue.description != nil && !issue.description!.isEmpty ? ", \(issue.description!)" : "")")
        .accessibilityHint("Double tap to view issue details")
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
    
    private func maintenanceTypeIcon(_ type: MaintenanceType) -> String {
        switch type {
        case .routine:
            return "wrench.and.screwdriver.fill"
        case .repair:
            return "hammer.fill"
        case .inspection:
            return "magnifyingglass.circle.fill"
        case .emergency:
            return "exclamationmark.triangle.fill"
        }
    }
}

#Preview {
    NavigationStack {
        DriverReportedIssuesView()
    }
}
