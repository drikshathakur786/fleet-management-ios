//
//  AdminTrackingView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 08/01/26.
//

import SwiftUI
import Supabase

struct AdminTrackingView: View {
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var maintenanceViewModel = MaintenanceViewModel.shared
    @StateObject private var tripViewModel = TripViewModel.shared
    @StateObject private var userViewModel = AdminViewModel.shared
    
    @State private var selectedSegment = 0
    @State private var showingAddVehicle = false
    @State private var showingScheduleMaintenance = false
    @State private var showingCreateTrip = false
    @State private var vehicleFilter = 0
    @State private var tripFilter = 0
    @State private var maintenanceFilter = 0
    
    private var currentFilterName: String {
        switch selectedSegment {
        case 0:
            switch vehicleFilter {
            case 1: return "Available"
            case 2: return "Unavailable"
            default: return "All"
            }
        case 1:
            switch tripFilter {
            case 1: return "Active"
            case 2: return "Completed"
            case 3: return "Cancelled"
            default: return "All"
            }
        case 2:
            switch maintenanceFilter {
            case 1: return "Pending"
            case 2: return "In Progress"
            case 3: return "Completed"
            default: return "All"
            }
        default:
            return "All"
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Segmented Control
            Picker("Tracking Type", selection: $selectedSegment) {
                Text("Vehicles")
                    .tag(0)
                Text("Trips")
                    .tag(1)
                Text("Maintenance")
                    .tag(2)
            }
            .pickerStyle(.segmented)
            .padding()
            .accessibilityLabel("Tracking Type")
            .accessibilityHint("Select between Vehicles, Trips, or Maintenance tracking")
            
            // Content based on selection
            ScrollView {
                VStack(spacing: 16) {
                    switch selectedSegment {
                    case 0:
                        VehicleTrackingView(
                            viewModel: vehicleViewModel,
                            showingAddVehicle: $showingAddVehicle,
                            vehicleFilter: vehicleFilter
                        )
                        .task {
                            await userViewModel.fetchUsers()
                        }
                    case 1:
                        TripsTrackingView(
                            viewModel: tripViewModel,
                            showingCreateTrip: $showingCreateTrip,
                            tripFilter: tripFilter
                        )
                        .task {
                            if userViewModel.users.isEmpty {
                                await userViewModel.fetchUsers()
                            }
                        }
                    case 2:
                        MaintenanceTrackingView(
                            viewModel: maintenanceViewModel,
                            showingScheduleMaintenance: $showingScheduleMaintenance,
                            maintenanceFilter: maintenanceFilter
                        )
                        .task {
                            if userViewModel.users.isEmpty {
                                await userViewModel.fetchUsers()
                            }
                        }
                    default:
                        EmptyView()
                    }
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
        }
        .navigationTitle("Tracking")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                        if selectedSegment == 0 {
                            Button { vehicleFilter = 0 } label: { Label("All", systemImage: "car.fill") }
                            Button { vehicleFilter = 1 } label: { Label("Available", systemImage: "checkmark.circle.fill") }
                            Button { vehicleFilter = 2 } label: { Label("Unavailable", systemImage: "xmark.circle.fill") }
                        } else if selectedSegment == 1 {
                            Button { tripFilter = 0 } label: { Label("All", systemImage: "map.fill") }
                            Button { tripFilter = 1 } label: { Label("Active", systemImage: "play.fill") }
                            Button { tripFilter = 2 } label: { Label("Completed", systemImage: "checkmark.circle.fill") }
                            Button { tripFilter = 3 } label: { Label("Cancelled", systemImage: "xmark.circle.fill") }
                        } else if selectedSegment == 2 {
                            Button { maintenanceFilter = 0 } label: { Label("All", systemImage: "wrench.fill") }
                            Button { maintenanceFilter = 1 } label: { Label("Pending", systemImage: "clock.fill") }
                            Button { maintenanceFilter = 2 } label: { Label("In Progress", systemImage: "hammer.fill") }
                            Button { maintenanceFilter = 3 } label: { Label("Completed", systemImage: "checkmark.seal.fill") }
                        }
                    } label: {
                        let isActive = (selectedSegment == 0 && vehicleFilter != 0) ||
                                     (selectedSegment == 1 && tripFilter != 0) ||
                                     (selectedSegment == 2 && maintenanceFilter != 0)
                        
                        HStack(spacing: 6) {
                            Image(systemName: "line.3.horizontal.decrease")
                                .font(.system(size: 14, weight: .semibold))
                            Text(currentFilterName)
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundStyle(isActive ? .white : .purple)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(isActive ? Color.purple : Color.purple.opacity(0.1))
                        .clipShape(Capsule())
                    }
                    .tint(.purple)
                    .accessibilityLabel("Filter \(selectedSegment == 0 ? "vehicles" : selectedSegment == 1 ? "trips" : "maintenance")")
                    .accessibilityHint("Double tap to filter \(selectedSegment == 0 ? "vehicles" : selectedSegment == 1 ? "trips" : "maintenance records"). Currently showing \(currentFilterName)")
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                if selectedSegment == 0 {
                    Button(action: {
                        showingAddVehicle = true
                    }) {
                        Image(systemName: "plus")
                            .foregroundStyle(.purple)
                    }
                    .accessibilityLabel("Add Vehicle")
                    .accessibilityHint("Double tap to add a new vehicle")
                } else if selectedSegment == 1 {
                    Button(action: {
                        showingCreateTrip = true
                    }) {
                        Image(systemName: "plus")
                            .foregroundStyle(.purple)
                    }
                    .accessibilityLabel("Create Trip")
                    .accessibilityHint("Double tap to create a new trip")
                } else if selectedSegment == 2 {
                    Button(action: {
                        showingScheduleMaintenance = true
                    }) {
                        Image(systemName: "plus")
                            .foregroundStyle(.purple)
                    }
                    .accessibilityLabel("Schedule Maintenance")
                    .accessibilityHint("Double tap to schedule maintenance")
                }
            }
        }
        .task {
            await vehicleViewModel.fetchVehicles()
            await maintenanceViewModel.fetchMaintenanceRecords()
            await tripViewModel.fetchAllTrips()
            await userViewModel.fetchUsers()
        }
        .sheet(isPresented: $showingAddVehicle, onDismiss: {
            Task {
                await vehicleViewModel.fetchVehicles()
            }
        }) {
            AddVehicleView()
        }
        .sheet(isPresented: $showingScheduleMaintenance, onDismiss: {
            Task {
                await maintenanceViewModel.fetchMaintenanceRecords()
            }
        }) {
            ScheduleMaintenanceView()
        }
        .sheet(isPresented: $showingCreateTrip, onDismiss: {
            Task {
                await tripViewModel.fetchAllTrips()
            }
        }) {
            CreateTripView()
        }
    }
}

