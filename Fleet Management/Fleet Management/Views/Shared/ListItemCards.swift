//
//  ListItemCards.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 22/01/26.
//

import SwiftUI

// MARK: - Vehicle List Item Card
struct VehicleListItemCard: View {
    let vehicle: Vehicle
    var driverName: String? = nil
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                // Car Icon
                Image(systemName: "car.fill")
                    .font(.title)
                    .foregroundColor(statusColor(for: vehicle.status))
                    .frame(width: 50, height: 50)
                    .background(statusColor(for: vehicle.status).opacity(0.1))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(vehicle.vehicleNumber)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    Text("\(vehicle.make) \(vehicle.model)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Status Badge
                VehicleStatusBadge(status: vehicle.status)
            }
            
            Divider()
            
            // Driver Info
            if let driver = driverName {
                HStack(spacing: 8) {
                    Image(systemName: "person.fill")
                        .font(.caption)
                        .foregroundColor(.purple)
                        .accessibilityHidden(true)
                    Text("Driver: \(driver)")
                        .font(.subheadline)
                        .foregroundColor(.primary)
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "person.fill.xmark")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .accessibilityHidden(true)
                    Text("No driver assigned")
                        .font(.subheadline)
                        .foregroundColor(.orange)
                }
            }
            
            // Vehicle Details
            HStack(spacing: 20) {
                Label(vehicle.licensePlate, systemImage: "number")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Label("\(vehicle.mileage) km", systemImage: "gauge.fill")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let capacity = vehicle.capacity {
                    Label("\(capacity) seats", systemImage: "person.2.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(colorScheme == .dark ? Color(UIColor.secondarySystemBackground) : Color(UIColor.systemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(colorScheme == .light ? 0.2 : 0), lineWidth: 1)
        )
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(colorScheme == .light ? 0.05 : 0), radius: 4, x: 0, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Vehicle \(vehicle.vehicleNumber), \(vehicle.make) \(vehicle.model), status \(vehicle.status.displayName)\(driverName != nil ? ", driver \(driverName!)" : ", no driver assigned"), license plate \(vehicle.licensePlate), mileage \(vehicle.mileage) kilometers\(vehicle.capacity != nil ? ", capacity \(vehicle.capacity!) seats" : "")")
        .accessibilityHint("Double tap to view vehicle details")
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

// MARK: - Trip List Item Card
struct TripListItemCard: View {
    let trip: Trip
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(trip.tripNumber)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundStyle(.primary)
                    
                    Text(formatDate(trip.scheduledStart))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                // Status Badge
                TripStatusBadge(status: trip.status)
            }
            
            Divider()
            
            // Route
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "location.fill")
                            .foregroundStyle(.green)
                            .font(.subheadline)
                            .accessibilityHidden(true)
                        Text(trip.startLocation)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }
                    
                    Image(systemName: "arrow.down")
                        .foregroundStyle(.secondary)
                        .font(.caption2)
                        .padding(.leading, 4)
                        .accessibilityHidden(true)
                    
                    HStack(spacing: 8) {
                        Image(systemName: "mappin.fill")
                            .foregroundStyle(.red)
                            .font(.subheadline)
                            .accessibilityHidden(true)
                        Text(trip.endLocation)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }
                }
                
                Spacer()
            }
            
            // Additional Info
            HStack(spacing: 16) {
                if let distance = trip.distanceKm {
                    Label("\(distance) km", systemImage: "gauge")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Label(formatDate(trip.scheduledStart), systemImage: "clock.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            if let purpose = trip.purpose, !purpose.isEmpty {
                Text(purpose)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .padding(.top, 4)
            }
        }
        .padding()
        .background(colorScheme == .dark ? Color(UIColor.secondarySystemBackground) : Color(UIColor.systemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(colorScheme == .light ? 0.2 : 0), lineWidth: 1)
        )
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(colorScheme == .light ? 0.05 : 0), radius: 4, x: 0, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Trip \(trip.tripNumber), status \(trip.status.displayName), from \(trip.startLocation) to \(trip.endLocation)\(trip.distanceKm != nil ? ", distance \(trip.distanceKm!) kilometers" : ""), scheduled \(formatDate(trip.scheduledStart))\(trip.purpose != nil && !trip.purpose!.isEmpty ? ", purpose \(trip.purpose!)" : "")")
        .accessibilityHint("Double tap to view trip details")
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Maintenance List Item Card
struct MaintenanceListItemCard: View {
    let record: MaintenanceRecord
    var vehicleNumber: String? = nil
    var maintainerName: String? = nil
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(record.title)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    Text(record.maintenanceType.displayName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Status Badge
                MaintenanceStatusBadge(status: record.status)
            }
            
            Divider()
            
            // Vehicle and Maintainer Info
            VStack(alignment: .leading, spacing: 8) {
                if let vehicle = vehicleNumber {
                    HStack(spacing: 8) {
                        Image(systemName: "car.fill")
                            .font(.caption)
                            .foregroundColor(.blue)
                            .accessibilityHidden(true)
                        Text("Vehicle: \(vehicle)")
                            .font(.subheadline)
                            .foregroundColor(.primary)
                    }
                }
                
                if let maintainer = maintainerName {
                    HStack(spacing: 8) {
                        Image(systemName: "person.fill")
                            .font(.caption)
                            .foregroundColor(.purple)
                            .accessibilityHidden(true)
                        Text("Maintainer: \(maintainer)")
                            .font(.subheadline)
                            .foregroundColor(.primary)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "person.fill.xmark")
                            .font(.caption)
                            .foregroundColor(.orange)
                            .accessibilityHidden(true)
                        Text("No maintainer assigned")
                            .font(.subheadline)
                            .foregroundColor(.orange)
                    }
                }
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(formatDate(record.scheduledDate), systemImage: "calendar")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    if let cost = record.cost {
                        Label("₹\(cost.formatted())", systemImage: "indianrupeesign.circle.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                if let description = record.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding()
        .background(colorScheme == .dark ? Color(UIColor.secondarySystemBackground) : Color(UIColor.systemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(colorScheme == .light ? 0.2 : 0), lineWidth: 1)
        )
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(colorScheme == .light ? 0.05 : 0), radius: 4, x: 0, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Maintenance: \(record.title), type \(record.maintenanceType.displayName), status \(record.status.displayName)\(vehicleNumber != nil ? ", vehicle \(vehicleNumber!)" : "")\(maintainerName != nil ? ", maintainer \(maintainerName!)" : ", no maintainer assigned"), scheduled \(formatDate(record.scheduledDate))\(record.cost != nil ? ", cost ₹\(record.cost!.formatted())" : "")\(record.description != nil && !record.description!.isEmpty ? ", \(record.description!)" : "")")
        .accessibilityHint("Double tap to view maintenance details")
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 16) {
            VehicleListItemCard(
                vehicle: Vehicle(
                    id: UUID(),
                    vehicleNumber: "MH12AB1234",
                    make: "Toyota",
                    model: "Camry",
                    year: 2023,
                    color: "Silver",
                    vin: "123456789",
                    licensePlate: "MH12AB1234",
                    status: .available,
                    mileage: 15000,
                    fuelType: "Petrol",
                    capacity: 5,
                    notes: nil,
                    assignedDriverId: nil,
                    createdAt: Date(),
                    updatedAt: Date()
                ),
                driverName: "John Doe"
            )
            
            TripListItemCard(
                trip: Trip(
                    id: UUID(),
                    vehicleId: UUID(),
                    driverId: UUID(),
                    tripNumber: "TRIP-001",
                    status: .scheduled,
                    startLocation: "Mumbai",
                    endLocation: "Pune",
                    startTime: nil,
                    endTime: nil,
                    scheduledStart: Date(),
                    startLat: nil,
                    startLng: nil,
                    endLat: nil,
                    endLng: nil,
                    distanceKm: nil,
                    purpose: "Business Meeting",
                    notes: nil,
                    createdAt: Date(),
                    updatedAt: Date()
                )
            )
        }
        .padding()
    }
}
