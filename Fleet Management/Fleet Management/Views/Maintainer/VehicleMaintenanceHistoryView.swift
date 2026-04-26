//
//  VehicleMaintenanceHistoryView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import SwiftUI

struct VehicleMaintenanceHistoryView: View {
    let vehicle: Vehicle
    @StateObject private var viewModel = MaintenanceViewModel.shared
    @State private var selectedTab: HistoryTab = .upcoming
    @State private var searchText = ""
    
    enum HistoryTab: String, CaseIterable {
        case upcoming = "Upcoming"
        case history = "History"
        case all = "All"
    }
    
    var filteredRecords: [MaintenanceRecord] {
        var records = viewModel.maintenanceRecords.filter { $0.vehicleId == vehicle.id }
        
        // Filter by tab
        switch selectedTab {
        case .upcoming:
            records = records.filter { $0.status == .scheduled || $0.status == .inProgress || $0.status == .deferred }
        case .history:
            records = records.filter { $0.status == .completed }
        case .all:
            break
        }
        
        // Filter by search
        if !searchText.isEmpty {
            records = records.filter { record in
                record.title.localizedCaseInsensitiveContains(searchText) ||
                (record.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        
        return records.sorted { $0.scheduledDate > $1.scheduledDate }
    }
    
    var overdueCount: Int {
        viewModel.maintenanceRecords.filter {
            $0.vehicleId == vehicle.id && $0.status == .overdue
        }.count
    }
    
    var totalMaintenanceCost: Decimal {
        viewModel.getTotalCostForVehicle(vehicle.id)
    }
    
    var completedMaintenanceCount: Int {
        viewModel.maintenanceRecords.filter {
            $0.vehicleId == vehicle.id && $0.status == .completed
        }.count
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // MARK: - Vehicle Header
                HStack(alignment: .top, spacing: 16) {
                    Image(systemName: "car.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .background(Color.purple)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .purple.opacity(0.3), radius: 8, x: 0, y: 4)
                        .accessibilityHidden(true)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(vehicle.vehicleNumber)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundStyle(.primary)
                        
                        Text("\(vehicle.make) \(vehicle.model) (\(vehicle.year))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        
                        if overdueCount > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .accessibilityHidden(true)
                                Text("\(overdueCount) Overdue")
                            }
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.red)
                            .padding(.top, 2)
                            .accessibilityLabel("\(overdueCount) overdue maintenance tasks")
                        }
                    }
                    Spacer()
                }
                .padding()
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(16)
                
                // MARK: - Quick Stats Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    NativeStatTile(
                        title: "Total Service",
                        value: "\(completedMaintenanceCount)",
                        icon: "wrench.and.screwdriver.fill",
                        color: .blue
                    )
                    
                    NativeStatTile(
                        title: "Total Cost",
                        value: "₹\(totalMaintenanceCost.formatted(.number.precision(.fractionLength(0))))",
                        icon: "indianrupeesign.circle.fill",
                        color: .green
                    )
                }
                
                // MARK: - Records List
                if viewModel.isLoading {
                    ProgressView("Loading history...")
                        .padding(40)
                        .frame(maxWidth: .infinity)
                } else if filteredRecords.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: selectedTab == .history ? "clock.arrow.circlepath" : "calendar.badge.exclamationmark")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary.opacity(0.5))
                        Text(selectedTab == .history ? "No completed maintenance" : "No upcoming maintenance")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 40)
                    .frame(maxWidth: .infinity)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredRecords) { record in
                            NavigationLink(destination: MaintenanceDetailView(record: record, viewModel: viewModel)) {
                                NativeHistoryRow(record: record)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
        .fontDesign(.rounded)
        .searchable(text: $searchText, prompt: "Search history...")
        .accessibilityLabel("Search history")
        .accessibilityHint("Enter text to search maintenance history")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Filter", selection: $selectedTab) {
                        ForEach(HistoryTab.allCases, id: \.self) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(selectedTab.rawValue)
                            .font(.caption)
                            .fontWeight(.medium)
                        Image(systemName: "line.3.horizontal.decrease.circle.fill")
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(.purple)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.purple.opacity(0.1))
                    .clipShape(Capsule())
                }
                .accessibilityLabel("Filter history")
                .accessibilityHint("Double tap to filter maintenance history. Currently showing \(selectedTab.rawValue)")
            }
        }
        .refreshable {
            await viewModel.fetchMaintenanceRecords()
        }
        .task {
            await viewModel.fetchMaintenanceRecords()
        }
    }
}

// MARK: - Components

private struct NativeStatTile: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            
            Spacer()
            
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.1))
                .clipShape(Circle())
                .accessibilityHidden(true)
        }
        .padding()
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.03), radius: 5, x: 0, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

private struct NativeHistoryRow: View {
    let record: MaintenanceRecord
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon Container
            Image(systemName: record.maintenanceType.icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(record.maintenanceType.color)
                .clipShape(Circle())
                .accessibilityHidden(true)
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(record.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                HStack(spacing: 6) {
                    Text(record.maintenanceType.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Text("•")
                        .foregroundStyle(.tertiary)
                    
                    Text(record.scheduledDate.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            // Trailing Info
            VStack(alignment: .trailing, spacing: 4) {
                DetailStatusBadge(status: record.status)
                
                if let cost = record.cost {
                    Text("₹\(cost.formatted())")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.02), radius: 2, x: 0, y: 1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Maintenance: \(record.title), type \(record.maintenanceType.displayName), status \(record.status.displayName), scheduled \(record.scheduledDate.formatted(date: .abbreviated, time: .omitted))\(record.cost != nil ? ", cost ₹\(record.cost!.formatted())" : "")")
        .accessibilityHint("Double tap to view maintenance details")
    }
}
 
#Preview {
    NavigationStack {
        VehicleMaintenanceHistoryView(
            vehicle: Vehicle(
                id: UUID(),
                vehicleNumber: "DL01AB1234",
                make: "Toyota",
                model: "Fortuner",
                year: 2023,
                color: "White",
                vin: "1234567890",
                licensePlate: "DL01AB1234",
                status: .available,
                mileage: 15000, 
                fuelType: "Diesel",
                capacity: 7,
                notes: nil,
                createdAt: Date(),
                updatedAt: Date()
            )
        )
    }
}

#Preview {
    NavigationStack {
        VehicleMaintenanceHistoryView(
            vehicle: Vehicle(
                id: UUID(),
                vehicleNumber: "DL01AB1234",
                make: "Toyota",
                model: "Fortuner",
                year: 2023,
                color: "White",
                vin: "1234567890",
                licensePlate: "DL01AB1234",
                status: .available,
                mileage: 15000,
                fuelType: "Diesel",
                capacity: 7,
                notes: nil,
                createdAt: Date(),
                updatedAt: Date()
            )
        )
    }
}
