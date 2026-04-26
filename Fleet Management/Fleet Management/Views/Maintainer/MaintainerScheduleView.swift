//
//  MaintainerScheduleView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI
import Supabase

struct MaintainerScheduleView: View {
    @StateObject private var viewModel = MaintenanceViewModel.shared
    @State private var searchText = ""
    @State private var showScheduleSheet = false
    @State private var selectedFilter: MaintenanceStatusFilter = .all
    
    enum MaintenanceStatusFilter: String, CaseIterable {
        case all = "All"
        case scheduled = "Scheduled"
        case inProgress = "In Progress"
        case completed = "Completed"
        case overdue = "Overdue"
        case deferred = "Deferred"
        
        var status: MaintenanceStatus? {
            switch self {
            case .all: return nil
            case .scheduled: return .scheduled
            case .inProgress: return .inProgress
            case .completed: return .completed
            case .overdue: return .overdue
            case .deferred: return .deferred
            }
        }
        
        var icon: String {
            switch self {
            case .all: return "tray.full"
            case .scheduled: return "calendar"
            case .inProgress: return "hammer"
            case .completed: return "checkmark.seal"
            case .overdue: return "exclamationmark.triangle"
            case .deferred: return "clock.arrow.circlepath"
            }
        }
    }
    
    var filteredRecords: [MaintenanceRecord] {
        var records = viewModel.maintenanceRecords
        
        // Filter by status
        if let status = selectedFilter.status {
            records = records.filter { $0.status == status }
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            records = records.filter { record in
                record.title.localizedCaseInsensitiveContains(searchText) ||
                (record.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        
        return records
    }
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView("Loading schedule...")
            } else if filteredRecords.isEmpty {
                ContentUnavailableView(
                    searchText.isEmpty ? "No Maintenance" : "No Matching Records",
                    systemImage: "calendar.badge.exclamationmark",
                    description: Text(searchText.isEmpty ? "No maintenance tasks assigned." : "Try adjusting your search or filters.")
                )
            } else {
                List {
                    ForEach(filteredRecords) { record in
                        NavigationLink(destination: MaintenanceDetailView(record: record, viewModel: viewModel)) {
                            NativeMaintenanceRow(record: record)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(currentTitle)
        .searchable(text: $searchText, prompt: "Search tasks")
        .accessibilityLabel("Search tasks")
        .accessibilityHint("Enter text to search for maintenance tasks")
        .toolbar {
            // Unifed Filter Menu
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    ForEach(MaintenanceStatusFilter.allCases, id: \.self) { filter in
                        Button {
                            selectedFilter = filter
                        } label: {
                            HStack {
                                Label(filter.rawValue, systemImage: filter.icon)
                                if selectedFilter == filter {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                        Text(selectedFilter.rawValue)
                            .font(.caption)
                    }
                }
                .accessibilityLabel("Filter maintenance tasks")
                .accessibilityHint("Double tap to filter tasks by status. Currently showing \(selectedFilter.rawValue)")
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showScheduleSheet = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(.purple)
                }
                .accessibilityLabel("Schedule Maintenance")
                .accessibilityHint("Double tap to schedule new maintenance")
            }
        }
        .refreshable {
            await viewModel.fetchMaintenanceRecords()
        }
        .task {
            await viewModel.fetchMaintenanceRecords()
        }
        .sheet(isPresented: $showScheduleSheet) {
            NavigationStack {
                ScheduleMaintenanceView()
            }
        }
    }
    
    private var currentTitle: String {
        selectedFilter == .all ? "Schedule" : selectedFilter.rawValue
    }
}

// MARK: - Native Maintenance Row

struct NativeMaintenanceRow: View {
    let record: MaintenanceRecord
    @State private var vehicleNumber: String = ""
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon Container
            ZStack {
                Circle()
                    .fill(record.maintenanceType.color.opacity(0.1))
                Image(systemName: record.maintenanceType.icon)
                    .foregroundStyle(record.maintenanceType.color)
                    .font(.headline)
            }
            .frame(width: 44, height: 44)
            .accessibilityHidden(true)
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(record.title)
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                
                HStack(spacing: 6) {
                    if !vehicleNumber.isEmpty {
                        Text(vehicleNumber)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(UIColor.secondarySystemFill))
                            .cornerRadius(4)
                            .lineLimit(1)
                    }
                    
                    Text("•")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    
                    Text(record.scheduledDate.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            // Status/Trailing Info
            VStack(alignment: .trailing, spacing: 4) {
                StatusCapsule(status: record.status)
                
                if let cost = record.cost {
                    Text("₹\(cost.formatted())")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Maintenance: \(record.title)\(!vehicleNumber.isEmpty ? ", vehicle \(vehicleNumber)" : ""), scheduled \(record.scheduledDate.formatted(date: .abbreviated, time: .omitted)), status \(record.status.displayName)\(record.cost != nil ? ", cost ₹\(record.cost!.formatted())" : "")")
        .accessibilityHint("Double tap to view maintenance details")
        .task {
            await fetchVehicleNumber()
        }
    }
    
    func fetchVehicleNumber() async {
        guard vehicleNumber.isEmpty else { return }
        do {
            let supabase = AuthViewModel.shared.supabase
            struct VehicleNr: Decodable { 
                let vehicleNumber: String 
                
                enum CodingKeys: String, CodingKey {
                    case vehicleNumber = "vehicle_number"
                }
            }
            
            let vehicle: VehicleNr = try await supabase
                .from("vehicles")
                .select("vehicle_number")
                .eq("id", value: record.vehicleId.uuidString)
                .single()
                .execute()
                .value
            vehicleNumber = vehicle.vehicleNumber
        } catch {
            print("Error fetching vehicle number: \(error)")
        }
    }
}

private struct StatusCapsule: View {
    let status: MaintenanceStatus
    
    var color: Color {
        switch status {
        case .scheduled: return .blue
        case .inProgress: return .orange
        case .completed: return .green
        case .overdue: return .red
        case .deferred: return .gray
        }
    }
    
    var body: some View {
        Text(status.displayName)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.1))
            .cornerRadius(8)
    }
}

#Preview {
    NavigationStack {
        MaintainerScheduleView()
    }
}
