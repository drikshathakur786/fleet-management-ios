//
//  MaintenanceViewModel.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 08/01/26.
//

import Foundation
import Supabase
import Combine

enum MaintenanceStatus: String, Codable, CaseIterable {
    case scheduled = "scheduled"
    case inProgress = "in_progress"
    case completed = "completed"
    case overdue = "overdue"
    case deferred = "deferred"
    
    var displayName: String {
        switch self {
        case .scheduled: return "Scheduled"
        case .inProgress: return "In Progress"
        case .completed: return "Completed"
        case .overdue: return "Overdue"
        case .deferred: return "Deferred"
        }
    }
}

enum MaintenanceType: String, Codable, CaseIterable {
    case routine = "routine"
    case repair = "repair"
    case inspection = "inspection"
    case emergency = "emergency"
    
    var displayName: String {
        switch self {
        case .routine: return "Routine"
        case .repair: return "Repair"
        case .inspection: return "Inspection"
        case .emergency: return "Emergency"
        }
    }
}

struct MaintenanceRecord: Codable, Identifiable {
    let id: UUID
    let vehicleId: UUID
    var maintainerId: UUID?
    var maintenanceType: MaintenanceType
    var status: MaintenanceStatus
    var title: String
    var description: String?
    var scheduledDate: Date
    var completedDate: Date?
    var cost: Decimal?
    var mileageAtMaintenance: Int?
    var nextMaintenanceDate: Date?
    var notes: String?
    var reportedBy: UUID?
    var reporterRole: String?
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case vehicleId = "vehicle_id"
        case maintainerId = "maintainer_id"
        case maintenanceType = "maintenance_type"
        case status, title, description
        case scheduledDate = "scheduled_date"
        case completedDate = "completed_date"
        case cost
        case mileageAtMaintenance = "mileage_at_maintenance"
        case nextMaintenanceDate = "next_maintenance_date"
        case notes
        case reportedBy = "reported_by"
        case reporterRole = "reporter_role"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct MaintainerInfo: Codable, Identifiable {
    let id: String
    let email: String
    let fullName: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case email
        case fullName = "full_name"
    }
}

struct MaintenancePartUsage: Codable, Identifiable {
    let id: UUID
    let maintenanceId: UUID
    let partId: UUID
    var quantityUsed: Int
    var costAtTime: Decimal
    var notes: String?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case maintenanceId = "maintenance_id"
        case partId = "part_id"
        case quantityUsed = "quantity_used"
        case costAtTime = "cost_at_time"
        case notes
        case createdAt = "created_at"
    }
    
    var totalCost: Decimal {
        return costAtTime * Decimal(quantityUsed)
    }
}

@MainActor
final class MaintenanceViewModel: ObservableObject {
    static let shared = MaintenanceViewModel()

    @Published var maintenanceRecords: [MaintenanceRecord] = []
    @Published var vehicles: [Vehicle] = []
    @Published var maintainers: [MaintainerInfo] = []
    @Published var maintenancePartsUsage: [UUID: [MaintenancePartUsage]] = [:]
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    @Published var selectedVehicleId: UUID?
    @Published var selectedMaintainerId: String?
    @Published var maintenanceType: MaintenanceType = .routine
    @Published var title = ""
    @Published var description = ""
    @Published var scheduledDate = Date()
    @Published var cost = ""
    @Published var notes = ""
    
    private let supabase: SupabaseClient
    
    private init(supabase: SupabaseClient = AuthViewModel.shared.supabase) {
        self.supabase = supabase
    }
    
