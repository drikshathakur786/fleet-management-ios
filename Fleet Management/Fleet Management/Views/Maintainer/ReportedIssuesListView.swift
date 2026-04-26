//
//  ReportedIssuesListView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import SwiftUI

struct ReportedIssuesListView: View {
    @StateObject private var viewModel = MaintenanceViewModel.shared
    @State private var selectedFilter: IssueFilter = .all
    @State private var searchText = ""
    
    enum IssueFilter: String, CaseIterable {
        case all = "All"
        case driver = "Driver Reports"
        case maintainer = "Maintenance Personal Reports"
        case pending = "Pending"
    }
    
    var filteredIssues: [MaintenanceRecord] {
        let issues = viewModel.getReportedIssues()
        let filtered: [MaintenanceRecord]
        
        switch selectedFilter {
        case .all:
            filtered = issues
        case .driver:
            filtered = issues.filter { $0.reporterRole == "driver" }
        case .maintainer:
            filtered = issues.filter { $0.reporterRole == "maintainer" }
        case .pending:
            filtered = issues.filter { $0.status == .scheduled }
        }
        
        if searchText.isEmpty {
            return filtered
        } else {
            return filtered.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                ($0.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
    }
    
    var pendingCount: Int {
        viewModel.getReportedIssues().filter { $0.status == .scheduled }.count
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                statsSection
                issuesListSection
            }
            .padding()
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Reported Issues")
        .fontDesign(.rounded)
        .searchable(text: $searchText, prompt: "Search issues...")
        .accessibilityLabel("Search issues")
        .accessibilityHint("Enter text to search for reported issues")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                filterMenu
            }
        }
        .task {
            if viewModel.maintenanceRecords.isEmpty {
                await viewModel.fetchMaintenanceRecords()
            }
            if viewModel.vehicles.isEmpty {
                await viewModel.fetchVehicles()
            }
        }
    }
    
    private var statsSection: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            NativeStatTile(
                title: "Total Issues",
                value: "\(viewModel.getReportedIssues().count)",
                icon: "exclamationmark.triangle.fill",
                color: .orange
            )
            
            NativeStatTile(
                title: "Pending",
                value: "\(pendingCount)",
                icon: "clock.fill",
                color: .blue
            )
        }
    }
    
    private var issuesListSection: some View {
        Group {
            if filteredIssues.isEmpty {
                emptyStateView
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(filteredIssues) { issue in
                        NavigationLink(destination: MaintenanceDetailView(record: issue, viewModel: viewModel)) {
                            NativeIssueRow(
                                issue: issue,
                                vehicle: getVehicle(for: issue)
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 50))
                .foregroundStyle(.green.opacity(0.3))
            Text("No Issues Found")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text(searchText.isEmpty ? "Great job! No reported issues." : "No results for '\(searchText)'")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.top, 60)
    }
    
    private var filterMenu: some View {
        Menu {
            Picker("Filter", selection: $selectedFilter) {
                ForEach(IssueFilter.allCases, id: \.self) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(selectedFilter == .all ? Color.primary : Color.purple)
        }
        .accessibilityLabel("Filter issues")
        .accessibilityHint("Double tap to filter issues. Currently showing \(selectedFilter.rawValue)")
    }
    
    private func getVehicle(for issue: MaintenanceRecord) -> Vehicle? {
        viewModel.vehicles.first(where: { $0.id == issue.vehicleId })
    }
}

// MARK: - Native Components

private struct NativeStatTile: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
            }
            
            Spacer()
            
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.1))
                .clipShape(Circle())
                .accessibilityHidden(true)
        }
        .padding()
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.03), radius: 3, x: 0, y: 1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

private struct NativeIssueRow: View {
    let issue: MaintenanceRecord
    let vehicle: Vehicle?
    
    var statusColor: Color {
        switch issue.status {
        case .overdue: return .red
        case .scheduled: return .blue
        case .inProgress: return .orange
        case .completed: return .green
        case .deferred: return .gray
        }
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Icon
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 18))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(statusColor)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 6) {
                // Header (Title + Date)
                HStack(alignment: .top) {
                    Text(issue.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    
                    Spacer()
                    
                    Text(issue.createdAt.formatted(date: .numeric, time: .omitted))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                // Vehicle Info
                if let vehicle = vehicle {
                    HStack(spacing: 4) {
                        Image(systemName: "car.fill")
                            .font(.caption2)
                        Text("\(vehicle.vehicleNumber) • \(vehicle.make)")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }
                
                // Footer (Reporter + Status)
                HStack {
                    Label(issue.reporterRole?.capitalized ?? "Unknown", systemImage: "person.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    Text(issue.status.displayName)
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundStyle(statusColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(statusColor.opacity(0.1))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.02), radius: 2, x: 0, y: 1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Issue: \(issue.title), reported by \(issue.reporterRole?.capitalized ?? "Unknown"), status \(issue.status.displayName)\(vehicle != nil ? ", vehicle \(vehicle!.vehicleNumber) \(vehicle!.make)" : ""), date \(issue.createdAt.formatted(date: .numeric, time: .omitted))")
        .accessibilityHint("Double tap to view issue details")
    }
}

#Preview {
    NavigationStack {
        ReportedIssuesListView()
    }
}