// MARK: - Vehicle Tracking
struct VehicleTrackingView: View {
    @ObservedObject var viewModel: VehicleViewModel
    @ObservedObject var userViewModel = AdminViewModel.shared
    @Binding var showingAddVehicle: Bool
    let vehicleFilter: Int
    
    @State private var vehicleToShowDetail: Vehicle?
    @State private var vehicleToDelete: Vehicle?
    @State private var showingDeleteAlert = false
    @State private var driverNames: [UUID: String] = [:]
    
    var filteredVehicles: [Vehicle] {
        switch vehicleFilter {
        case 1: // Available cars
            return viewModel.vehicles.filter { $0.status == .available }
        case 2: // Unavailable cars
            return viewModel.vehicles.filter { $0.status != .available }
        default: // All cars
            return viewModel.vehicles
        }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Content
            if viewModel.isLoading {
                LoadingStateView(message: "Loading vehicles...")
            } else if filteredVehicles.isEmpty {
                EmptyStateView(
                    icon: "car.fill",
                    title: "No vehicles found",
                    message: "Add vehicles to start tracking",
                    actionTitle: "Add Vehicle",
                    action: {
                        showingAddVehicle = true
                    }
                )
            } else {
                // Vehicle List
                LazyVStack(spacing: 12) {
                    ForEach(filteredVehicles) { vehicle in
                        Button {
                            vehicleToShowDetail = vehicle
                        } label: {
                            VehicleListItemCard(vehicle: vehicle, driverName: vehicle.assignedDriverId != nil ? driverNames[vehicle.assignedDriverId!] : nil)
                        }
                        .accessibilityHint("Double tap to view vehicle details")
                    }
                }
            }
        }
        .refreshable {
            await viewModel.fetchVehicles()
            await userViewModel.fetchUsers()
            await fetchDriverNames()
        }
        .sheet(item: $vehicleToShowDetail) { vehicle in
            VehicleDetailView(vehicle: vehicle)
        }
        .task {
            if userViewModel.users.isEmpty {
                await userViewModel.fetchUsers()
            }
            await fetchDriverNames()
        }
    }
    
    private func fetchDriverNames() async {
        var newDriverNames: [UUID: String] = [:]
        
        // Use AdminViewModel.shared.users which contains email and full_name
        for vehicle in viewModel.vehicles {
            if let driverId = vehicle.assignedDriverId {
                // Find the user in AdminViewModel's users array
                if let user = userViewModel.users.first(where: { $0.id == driverId }) {
                    // Prefer full_name, fallback to email, then "No Email"
                    if let fullName = user.full_name, !fullName.isEmpty {
                        newDriverNames[driverId] = fullName
                    } else if let email = user.email, !email.isEmpty {
                        newDriverNames[driverId] = email
                    } else {
                        newDriverNames[driverId] = "No Email"
                    }
                } else {
                    // User not found in the list, might need to fetch users first
                    newDriverNames[driverId] = "Unknown"
                }
            }
        }
        
        await MainActor.run {
            self.driverNames = newDriverNames
        }
    }
}

