//
//  MaintainerDashboardView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct MaintainerDashboardView: View {
    @StateObject private var viewModel = MaintenanceViewModel.shared
    @State private var showNotifications = false
    
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12: return "Good Morning, Maintenance Personal"
        case 12..<17: return "Good Afternoon, Maintenance Personal"
        case 17..<21: return "Good Evening, Maintenance Personal"
        default: return "Good Night, Maintenance Personal"
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header Section
                    VStack(alignment: .leading, spacing: 8) {
                        Text(greeting)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(.primary)
                        Text("Ready for the work")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(greeting). Ready for the work")
                    
                    // Hero Card: Overview
                    HeroMaintenanceCard(viewModel: viewModel)
                        .padding(.horizontal)
                    
                    // Action Cards
                    VStack(spacing: 16) {
                        NativeReportedIssuesCard(viewModel: viewModel)
                        NativeAnalyticsCard()
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 40)
                }
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await viewModel.fetchMaintenanceRecords()
            }
            .refreshable {
                await viewModel.fetchMaintenanceRecords()
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "An error occurred")
            }
        }
    }
}

// MARK: - Modern Native Components

/// High-impact hero card for maintenance stats
private struct HeroMaintenanceCard: View {
    @ObservedObject var viewModel: MaintenanceViewModel
    
    var pendingCount: Int { viewModel.getPendingMaintenanceCount() }
    var inProgressCount: Int { viewModel.getInProgressMaintenanceCount() }
    var overdueCount: Int { viewModel.getOverdueMaintenanceCount() }
    var completedCount: Int { viewModel.getCompletedMaintenanceCount() }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Overview")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.9))
                    Text("Tasks for Today")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)
                }
                Spacer()
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.white.opacity(0.9))
                    .accessibilityHidden(true)
            }
            
            HStack(spacing: 0) {
                HeroStatItem(title: "Pending", value: "\(pendingCount)")
                Spacer()
                Divider().overlay(.white.opacity(0.3))
                Spacer()
                HeroStatItem(title: "In Progress", value: "\(inProgressCount)")
                Spacer()
                Divider().overlay(.white.opacity(0.3))
                Spacer()
                HeroStatItem(title: "Overdue", value: "\(overdueCount)")
            }
        }
        .padding(24)
        .background(Color.blue) // Blue theme for Maintenance Personal
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.blue.opacity(0.3), radius: 15, x: 0, y: 10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Overview: Pending \(pendingCount), In Progress \(inProgressCount), Overdue \(overdueCount)")
        .accessibilityHint("Shows maintenance task overview")
    }
}

private struct HeroStatItem: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .center, spacing: 4) {
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.white.opacity(0.8))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

/// Link to Reported Issues
private struct NativeReportedIssuesCard: View {
    @ObservedObject var viewModel: MaintenanceViewModel
    
    var driverReports: Int { viewModel.getIssuesReportedByDrivers().count }
    var maintainerReports: Int { viewModel.getIssuesReportedByMaintainers().count }
    var totalIssues: Int { driverReports + maintainerReports }
    
    var body: some View {
        NavigationLink(destination: ReportedIssuesListView()) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Reported Issues", systemImage: "exclamationmark.bubble.fill")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    
                    Text("\(driverReports) Driver • \(maintainerReports) Maintenance Personal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                HStack(spacing: 12) {
                    Text("\(totalIssues)")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(totalIssues > 0 ? .red : .green)
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle()) // Make full width tappable
        }
        .buttonStyle(.plain)
        .nativeCardStyle()
        .accessibilityLabel("Reported Issues: \(driverReports) driver reports, \(maintainerReports) maintenance personal reports, total \(totalIssues)")
        .accessibilityHint("Double tap to view reported issues")
    }
}

/// Link to Analytics
private struct NativeAnalyticsCard: View {
    var body: some View {
        NavigationLink(destination: MaintenanceCostAnalyticsView()) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Cost Analytics", systemImage: "chart.bar.xaxis")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    
                    Text("View maintenance costs and trends")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .nativeCardStyle()
        .accessibilityLabel("Cost Analytics")
        .accessibilityHint("Double tap to view maintenance costs and trends")
    }
}

// MARK: - Modifiers

private struct NativeCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
}

private extension View {
    func nativeCardStyle() -> some View {
        self.modifier(NativeCardModifier())
    }
}

#Preview {
    MaintainerDashboardView()
}
