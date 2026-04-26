//
//  VehicleViewModel.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 08/01/26.
//

import Foundation
import Supabase
import Combine

enum VehicleStatus: String, Codable, CaseIterable {
    case available = "available"
    case inUse = "in_use"
    case maintenance = "maintenance"
    case outOfService = "out_of_service"
    
    var displayName: String {
        switch self {
        case .available: return "Available"
        case .inUse: return "In Use"
        case .maintenance: return "Maintenance"
        case .outOfService: return "Out of Service"
        }
    }
}

struct Vehicle: Codable, Identifiable {
    let id: UUID
    var vehicleNumber: String
    var make: String
    var model: String
    var year: Int
    var color: String?
    var vin: String?
    var licensePlate: String
    var status: VehicleStatus
    var mileage: Int
    var fuelType: String?
    var capacity: Int?
    var notes: String?
    var assignedDriverId: UUID?
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case vehicleNumber = "vehicle_number"
        case make, model, year, color, vin
        case licensePlate = "license_plate"
        case status, mileage
        case fuelType = "fuel_type"
        case capacity, notes
        case assignedDriverId = "assigned_driver_id"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

@MainActor
final class VehicleViewModel: ObservableObject {
    static let shared = VehicleViewModel()

    @Published var vehicles: [Vehicle] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    // Form fields
    @Published var vehicleNumber = ""
    @Published var make = ""
    @Published var model = ""
    @Published var year = ""
    @Published var color = ""
    @Published var vin = ""
    @Published var licensePlate = ""
    @Published var mileage = ""
    @Published var fuelType = ""
    @Published var capacity = ""
    @Published var notes = ""
    
    private let supabase: SupabaseClient
    
    private init(supabase: SupabaseClient = AuthViewModel.shared.supabase) {
        self.supabase = supabase
    }
    
    func fetchVehicles() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let response: [Vehicle] = try await supabase
                .from("vehicles")
                .select()
                .order("created_at", ascending: false)
                .execute()
                .value
            