// MARK: - Trips Tracking
struct TripsTrackingView: View {
    @ObservedObject var viewModel: TripViewModel
    @ObservedObject var userViewModel = AdminViewModel.shared
    @Binding var showingCreateTrip: Bool
    let tripFilter: Int
    
    @State private var tripToShowDetail: Trip?
    @State private var tripToDelete: Trip?
    @State private var showingDeleteAlert = false
    
    var filteredTrips: [Trip] {
        switch tripFilter {
        case 1: // Active
            return viewModel.trips.filter { $0.status == .inProgress }
        case 2: // Completed
            return viewModel.trips.filter { $0.status == .completed }
        case 3: // Cancelled
            return viewModel.trips.filter { $0.status == .cancelled }
        default: // All
            return viewModel.trips
        }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Content
            if viewModel.isLoading {
                LoadingStateView(message: "Loading trips...")
            } else if filteredTrips.isEmpty {
                EmptyStateView(
                    icon: "map.fill",
                    title: "No trips found",
                    message: "Create trips to start tracking",
                    actionTitle: "Create Trip",
                    action: {
                        showingCreateTrip = true
                    }
                )
            } else {
                // Trip List
                LazyVStack(spacing: 12) {
                    ForEach(filteredTrips) { trip in
                        Button {
                            tripToShowDetail = trip
                        } label: {
                            TripListItemCard(trip: trip)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Double tap to view trip details")
                    }
                }
            }
        }
        .refreshable {
            await viewModel.fetchAllTrips()
            await userViewModel.fetchUsers()
        }
        .sheet(item: $tripToShowDetail) { trip in
            AdminTripDetailView(trip: trip)
        }
    }
}

// MARK: - Maintenance Tracking
struct MaintenanceTrackingView: View {
    @ObservedObject var viewModel: MaintenanceViewModel
    @ObservedObject var userViewModel = AdminViewModel.shared
    @Binding var showingScheduleMaintenance: Bool
    let maintenanceFilter: Int
    
    @State private var recordToShowDetail: MaintenanceRecord?
    @State private var recordToDelete: MaintenanceRecord?
    @State private var showingDeleteAlert = false
    @State private var vehicleNumbers: [UUID: String] = [:]
    @State private var maintainerNames: [UUID: String] = [:]
    
