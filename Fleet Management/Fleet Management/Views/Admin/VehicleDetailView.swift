//
//  VehicleDetailView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 16/01/26.
//

import SwiftUI
import Supabase

struct VehicleDetailView: View {
    let vehicle: Vehicle
    
    @StateObject private var tripViewModel = TripViewModel.shared
    @StateObject private var maintenanceViewModel = MaintenanceViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var userViewModel = AdminViewModel.shared
    @State private var selectedSegment = 0 // 0: Details, 1: Trips, 2: Maintenance
    @State private var showingEditView = false
    @State private var driverName: String?
    @State private var vehicleTrips: [Trip] = []
    @State private var vehicleMaintenance: [MaintenanceRecord] = []
    @State private var showingStatusPicker = false
    @State private var selectedStatus: VehicleStatus
    @Environment(\.dismiss) private var dismiss
    
    init(vehicle: Vehicle) {
        self.vehicle = vehicle
        _selectedStatus = State(initialValue: vehicle.status)
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Vehicle Header
                HStack(alignment: .top, spacing: 16) {
                    // Car Icon on Left
                    Image(systemName: "car.fill")
                        .font(.system(size: 50))
                        .foregroundColor(statusColor(for: selectedStatus))
                        .frame(width: 90, height: 90)
                        .background(statusColor(for: selectedStatus).opacity(0.1))
                        .clipShape(Circle())
                        .accessibilityHidden(true)
                    
                    // Details on Right
                    VStack(alignment: .leading, spacing: 8) {
                        Text(vehicle.vehicleNumber)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        Text("\(vehicle.make) \(vehicle.model)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        // Status Picker
                        Button {
                            showingStatusPicker = true
                        } label: {
                            VehicleStatusBadge(status: selectedStatus)
                        }
                        .accessibilityLabel("Vehicle Status: \(selectedStatus.displayName)")
                        .accessibilityHint("Double tap to change vehicle status")
                    }
                    
                    Spacer()
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                
                // Segmented Control
                Picker("View", selection: $selectedSegment) {
                    Text("Details")
                        .tag(0)
                    Text("Trips")
                        .tag(1)
                    Text("Maintenance")
                        .tag(2)
                }
                .pickerStyle(.segmented)
                .padding()
                .accessibilityLabel("View")
                .accessibilityHint("Select between Details, Trips, or Maintenance view")
                
                // Content
                ScrollView {
                    VStack(spacing: 16) {
                        switch selectedSegment {
                        case 0:
                            VehicleDetailsSection(vehicle: vehicle, driverName: driverName)
                        case 1:
                            VehicleTripsSection(trips: vehicleTrips)
                        case 2:
                            VehicleMaintenanceSection(maintenanceRecords: vehicleMaintenance)
                        default:
                            EmptyView()
                        }
                    }
                    .padding()
                }
                .background(Color(UIColor.systemGroupedBackground))
            }
            .navigationTitle("Vehicle Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(.purple)
                    .accessibilityLabel("Close")
                    .accessibilityHint("Double tap to close vehicle details")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingEditView = true
                    } label: {
                        Image(systemName: "pencil")
                            .foregroundColor(.purple)
                    }
                    .accessibilityLabel("Edit Vehicle")
                    .accessibilityHint("Double tap to edit vehicle information")
                }
            }
            .sheet(isPresented: $showingEditView) {
                EditVehicleView(vehicle: vehicle)
                    .onDisappear {
                        Task {
                            await vehicleViewModel.fetchVehicles()
                        }
                    }
            }
            .confirmationDialog("Change Vehicle Status", isPresented: $showingStatusPicker, titleVisibility: .visible) {
                ForEach(VehicleStatus.allCases, id: \.self) { status in
                    Button(status.displayName) {
                        selectedStatus = status
                        Task {
                            await updateVehicleStatus(status)
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .task {
                await fetchData()
            }
        }
    }
    
    private func fetchData() async {
        await fetchDriverName()
        await fetchVehicleTrips()
        await fetchVehicleMaintenance()
    }
    
    private func fetchDriverName() async {
        guard let driverId = vehicle.assignedDriverId else {
            driverName = nil
            return
        }
        
        // Ensure users are fetched
        if userViewModel.users.isEmpty {
            await userViewModel.fetchUsers()
        }
        
        // Find the user in AdminViewModel's users array
        if let user = userViewModel.users.first(where: { $0.id == driverId }) {
            // Prefer full_name, fallback to email, then "No Email"
            if let fullName = user.full_name, !fullName.isEmpty {
                driverName = fullName
            } else if let email = user.email, !email.isEmpty {
                driverName = email
            } else {
                driverName = "No Email"
            }
        } else {
            driverName = "Unknown"
        }
    }
    
    private func fetchVehicleTrips() async {
        let supabase = AuthViewModel.shared.supabase
        do {
            let trips: [Trip] = try await supabase
                .from("trips")
                .select()
                .eq("vehicle_id", value: vehicle.id.uuidString)
                .order("scheduled_start", ascending: false)
                .limit(10)
                .execute()
                .value
            
            vehicleTrips = trips
        } catch {
            print("Error fetching vehicle trips: \(error)")
            vehicleTrips = []
        }
    }
    
    private func fetchVehicleMaintenance() async {
        let supabase = AuthViewModel.shared.supabase
        do {
            let records: [MaintenanceRecord] = try await supabase
                .from("maintenance_records")
                .select()
                .eq("vehicle_id", value: vehicle.id.uuidString)
                .order("scheduled_date", ascending: false)
                .limit(10)
                .execute()
                .value
            
            vehicleMaintenance = records
        } catch {
            print("Error fetching vehicle maintenance: \(error)")
            vehicleMaintenance = []
        }
    }
    
    private func updateVehicleStatus(_ newStatus: VehicleStatus) async {
        let supabase = AuthViewModel.shared.supabase
        do {
            struct StatusUpdate: Encodable {
                let status: String
            }
            
            try await supabase
                .from("vehicles")
                .update(StatusUpdate(status: newStatus.rawValue))
                .eq("id", value: vehicle.id.uuidString)
                .execute()
            
            await vehicleViewModel.fetchVehicles()
        } catch {
            print("Error updating vehicle status: \(error)")
        }
    }
    
    private func statusColor(for status: VehicleStatus) -> Color {
        switch status {
        case .available: return .green
        case .inUse: return .blue
        case .maintenance: return .orange
        case .outOfService: return .red
        }
    }
}

// MARK: - Vehicle Details Section
struct VehicleDetailsSection: View {
    let vehicle: Vehicle
    let driverName: String?
    
    var body: some View {
        VStack(spacing: 16) {
            DetailRow(label: "License Plate", value: vehicle.licensePlate, icon: "number")
            DetailRow(label: "VIN", value: vehicle.vin ?? "N/A", icon: "barcode")
            DetailRow(label: "Color", value: vehicle.color ?? "N/A", icon: "paintpalette.fill")
            DetailRow(label: "Mileage", value: "\(vehicle.mileage) km", icon: "gauge.fill")
            DetailRow(label: "Fuel Type", value: vehicle.fuelType ?? "N/A", icon: "fuelpump.fill")
            DetailRow(label: "Capacity", value: vehicle.capacity != nil ? "\(vehicle.capacity!) seats" : "N/A", icon: "person.2.fill")
            DetailRow(label: "Assigned Driver", value: driverName ?? "No driver assigned", icon: "person.fill")
            
            if let notes = vehicle.notes, !notes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Notes", systemImage: "note.text")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(notes)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(8)
                }
            }
        }
    }
}