            vehicles = response
        } catch {
            errorMessage = "Failed to load vehicles: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func addVehicle() async -> Bool {
        guard validateForm() else { return false }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let session = try await supabase.auth.session
            
            struct NewVehicle: Encodable {
                let vehicle_number: String
                let make: String
                let model: String
                let year: Int
                let color: String?
                let vin: String?
                let license_plate: String
                let status: String
                let mileage: Int
                let fuel_type: String?
                let capacity: Int?
                let notes: String?
                let created_by: String
            }
            
            let trimmedVehicleNumber = vehicleNumber.trimmingCharacters(in: .whitespacesAndNewlines)
            let newVehicle = NewVehicle(
                vehicle_number: trimmedVehicleNumber,
                make: make.trimmingCharacters(in: .whitespacesAndNewlines),
                model: model.trimmingCharacters(in: .whitespacesAndNewlines),
                year: Int(year) ?? 2024,
                color: color.isEmpty ? nil : color.trimmingCharacters(in: .whitespacesAndNewlines),
                vin: vin.isEmpty ? nil : vin.trimmingCharacters(in: .whitespacesAndNewlines),
                license_plate: trimmedVehicleNumber,
                status: "available",
                mileage: Int(mileage) ?? 0,
                fuel_type: fuelType.isEmpty ? nil : fuelType.trimmingCharacters(in: .whitespacesAndNewlines),
                capacity: capacity.isEmpty ? nil : Int(capacity),
                notes: notes.isEmpty ? nil : notes.trimmingCharacters(in: .whitespacesAndNewlines),
                created_by: session.user.id.uuidString
            )
            
            try await supabase
                .from("vehicles")
                .insert(newVehicle)
                .execute()
            
            clearForm()
            await fetchVehicles()
            return true
        } catch {
            errorMessage = "Failed to add vehicle: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func updateVehicle(_ vehicle: Vehicle) async -> Bool {
        guard validateForm() else { return false }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct UpdateVehicle: Encodable {
                let vehicle_number: String
                let make: String
                let model: String
                let year: Int
                let color: String?
                let vin: String?
                let license_plate: String
                let status: String
                let mileage: Int
                let fuel_type: String?
                let capacity: Int?
                let notes: String?
            }
            
            let trimmedVehicleNumber = vehicleNumber.trimmingCharacters(in: .whitespacesAndNewlines)
            let updatedVehicle = UpdateVehicle(
                vehicle_number: trimmedVehicleNumber,
                make: make.trimmingCharacters(in: .whitespacesAndNewlines),
                model: model.trimmingCharacters(in: .whitespacesAndNewlines),
                year: Int(year) ?? vehicle.year,
                color: color.isEmpty ? nil : color.trimmingCharacters(in: .whitespacesAndNewlines),
                vin: vin.isEmpty ? nil : vin.trimmingCharacters(in: .whitespacesAndNewlines),
                license_plate: trimmedVehicleNumber,
                status: vehicle.status.rawValue,
                mileage: Int(mileage) ?? vehicle.mileage,
                fuel_type: fuelType.isEmpty ? nil : fuelType.trimmingCharacters(in: .whitespacesAndNewlines),
                capacity: capacity.isEmpty ? nil : Int(capacity),
                notes: notes.isEmpty ? nil : notes.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            
            try await supabase
                .from("vehicles")
                .update(updatedVehicle)
                .eq("id", value: vehicle.id.uuidString)
                .execute()
            
            clearForm()
            await fetchVehicles()
            return true
        } catch {
            errorMessage = "Failed to update vehicle: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func deleteVehicle(_ vehicle: Vehicle) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await supabase
                .from("vehicles")
                .delete()
                .eq("id", value: vehicle.id.uuidString)
                .execute()
            
            await fetchVehicles()
        } catch {
            errorMessage = "Failed to delete vehicle: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func loadVehicleData(_ vehicle: Vehicle) {
        vehicleNumber = vehicle.vehicleNumber
        make = vehicle.make
        model = vehicle.model
        year = String(vehicle.year)
        color = vehicle.color ?? ""
        vin = vehicle.vin ?? ""
        licensePlate = vehicle.vehicleNumber
        mileage = String(vehicle.mileage)
        fuelType = vehicle.fuelType ?? ""
        capacity = vehicle.capacity != nil ? String(vehicle.capacity!) : ""
        notes = vehicle.notes ?? ""
    }
    
    static func isValidIndianVehicleNumber(_ number: String) -> Bool {
        let cleaned = number.replacingOccurrences(of: " ", with: "").uppercased()
        let standardPattern = "^[A-Z]{2}[0-9]{1,2}[A-HJ-NP-Z]{0,2}[0-9]{4}$"
        
        let bhSeriesPattern = "^[0-9]{2}BH[0-9]{4}[A-HJ-NP-Z]{1,2}$"
        
        let standardRegex = try? NSRegularExpression(pattern: standardPattern, options: [])
        let bhSeriesRegex = try? NSRegularExpression(pattern: bhSeriesPattern, options: [])
        
        let range = NSRange(location: 0, length: cleaned.utf16.count)
        
        // Check if it matches standard format
        if let standardRegex = standardRegex,
           standardRegex.firstMatch(in: cleaned, options: [], range: range) != nil {
            return true
        }
        
        // Check if it matches BH series format
        if let bhSeriesRegex = bhSeriesRegex,
           bhSeriesRegex.firstMatch(in: cleaned, options: [], range: range) != nil {
            return true
        }
        
        return false
    }
    
    private func validateForm() -> Bool {
        let trimmedVehicleNumber = vehicleNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMake = make.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedVehicleNumber.isEmpty else {
            errorMessage = "Vehicle number is required"
            showError = true
            return false
        }
        
        guard Self.isValidIndianVehicleNumber(trimmedVehicleNumber) else {
            errorMessage = "Vehicle number must be in valid Indian format (e.g., MH12AB1234 or 22BH3456AB)"
            showError = true
            return false
        }
        
        guard !trimmedMake.isEmpty else {
            errorMessage = "Make is required"
            showError = true
            return false
        }
        
        guard !trimmedModel.isEmpty else {
            errorMessage = "Model is required"
            showError = true
            return false
        }
        
        guard let yearInt = Int(year), yearInt >= 1900, yearInt <= 2100 else {
            errorMessage = "Please enter a valid year"
            showError = true
            return false
        }
        
        return true
    }
    
    func clearForm() {
        vehicleNumber = ""
        make = ""
        model = ""
        year = ""
        color = ""
        vin = ""
        licensePlate = ""
        mileage = ""
        fuelType = ""
        capacity = ""
        notes = ""
    }
    
    // MARK: - Driver Assignment Methods
    
    func assignDriverToVehicle(vehicleId: UUID, driverId: UUID) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Check if driver already has a vehicle assigned
            if let existingVehicle = await getVehicleForDriver(driverId: driverId) {
                errorMessage = "This driver is already assigned to vehicle \(existingVehicle.vehicleNumber). A driver can only be assigned to one vehicle at a time."
                showError = true
                return false
            }
            
            struct AssignDriver: Encodable {
                let assigned_driver_id: String
            }
            
            let assignment = AssignDriver(assigned_driver_id: driverId.uuidString)
            
            try await supabase
                .from("vehicles")
                .update(assignment)
                .eq("id", value: vehicleId.uuidString)
                .execute()
            
            await fetchVehicles()
            return true
        } catch {
            errorMessage = "Failed to assign driver: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func unassignDriverFromVehicle(vehicleId: UUID) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Get the vehicle to check assigned driver
            let vehicleResponse: [Vehicle] = try await supabase
                .from("vehicles")
                .select()
                .eq("id", value: vehicleId.uuidString)
                .execute()
                .value
            
            guard let vehicle = vehicleResponse.first, let driverId = vehicle.assignedDriverId else {
                // No driver assigned, nothing to unassign
                return true
            }
            
            // Check if driver has any active or scheduled trips
            let tripsResponse: [Trip] = try await supabase
                .from("trips")
                .select()
                .eq("driver_id", value: driverId.uuidString)
                .in("status", values: ["scheduled", "in_progress"])
                .execute()
                .value
            
            if !tripsResponse.isEmpty {
                let tripCount = tripsResponse.count
                let tripWord = tripCount == 1 ? "trip" : "trips"
                errorMessage = "Cannot unassign driver. They have \(tripCount) active or scheduled \(tripWord). Please cancel or complete these trips first."
                showError = true
                return false
            }
            
            struct UnassignDriver: Encodable {
                let assigned_driver_id: String?
            }
            
            let unassignment = UnassignDriver(assigned_driver_id: nil)
            
            try await supabase
                .from("vehicles")
                .update(unassignment)
                .eq("id", value: vehicleId.uuidString)
                .execute()
            
            await fetchVehicles()
            return true
        } catch {
            errorMessage = "Failed to unassign driver: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func getVehicleForDriver(driverId: UUID) async -> Vehicle? {
        do {
            let response: [Vehicle] = try await supabase
                .from("vehicles")
                .select()
                .eq("assigned_driver_id", value: driverId.uuidString)
                .execute()
                .value
            
            return response.first
        } catch {
            errorMessage = "Failed to get vehicle for driver: \(error.localizedDescription)"
            showError = true
            return nil
        }
    }
    
    func getDriverVehicle() async -> Vehicle? {
        do {
            let session = try await supabase.auth.session
            return await getVehicleForDriver(driverId: session.user.id)
        } catch {
            errorMessage = "Failed to get driver vehicle: \(error.localizedDescription)"
            showError = true
            return nil
        }
    }
    
    /// Get list of driver IDs that already have vehicles assigned
    func getAssignedDriverIds() async -> Set<UUID> {
        do {
            let response: [Vehicle] = try await supabase
                .from("vehicles")
                .select()
                .not("assigned_driver_id", operator: .is, value: "null")
                .execute()
                .value
            
            return Set(response.compactMap { $0.assignedDriverId })
        } catch {
            return Set()
        }
    }
}