    func fetchVehicles() async {
        do {
            let response: [Vehicle] = try await supabase
                .from("vehicles")
                .select()
                .order("vehicle_number")
                .execute()
                .value
            
            vehicles = response
        } catch {
            errorMessage = "Failed to load vehicles: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func fetchMaintainers() async {
        do {
            // Use the edge function to get users with role = maintainer
            let edgeClient = EdgeFunctionClient()
            let response: UserListResponse = try await edgeClient.invoke("list-users", body: EmptyBody())
            
            // Filter only maintainers
            let maintainerUsers = response.users.filter { $0.role == "maintainer" }
            
            maintainers = maintainerUsers.map { user in
                MaintainerInfo(
                    id: user.id.uuidString,
                    email: user.email ?? "Unknown",
                    fullName: nil // Full name not available in UserInfo, could be fetched separately if needed
                )
            }
        } catch {
            print("Error fetching maintainers: \(error)")
            // Don't show error to user, just leave maintainers empty
            maintainers = []
        }
    }
    
    func fetchMaintenanceRecords() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let response: [MaintenanceRecord] = try await supabase
                .from("maintenance_records")
                .select()
                .order("scheduled_date", ascending: false)
                .execute()
                .value
            
            maintenanceRecords = response
        } catch {
            errorMessage = "Failed to load maintenance records: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func scheduleMaintenance(affectsSafety: Bool = false) async -> Bool {
        guard validateForm() else { 
            print("❌ Form validation failed")
            return false 
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let session = try await supabase.auth.session
            print("✅ Got session for user: \(session.user.id.uuidString)")
            
            let userRole = await getUserRole()
            print("📋 User role from profiles: \(userRole ?? "nil")")
            
            struct NewMaintenanceRecord: Encodable {
                let vehicleId: String
                let maintainerId: String?
                let maintenanceType: String
                let status: String
                let title: String
                let description: String?
                let scheduledDate: String
                let cost: Decimal?
                let notes: String?
                let reportedBy: String?
                let reporterRole: String?
                let createdBy: String
                
                enum CodingKeys: String, CodingKey {
                    case vehicleId = "vehicle_id"
                    case maintainerId = "maintainer_id"
                    case maintenanceType = "maintenance_type"
                    case status, title, description
                    case scheduledDate = "scheduled_date"
                    case cost, notes
                    case reportedBy = "reported_by"
                    case reporterRole = "reporter_role"
                    case createdBy = "created_by"
                }
            }
            
            // Auto-assign maintainer based on reporter role
            // Rule 1: If a maintainer reports the issue, auto-assign them
            // Rule 2: If a driver reports the issue, leave maintainer null
            // Rule 3: If an admin schedules maintenance, use their selection
            let effectiveMaintainerId: String?
            if userRole == "maintainer" {
                // Maintainer reporting issue - auto-assign to themselves
                effectiveMaintainerId = session.user.id.uuidString
            } else if userRole == "driver" {
                // Driver reporting issue - leave maintainer null for later assignment
                effectiveMaintainerId = nil
            } else {
                // Admin or other role - use their manual selection
                effectiveMaintainerId = selectedMaintainerId
            }
            
            let newRecord = NewMaintenanceRecord(
                vehicleId: selectedVehicleId!.uuidString,
                maintainerId: effectiveMaintainerId,
                maintenanceType: maintenanceType.rawValue,
                status: "scheduled",
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                description: description.isEmpty ? nil : description.trimmingCharacters(in: .whitespacesAndNewlines),
                scheduledDate: ISO8601DateFormatter().string(from: scheduledDate),
                cost: cost.isEmpty ? nil : Decimal(string: cost),
                notes: notes.isEmpty ? nil : notes.trimmingCharacters(in: .whitespacesAndNewlines),
                reportedBy: session.user.id.uuidString,
                reporterRole: userRole,
                createdBy: session.user.id.uuidString
            )
            
            let _: MaintenanceRecord = try await supabase
                .from("maintenance_records")
                .insert(newRecord)
                .select()
                .single()
                .execute()
                .value
    
            
            if affectsSafety {
                await updateVehicleStatus(vehicleId: selectedVehicleId!, status: "maintenance")
            }
            
            clearForm()
            await fetchMaintenanceRecords()
            return true
        } catch {
            if let postgrestError = error as? PostgrestError {
                print("   Code: \(postgrestError.code ?? "no code")")
                print("   Message: \(postgrestError.message)")
                print("   Hint: \(postgrestError.hint ?? "no hint")")
            }
            errorMessage = "Failed to schedule maintenance: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    // Helper to update vehicle status (duplicated from VehicleViewModel to avoid circular dependency or context switching)
    private func updateVehicleStatus(vehicleId: UUID, status: String) async {
        do {
            struct StatusUpdate: Encodable {
                let status: String
            }
            
            try await supabase
                .from("vehicles")
                .update(StatusUpdate(status: status))
                .eq("id", value: vehicleId.uuidString)
                .execute()
        } catch {
            print("Failed to auto-update vehicle status: \(error)")
        }
    }
    
    func updateMaintenance(_ record: MaintenanceRecord) async -> Bool {
        guard validateForm() else { return false }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct UpdateMaintenanceRecord: Encodable {
                let vehicleId: String
                let maintainerId: String?
                let maintenanceType: String
                let title: String
                let description: String?
                let scheduledDate: String
                let cost: Decimal?
                let notes: String?
                
                enum CodingKeys: String, CodingKey {
                    case vehicleId = "vehicle_id"
                    case maintainerId = "maintainer_id"
                    case maintenanceType = "maintenance_type"
                    case title, description
                    case scheduledDate = "scheduled_date"
                    case cost, notes
                }
            }
            
            let updatedRecord = UpdateMaintenanceRecord(
                vehicleId: selectedVehicleId!.uuidString,
                maintainerId: selectedMaintainerId,
                maintenanceType: maintenanceType.rawValue,
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                description: description.isEmpty ? nil : description.trimmingCharacters(in: .whitespacesAndNewlines),
                scheduledDate: ISO8601DateFormatter().string(from: scheduledDate),
                cost: cost.isEmpty ? nil : Decimal(string: cost),
                notes: notes.isEmpty ? nil : notes.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            
            try await supabase
                .from("maintenance_records")
                .update(updatedRecord)
                .eq("id", value: record.id.uuidString)
                .execute()
            
            clearForm()
            await fetchMaintenanceRecords()
            return true
        } catch {
            errorMessage = "Failed to update maintenance: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func deleteMaintenance(_ record: MaintenanceRecord) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await supabase
                .from("maintenance_records")
                .delete()
                .eq("id", value: record.id.uuidString)
                .execute()
            
            await fetchMaintenanceRecords()
        } catch {
            errorMessage = "Failed to delete maintenance: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func loadMaintenanceData(_ record: MaintenanceRecord) {
        selectedVehicleId = record.vehicleId
        selectedMaintainerId = record.maintainerId?.uuidString
        maintenanceType = record.maintenanceType
        title = record.title
        description = record.description ?? ""
        scheduledDate = record.scheduledDate
        cost = record.cost != nil ? String(describing: record.cost!) : ""
        notes = record.notes ?? ""
    }
    
    private func validateForm() -> Bool {
        guard selectedVehicleId != nil else {
            errorMessage = "Please select a vehicle"
            showError = true
            return false
        }
        
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            errorMessage = "Title is required"
            showError = true
            return false
        }
        
        if !cost.isEmpty, Decimal(string: cost) == nil {
            errorMessage = "Please enter a valid cost"
            showError = true
            return false
        }
        
        return true
    }
    
    func clearForm() {
        selectedVehicleId = nil
        selectedMaintainerId = nil
        maintenanceType = .routine
        title = ""
        description = ""
        scheduledDate = Date()
        cost = ""
        notes = ""
    }
    
    // MARK: - Status Update Methods
    
    func updateMaintenanceStatus(_ record: MaintenanceRecord, newStatus: MaintenanceStatus) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct UpdateStatus: Encodable {
                let status: String
                let completedDate: String?
                
                enum CodingKeys: String, CodingKey {
                    case status
                    case completedDate = "completed_date"
                }
            }
            
            let update = UpdateStatus(
                status: newStatus.rawValue,
                completedDate: newStatus == .completed ? ISO8601DateFormatter().string(from: Date()) : nil
            )
            
            try await supabase
                .from("maintenance_records")
                .update(update)
                .eq("id", value: record.id.uuidString)
                .execute()
            
            await fetchMaintenanceRecords()
            return true
        } catch {
            errorMessage = "Failed to update status: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func startMaintenance(_ record: MaintenanceRecord) async -> Bool {
        return await updateMaintenanceStatus(record, newStatus: .inProgress)
    }
    
    func deferMaintenance(_ record: MaintenanceRecord, newDate: Date) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct DeferUpdate: Encodable {
                let status: String
                let scheduledDate: String
                
                enum CodingKeys: String, CodingKey {
                    case status
                    case scheduledDate = "scheduled_date"
                }
            }
            
            let update = DeferUpdate(
                status: MaintenanceStatus.deferred.rawValue,
                scheduledDate: ISO8601DateFormatter().string(from: newDate)
            )
            
            try await supabase
                .from("maintenance_records")
                .update(update)
                .eq("id", value: record.id.uuidString)
                .execute()
            
            await fetchMaintenanceRecords()
            return true
        } catch {
            errorMessage = "Failed to defer maintenance: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func completeMaintenance(_ record: MaintenanceRecord, finalCost: Decimal?) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct CompleteUpdate: Encodable {
                let status: String
                let completedDate: String
                let cost: Decimal?
                
                enum CodingKeys: String, CodingKey {
                    case status
                    case completedDate = "completed_date"
                    case cost
                }
            }
            