// MARK: - Vehicle Trips Section
struct VehicleTripsSection: View {
    let trips: [Trip]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if trips.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "map.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.gray.opacity(0.5))
                    Text("No trips found")
                        .font(.headline)
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity)
                .padding(40)
            } else {
                ForEach(trips) { trip in
                    VehicleTripCard(trip: trip)
                }
            }
        }
    }
}

// MARK: - Vehicle Maintenance Section
struct VehicleMaintenanceSection: View {
    let maintenanceRecords: [MaintenanceRecord]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if maintenanceRecords.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "wrench.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.gray.opacity(0.5))
                    Text("No maintenance records")
                        .font(.headline)
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity)
                .padding(40)
            } else {
                ForEach(maintenanceRecords) { record in
                    VehicleDetailMaintenanceCard(record: record)
                }
            }
        }
    }
}

// MARK: - Helper Components
private struct DetailRow: View {
    let label: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack {
            Label(label, systemImage: icon)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 150, alignment: .leading)
            
            Spacer()
            
            if value == "N/A" || value == "No driver assigned" {
                HStack(spacing: 4) {
                    Image(systemName: "minus.circle")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .accessibilityHidden(true)
                    Text(value)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                }
            } else {
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

struct VehicleTripCard: View {
    let trip: Trip
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(trip.tripNumber)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text(trip.status.displayName)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor(for: trip.status))
                    .cornerRadius(6)
            }
            
            HStack(spacing: 8) {
                Image(systemName: "location.fill")
                    .font(.caption)
                    .foregroundColor(.green)
                    .accessibilityHidden(true)
                Text(trip.startLocation)
                    .font(.caption)
                    .foregroundColor(.primary)
                    .lineLimit(1)
            }
            
            HStack(spacing: 8) {
                Image(systemName: "mappin.fill")
                    .font(.caption)
                    .foregroundColor(.red)
                    .accessibilityHidden(true)
                Text(trip.endLocation)
                    .font(.caption)
                    .foregroundColor(.primary)
                    .lineLimit(1)
            }
            
            Text(formatDate(trip.scheduledStart))
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Trip \(trip.tripNumber), status \(trip.status.displayName), from \(trip.startLocation) to \(trip.endLocation), scheduled \(formatDate(trip.scheduledStart))")
    }
    
    private func statusColor(for status: TripStatus) -> Color {
        switch status {
        case .scheduled: return .orange
        case .inProgress: return .blue
        case .completed: return .green
        case .cancelled: return .red
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct VehicleDetailMaintenanceCard: View {
    let record: MaintenanceRecord
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(record.title)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text(record.status.displayName)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor(for: record.status))
                    .cornerRadius(6)
            }
            
            Text(record.maintenanceType.displayName)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Text(formatDate(record.scheduledDate))
                .font(.caption)
                .foregroundColor(.secondary)
            
            if let cost = record.cost {
                Text("Cost: $\(cost)")
                    .font(.caption)
                    .foregroundColor(.primary)
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(8)
    }
    
    private func statusColor(for status: MaintenanceStatus) -> Color {
        switch status {
        case .scheduled: return .orange
        case .inProgress: return .blue
        case .completed: return .green
        case .overdue: return .red
        case .deferred: return .purple
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#Preview {
    VehicleDetailView(vehicle: Vehicle(
        id: UUID(),
        vehicleNumber: "FL-001",
        make: "Toyota",
        model: "Camry",
        year: 2022,
        color: "Silver",
        vin: "1HGBH41JXMN109186",
        licensePlate: "ABC-1234",
        status: .available,
        mileage: 15000,
        fuelType: "Petrol",
        capacity: 5,
        notes: "Well maintained vehicle",
        assignedDriverId: nil,
        createdAt: Date(),
        updatedAt: Date()
    ))
}
