//
//  MaintainerVehiclesView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import SwiftUI

struct MaintainerVehiclesView: View {
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var maintenanceViewModel = MaintenanceViewModel.shared
    @State private var searchText = ""
    @State private var selectedFilter: VehicleFilter = .all
    
    enum VehicleFilter: String, CaseIterable {
        case all = "All"
        case attention = "Attention Needed"
        case healthy = "Healthy"
    }
    
    var filteredVehicles: [Vehicle] {
        let baseList: [Vehicle]
        switch selectedFilter {
        case .all:
            baseList = vehicleViewModel.vehicles
        case .attention:
            baseList = vehicleViewModel.vehicles.filter { vehicle in
                let records = getMaintenanceRecords(for: vehicle)
                return records.contains { $0.status == .overdue || $0.status == .inProgress }
            }
        case .healthy:
            baseList = vehicleViewModel.vehicles.filter { vehicle in
                let records = getMaintenanceRecords(for: vehicle)
                return !records.contains { $0.status == .overdue || $0.status == .inProgress }
            }
        }
        
        guard !searchText.isEmpty else { return baseList }
        return baseList.filter { vehicle in
            vehicle.vehicleNumber.localizedCaseInsensitiveContains(searchText) ||
            vehicle.make.localizedCaseInsensitiveContains(searchText) ||
            vehicle.model.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Quick Stats
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    StatCard(
                        title: "Total Vehicles",
                        value: "\(vehicleViewModel.vehicles.count)",
                        icon: "car.fill",
                        color: .blue
                    )
                    StatCard(
                        title: "Need Attention",
                        value: "\(vehiclesNeedingAttention)",
                        icon: "exclamationmark.triangle.fill",
                        color: .red
                    )
                }
                
                // Vehicles List
                if vehicleViewModel.isLoading {
                    ProgressView("Loading vehicles...")
                        .padding(40)
                        .frame(maxWidth: .infinity)
                } else if filteredVehicles.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text(searchText.isEmpty ? "No vehicles found" : "No results for '\(searchText)'")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 40)
                    .frame(maxWidth: .infinity)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredVehicles) { vehicle in
                            NavigationLink(destination: VehicleMaintenanceHistoryView(vehicle: vehicle)) {
                                VehicleMaintenanceDetailCard(
                                    vehicle: vehicle,
                                    maintenanceRecords: getMaintenanceRecords(for: vehicle)
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle(selectedFilter == .all ? "Vehicles" : selectedFilter.rawValue)
        .fontDesign(.rounded)
        .searchable(text: $searchText, prompt: "Search vehicles...")
        .accessibilityLabel("Search vehicles")
        .accessibilityHint("Enter text to search for vehicles by number, make, or model")
        .refreshable {
            await vehicleViewModel.fetchVehicles()
            await maintenanceViewModel.fetchMaintenanceRecords()
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Picker("Filter", selection: $selectedFilter) {
                        ForEach(VehicleFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(selectedFilter != .all ? .white : .purple)
                        .background(selectedFilter != .all ? Color.purple : Color.purple.opacity(0.1))
                        .clipShape(Circle())
                }
                .accessibilityLabel("Filter vehicles")
                .accessibilityHint("Double tap to filter vehicles. Currently showing \(selectedFilter.rawValue)")
            }
        }
        .task {
            await vehicleViewModel.fetchVehicles()
            await maintenanceViewModel.fetchMaintenanceRecords()
        }
    }
    
    private func getMaintenanceRecords(for vehicle: Vehicle) -> [MaintenanceRecord] {
        maintenanceViewModel.maintenanceRecords.filter { $0.vehicleId == vehicle.id }
    }
    
    private var vehiclesNeedingAttention: Int {
        vehicleViewModel.vehicles.filter { vehicle in
            let records = getMaintenanceRecords(for: vehicle)
            return records.contains { $0.status == .overdue || $0.status == .inProgress }
        }.count
    }
}

// MARK: - StatCard
private struct StatCard: View {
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
        // Native subtle shadow for depth
        .shadow(color: Color.black.opacity(0.03), radius: 5, x: 0, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

// MARK: - Vehicle Maintenance Card
private struct VehicleMaintenanceDetailCard: View {
    let vehicle: Vehicle
    let maintenanceRecords: [MaintenanceRecord]
    
    var pendingCount: Int {
        maintenanceRecords.filter { $0.status == .scheduled || $0.status == .deferred }.count
    }
    
    var overdueCount: Int {
        maintenanceRecords.filter { $0.status == .overdue }.count
    }
    
    var inProgressCount: Int {
        maintenanceRecords.filter { $0.status == .inProgress }.count
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                // Icon
                Image(systemName: "car.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.purple)
                    .frame(width: 44, height: 44)
                    .background(Color.purple.opacity(0.1))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                
                // Title & Subtitle
                VStack(alignment: .leading, spacing: 2) {
                    Text(vehicle.vehicleNumber)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    
                    Text("\(vehicle.make) \(vehicle.model)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                // Navigation Chevron
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            
            // Counts Below (Minimal Row)
            HStack(spacing: 16) {
                if pendingCount > 0 {
                    StatusCountLabel(count: pendingCount, label: "Pending", color: .blue)
                }
                if inProgressCount > 0 {
                    StatusCountLabel(count: inProgressCount, label: "In Prog", color: .orange)
                }
                if overdueCount > 0 {
                    StatusCountLabel(count: overdueCount, label: "Overdue", color: .red)
                }
                if pendingCount == 0 && inProgressCount == 0 && overdueCount == 0 {
                    Text("No active maintenance")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Vehicle \(vehicle.vehicleNumber), \(vehicle.make) \(vehicle.model)\(pendingCount > 0 ? ", \(pendingCount) pending" : "")\(inProgressCount > 0 ? ", \(inProgressCount) in progress" : "")\(overdueCount > 0 ? ", \(overdueCount) overdue" : "")\(pendingCount == 0 && inProgressCount == 0 && overdueCount == 0 ? ", no active maintenance" : "")")
        .accessibilityHint("Double tap to view vehicle maintenance history")
    }
}

private struct StatusCountLabel: View {
    let count: Int
    let label: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Text("\(count)")
                .font(.caption) // Count
                .fontWeight(.bold)
                .foregroundStyle(color)
            
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.1))
        .clipShape(Capsule())
    }
}

#Preview {
    NavigationStack {
        MaintainerVehiclesView()
    }
}
