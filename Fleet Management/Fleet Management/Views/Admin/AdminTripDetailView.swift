//
//  AdminTripDetailView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 16/01/26.
//

import SwiftUI
import MapKit
import Supabase

struct AdminTripDetailView: View {
    let trip: Trip
    
    @StateObject private var tripViewModel = TripViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var userViewModel = AdminViewModel.shared
    @State private var showingEditView = false
    @State private var vehicleInfo: Vehicle?
    @State private var driverName: String?
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Trip Header
                    VStack(spacing: 12) {
                        Image(systemName: "map.fill")
                            .font(.system(size: 50))
                            .foregroundColor(statusColor(for: trip.status))
                            .accessibilityHidden(true)
                        
                        Text(trip.tripNumber)
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        Text(trip.status.displayName)
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .background(statusColor(for: trip.status))
                            .cornerRadius(10)
                            .accessibilityLabel("Trip status: \(trip.status.displayName)")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Trip \(trip.tripNumber), status \(trip.status.displayName)")
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                    
                    // Route Information
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Route")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                Image(systemName: "location.fill")
                                    .foregroundColor(.green)
                                    .font(.title3)
                                    .accessibilityHidden(true)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Start Location")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(trip.startLocation)
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .foregroundColor(.primary)
                                }
                            }
                            
                            Image(systemName: "arrow.down")
                                .foregroundColor(.secondary)
                                .padding(.leading, 8)
                                .accessibilityHidden(true)
                            
                            HStack(spacing: 12) {
                                Image(systemName: "mappin.fill")
                                    .foregroundColor(.red)
                                    .font(.title3)
                                    .accessibilityHidden(true)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("End Location")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(trip.endLocation)
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .foregroundColor(.primary)
                                }
                            }
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                    
                    // Vehicle & Driver Info
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Assignment")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        if let vehicle = vehicleInfo {
                            DetailRow(label: "Vehicle", value: "\(vehicle.vehicleNumber) - \(vehicle.make) \(vehicle.model)", icon: "car.fill")
                        }
                        
                        if let driver = driverName {
                            DetailRow(label: "Driver", value: driver, icon: "person.fill")
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                    
                    // Trip Details
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Trip Details")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        DetailRow(label: "Scheduled Start", value: formatDate(trip.scheduledStart), icon: "clock.fill")
                        
                        if let startTime = trip.startTime {
                            DetailRow(label: "Actual Start", value: formatDate(startTime), icon: "play.fill")
                        }
                        
                        if let endTime = trip.endTime {
                            DetailRow(label: "Actual End", value: formatDate(endTime), icon: "stop.fill")
                        }
                        
                        if let distance = trip.distanceKm {
                            DetailRow(label: "Distance", value: "\(distance) km", icon: "gauge.fill")
                        }
                        
                        if let duration = trip.duration {
                            let hours = Int(duration) / 3600
                            let minutes = (Int(duration) % 3600) / 60
                            DetailRow(label: "Duration", value: "\(hours)h \(minutes)m", icon: "timer")
                        }
                        
                        if let purpose = trip.purpose, !purpose.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Purpose", systemImage: "doc.text.fill")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Text(purpose)
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                            }
                        }
                        
                        if let notes = trip.notes, !notes.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Notes", systemImage: "note.text")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Text(notes)
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Trip Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(.purple)
                    .accessibilityLabel("Close")
                    .accessibilityHint("Double tap to close trip details")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingEditView = true
                    } label: {
                        Image(systemName: "pencil")
                            .foregroundColor(.purple)
                    }
                    .accessibilityLabel("Edit Trip")
                    .accessibilityHint("Double tap to edit trip information")
                }
            }
            .sheet(isPresented: $showingEditView) {
                EditTripView(trip: trip)
                    .onDisappear {
                        Task {
                            await tripViewModel.fetchAllTrips()
                        }
                    }
            }
            .task {
                await fetchData()
            }
        }
    }
    
    private func fetchData() async {
        await fetchVehicleInfo()
        await fetchDriverName()
    }
    
    private func fetchVehicleInfo() async {
        let supabase = AuthViewModel.shared.supabase
        do {
            let vehicles: [Vehicle] = try await supabase
                .from("vehicles")
                .select()
                .eq("id", value: trip.vehicleId.uuidString)
                .execute()
                .value
            
            vehicleInfo = vehicles.first
        } catch {
            print("Error fetching vehicle info: \(error)")
        }
    }
    
    private func fetchDriverName() async {
        // Ensure users are fetched
        if userViewModel.users.isEmpty {
            await userViewModel.fetchUsers()
        }
        
        // Find the user in AdminViewModel's users array
        if let user = userViewModel.users.first(where: { $0.id == trip.driverId }) {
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
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

#Preview {
    AdminTripDetailView(trip: Trip(
        id: UUID(),
        vehicleId: UUID(),
        driverId: UUID(),
        tripNumber: "TRIP-20260116-001",
        status: .scheduled,
        startLocation: "123 Main St, City A",
        endLocation: "456 Oak Ave, City B",
        startTime: nil,
        endTime: nil,
        scheduledStart: Date(),
        startLat: nil,
        startLng: nil,
        endLat: nil,
        endLng: nil,
        distanceKm: 45.5,
        purpose: "Client meeting",
        notes: "Pick up documents from office",
        createdAt: Date(),
        updatedAt: Date()
    ))
}