    var filteredRecords: [MaintenanceRecord] {
        switch maintenanceFilter {
        case 1: // Pending
            return viewModel.maintenanceRecords.filter { $0.status == .scheduled }
        case 2: // In Progress
            return viewModel.maintenanceRecords.filter { $0.status == .inProgress }
        case 3: // Completed
            return viewModel.maintenanceRecords.filter { $0.status == .completed }
        default: // All
            return viewModel.maintenanceRecords
        }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Content
            if viewModel.isLoading {
                LoadingStateView(message: "Loading maintenance records...")
            } else if filteredRecords.isEmpty {
                EmptyStateView(
                    icon: "wrench.fill",
                    title: "No maintenance records found",
                    message: "Schedule maintenance to start tracking",
                    actionTitle: "Schedule Maintenance",
                    action: {
                        showingScheduleMaintenance = true
                    }
                )
            } else {
                // Maintenance List
                LazyVStack(spacing: 12) {
                    ForEach(filteredRecords) { record in
                        Button {
                            recordToShowDetail = record
                        } label: {
                            MaintenanceListItemCard(
                                record: record,
                                vehicleNumber: vehicleNumbers[record.vehicleId],
                                maintainerName: record.maintainerId != nil ? maintainerNames[record.maintainerId!] : nil
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Double tap to view maintenance details")
                    }
                }
            }
        }
        .refreshable {
            await viewModel.fetchMaintenanceRecords()
            await userViewModel.fetchUsers()
            await fetchVehicleAndMaintainerInfo()
        }
        .sheet(item: $recordToShowDetail) { record in
            AdminMaintenanceDetailView(record: record)
        }
        .task {
            // Ensure users are fetched before getting maintainer names
            if userViewModel.users.isEmpty {
                await userViewModel.fetchUsers()
            }
            await fetchVehicleAndMaintainerInfo()
        }
    }
    
    private func fetchVehicleAndMaintainerInfo() async {
        let supabase = AuthViewModel.shared.supabase
        var newVehicleNumbers: [UUID: String] = [:]
        var newMaintainerNames: [UUID: String] = [:]
        
        // Fetch vehicle numbers
        for record in viewModel.maintenanceRecords {
            do {
                struct VehicleInfo: Decodable {
                    let vehicleNumber: String
                    
                    enum CodingKeys: String, CodingKey {
                        case vehicleNumber = "vehicle_number"
                    }
                }
                
                let vehicle: VehicleInfo = try await supabase
                    .from("vehicles")
                    .select("vehicle_number")
                    .eq("id", value: record.vehicleId.uuidString)
                    .single()
                    .execute()
                    .value
                
                newVehicleNumbers[record.vehicleId] = vehicle.vehicleNumber
            } catch {
                newVehicleNumbers[record.vehicleId] = "Unknown"
            }
            
            // Fetch maintainer names using AdminViewModel.shared.users
            if let maintainerId = record.maintainerId {
                // Find the user in AdminViewModel's users array
                if let user = userViewModel.users.first(where: { $0.id == maintainerId }) {
                    // Prefer full_name, fallback to email, then "No Email"
                    if let fullName = user.full_name, !fullName.isEmpty {
                        newMaintainerNames[maintainerId] = fullName
                    } else if let email = user.email, !email.isEmpty {
                        newMaintainerNames[maintainerId] = email
                    } else {
                        newMaintainerNames[maintainerId] = "No Email"
                    }
                } else {
                    // User not found in the list
                    newMaintainerNames[maintainerId] = "Unknown"
                }
            }
        }
        
        await MainActor.run {
            self.vehicleNumbers = newVehicleNumbers
            self.maintainerNames = newMaintainerNames
        }
    }
}

// MARK: - Quick Stat Card Component
struct QuickStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                .foregroundStyle(color)
                    .font(.caption)
                Spacer()
            }
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(color)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
}

// MARK: - Filter Button Component (Removed, no longer used)
// We are using Menu now

#Preview {
    NavigationView {
        AdminTrackingView()
    }
}