            let update = CompleteUpdate(
                status: MaintenanceStatus.completed.rawValue,
                completedDate: ISO8601DateFormatter().string(from: Date()),
                cost: finalCost
            )
            
            try await supabase
                .from("maintenance_records")
                .update(update)
                .eq("id", value: record.id.uuidString)
                .execute()
            
            await fetchMaintenanceRecords()
            return true
        } catch {
            errorMessage = "Failed to complete maintenance: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func assignMaintainer(_ record: MaintenanceRecord, maintainerId: UUID) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct AssignUpdate: Encodable {
                let maintainerId: String
                
                enum CodingKeys: String, CodingKey {
                    case maintainerId = "maintainer_id"
                }
            }
            
            let update = AssignUpdate(maintainerId: maintainerId.uuidString)
            
            try await supabase
                .from("maintenance_records")
                .update(update)
                .eq("id", value: record.id.uuidString)
                .execute()
            
            await fetchMaintenanceRecords()
            return true
        } catch {
            errorMessage = "Failed to assign maintainer: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    // MARK: - Filter Methods
    
    func getMaintenanceByStatus(_ status: MaintenanceStatus) -> [MaintenanceRecord] {
        return maintenanceRecords.filter { $0.status == status }
    }
    
    func getOverdueMaintenanceCount() -> Int {
        return maintenanceRecords.filter { $0.status == .overdue }.count
    }
    
    func getPendingMaintenanceCount() -> Int {
        return maintenanceRecords.filter { $0.status == .scheduled }.count
    }
    
    func getInProgressMaintenanceCount() -> Int {
        return maintenanceRecords.filter { $0.status == .inProgress }.count
    }
    
    func getCompletedMaintenanceCount() -> Int {
        return maintenanceRecords.filter { $0.status == .completed }.count
    }
    
    func getMaintenanceForVehicle(_ vehicleId: UUID) -> [MaintenanceRecord] {
        return maintenanceRecords.filter { $0.vehicleId == vehicleId }
    }
    
    func getTotalMaintenanceCost() -> Decimal {
        return maintenanceRecords.compactMap { $0.cost }.reduce(0, +)
    }
    
    // MARK: - Parts Management
    
    func fetchPartsUsedForMaintenance(_ maintenanceId: UUID) async {
        do {
            let response: [MaintenancePartUsage] = try await supabase
                .from("maintenance_parts_used")
                .select()
                .eq("maintenance_id", value: maintenanceId.uuidString)
                .execute()
                .value
            
            maintenancePartsUsage[maintenanceId] = response
        } catch {
            print("Error fetching parts used: \(error)")
            maintenancePartsUsage[maintenanceId] = []
        }
    }
    
    func addPartUsage(maintenanceId: UUID, partId: UUID, quantityUsed: Int, costAtTime: Decimal, notes: String?) async -> Bool {
        do {
            struct NewPartUsage: Encodable {
                let maintenanceId: String
                let partId: String
                let quantityUsed: Int
                let costAtTime: String
                let notes: String?
                
                enum CodingKeys: String, CodingKey {
                    case maintenanceId = "maintenance_id"
                    case partId = "part_id"
                    case quantityUsed = "quantity_used"
                    case costAtTime = "cost_at_time"
                    case notes
                }
            }
            
            let newPart = NewPartUsage(
                maintenanceId: maintenanceId.uuidString,
                partId: partId.uuidString,
                quantityUsed: quantityUsed,
                costAtTime: String(describing: costAtTime),
                notes: notes
            )
            
            try await supabase
                .from("maintenance_parts_used")
                .insert(newPart)
                .execute()
            
            await fetchPartsUsedForMaintenance(maintenanceId)
            return true
        } catch {
            errorMessage = "Failed to add part: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func deletePartUsage(_ partUsageId: UUID, maintenanceId: UUID) async -> Bool {
        do {
            try await supabase
                .from("maintenance_parts_used")
                .delete()
                .eq("id", value: partUsageId.uuidString)
                .execute()
            
            await fetchPartsUsedForMaintenance(maintenanceId)
            return true
        } catch {
            errorMessage = "Failed to delete part: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    // MARK: - Cost Analytics
    
    func getTotalCostForVehicle(_ vehicleId: UUID) -> Decimal {
        let maintenanceCost = maintenanceRecords
            .filter { $0.vehicleId == vehicleId }
            .compactMap { $0.cost }
            .reduce(0, +)
        
        let partsCost = maintenanceRecords
            .filter { $0.vehicleId == vehicleId }
            .compactMap { record in
                maintenancePartsUsage[record.id]?.reduce(Decimal(0)) { $0 + $1.totalCost }
            }
            .reduce(0, +)
        
        return maintenanceCost + partsCost
    }
    
    func getTotalCostForMaintenance(_ maintenanceId: UUID) -> Decimal {
        let record = maintenanceRecords.first { $0.id == maintenanceId }
        let maintenanceCost = record?.cost ?? 0
        let partsCost = maintenancePartsUsage[maintenanceId]?.reduce(Decimal(0)) { $0 + $1.totalCost } ?? 0
        
        return maintenanceCost + partsCost
    }
    
    func getMaintenanceCostsByType() -> [(MaintenanceType, Decimal)] {
        var costsByType: [MaintenanceType: Decimal] = [:]
        
        for record in maintenanceRecords {
            let cost = record.cost ?? 0
            costsByType[record.maintenanceType, default: 0] += cost
        }
        
        return costsByType.sorted { $0.value > $1.value }
    }
    
    func getAverageCostPerMaintenance() -> Decimal {
        let total = getTotalMaintenanceCost()
        let count = maintenanceRecords.filter { $0.cost != nil && $0.cost! > 0 }.count
        return count > 0 ? total / Decimal(count) : 0
    }
    
    // MARK: - User Role Helper
    
    private func getUserRole() async -> String? {
        do {
            let session = try await supabase.auth.session
            print("🔍 Fetching role for user: \(session.user.id.uuidString)")
            
            struct ProfileRole: Decodable {
                let role: String?
            }
            
            let profile: ProfileRole = try await supabase
                .from("profiles")
                .select("role")
                .eq("id", value: session.user.id.uuidString)
                .single()
                .execute()
                .value
            
            return profile.role
        } catch {
            if let postgrestError = error as? PostgrestError {
                print("   Postgrest Code: \(postgrestError.code ?? "no code")")
                print("   Postgrest Message: \(postgrestError.message)")
            }
            return nil
        }
    }
    
    // MARK: - Reported Issues
    
    func getReportedIssues() -> [MaintenanceRecord] {
        return maintenanceRecords.filter { $0.reportedBy != nil }
    }
    
    func getIssuesReportedByDrivers() -> [MaintenanceRecord] {
        return maintenanceRecords.filter { $0.reporterRole == "driver" }
    }
    
    func getIssuesReportedByMaintainers() -> [MaintenanceRecord] {
        return maintenanceRecords.filter { $0.reporterRole == "maintainer" }
    }
    
    // MARK: - SOS Emergency Reporting
    
    /// Reports an SOS emergency alert from a driver
    /// Creates an emergency maintenance record visible to admins
    func reportSOS() async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let session = try await supabase.auth.session
            let userRole = await getUserRole()
            
            // Get driver's assigned vehicle
            let vehicleViewModel = VehicleViewModel.shared
            guard let assignedVehicle = await vehicleViewModel.getDriverVehicle() else {
                errorMessage = "No vehicle assigned. Please contact administrator."
                showError = true
                return false
            }
            
            let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short)
            
            struct SOSRecord: Encodable {
                let vehicleId: String
                let maintainerId: String?
                let maintenanceType: String
                let status: String
                let title: String
                let description: String
                let scheduledDate: String
                let notes: String?
                let reportedBy: String
                let reporterRole: String
                let createdBy: String
                
                enum CodingKeys: String, CodingKey {
                    case vehicleId = "vehicle_id"
                    case maintainerId = "maintainer_id"
                    case maintenanceType = "maintenance_type"
                    case status, title, description
                    case scheduledDate = "scheduled_date"
                    case notes
                    case reportedBy = "reported_by"
                    case reporterRole = "reporter_role"
                    case createdBy = "created_by"
                }
            }
            
            let sosRecord = SOSRecord(
                vehicleId: assignedVehicle.id.uuidString,
                maintainerId: nil, // Leave unassigned for admin to assign
                maintenanceType: "emergency",
                status: "scheduled",
                title: "SOS Alert - Driver Emergency",
                description: "Driver has triggered an SOS alert at \(timestamp). Immediate assistance required.",
                scheduledDate: ISO8601DateFormatter().string(from: Date()),
                notes: "SOS alert triggered by driver. Vehicle: \(assignedVehicle.vehicleNumber)",
                reportedBy: session.user.id.uuidString,
                reporterRole: userRole ?? "driver",
                createdBy: session.user.id.uuidString
            )
            
            let _: MaintenanceRecord = try await supabase
                .from("maintenance_records")
                .insert(sosRecord)
                .select()
                .single()
                .execute()
                .value
            
            // Mark vehicle as needing maintenance due to safety concern
            await updateVehicleStatus(vehicleId: assignedVehicle.id, status: "maintenance")
            
            await fetchMaintenanceRecords()
            return true
        } catch {
            errorMessage = "Failed to send SOS alert: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
}
