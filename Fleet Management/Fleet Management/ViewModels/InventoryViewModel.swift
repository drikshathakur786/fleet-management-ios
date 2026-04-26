//
//  InventoryViewModel.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import Foundation
import Supabase
import Combine

enum PartCategory: String, Codable, CaseIterable {
    case engine = "engine"
    case transmission = "transmission"
    case brakes = "brakes"
    case suspension = "suspension"
    case electrical = "electrical"
    case body = "body"
    case tires = "tires"
    case fluids = "fluids"
    case filters = "filters"
    case other = "other"
    
    var displayName: String {
        return rawValue.capitalized
    }
    
    var icon: String {
        switch self {
        case .engine: return "engine.combustion"
        case .transmission: return "gearshape.2"
        case .brakes: return "brake.signal"
        case .suspension: return "shippingbox"
        case .electrical: return "bolt.fill"
        case .body: return "car"
        case .tires: return "figure.roll"
        case .fluids: return "drop.fill"
        case .filters: return "air.purifier"
        case .other: return "wrench.and.screwdriver"
        }
    }
}

struct InventoryPart: Codable, Identifiable {
    let id: UUID
    var partNumber: String
    var partName: String
    var category: PartCategory
    var description: String?
    var quantity: Int
    var unitCost: Decimal
    var reorderLevel: Int
    var supplierName: String?
    var supplierContact: String?
    var location: String?
    var notes: String?
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case partNumber = "part_number"
        case partName = "part_name"
        case category, description, quantity
        case unitCost = "unit_cost"
        case reorderLevel = "reorder_level"
        case supplierName = "supplier_name"
        case supplierContact = "supplier_contact"
        case location, notes
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
    
    var isLowStock: Bool {
        return quantity <= reorderLevel
    }
    
    var totalValue: Decimal {
        return unitCost * Decimal(quantity)
    }
}

struct MaintenancePartUsed: Codable, Identifiable {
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
}

@MainActor
final class InventoryViewModel: ObservableObject {
    static let shared = InventoryViewModel()

    @Published var parts: [InventoryPart] = []
    @Published var partsUsed: [MaintenancePartUsed] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    // Form fields
    @Published var partNumber = ""
    @Published var partName = ""
    @Published var category: PartCategory = .other
    @Published var description = ""
    @Published var quantity = ""
    @Published var unitCost = ""
    @Published var reorderLevel = ""
    @Published var supplierName = ""
    @Published var supplierContact = ""
    @Published var location = ""
    @Published var notes = ""
    
    private let supabase: SupabaseClient
    
    private init(supabase: SupabaseClient = AuthViewModel.shared.supabase) {
        self.supabase = supabase
    }
    
    // MARK: - Fetch Methods
    
    func fetchParts() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let response: [InventoryPart] = try await supabase
                .from("inventory_parts")
                .select()
                .order("part_name")
                .execute()
                .value
            
            parts = response
        } catch {
            errorMessage = "Failed to load parts: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func fetchPartsUsed(forMaintenance maintenanceId: UUID) async {
        do {
            let response: [MaintenancePartUsed] = try await supabase
                .from("maintenance_parts_used")
                .select()
                .eq("maintenance_id", value: maintenanceId.uuidString)
                .execute()
                .value
            
            partsUsed = response
        } catch {
            errorMessage = "Failed to load parts used: \(error.localizedDescription)"
            showError = true
        }
    }
    
    // MARK: - CRUD Methods
    
    func addPart() async -> Bool {
        guard validateForm() else { return false }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let session = try await supabase.auth.session
            
            struct NewPart: Encodable {
                let partNumber: String
                let partName: String
                let category: String
                let description: String?
                let quantity: Int
                let unitCost: Decimal
                let reorderLevel: Int
                let supplierName: String?
                let supplierContact: String?
                let location: String?
                let notes: String?
                let createdBy: String
                
                enum CodingKeys: String, CodingKey {
                    case partNumber = "part_number"
                    case partName = "part_name"
                    case category, description, quantity
                    case unitCost = "unit_cost"
                    case reorderLevel = "reorder_level"
                    case supplierName = "supplier_name"
                    case supplierContact = "supplier_contact"
                    case location, notes
                    case createdBy = "created_by"
                }
            }
            
            let newPart = NewPart(
                partNumber: partNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                partName: partName.trimmingCharacters(in: .whitespacesAndNewlines),
                category: category.rawValue,
                description: description.isEmpty ? nil : description.trimmingCharacters(in: .whitespacesAndNewlines),
                quantity: Int(quantity) ?? 0,
                unitCost: Decimal(string: unitCost) ?? 0,
                reorderLevel: Int(reorderLevel) ?? 10,
                supplierName: supplierName.isEmpty ? nil : supplierName.trimmingCharacters(in: .whitespacesAndNewlines),
                supplierContact: supplierContact.isEmpty ? nil : supplierContact.trimmingCharacters(in: .whitespacesAndNewlines),
                location: location.isEmpty ? nil : location.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes.isEmpty ? nil : notes.trimmingCharacters(in: .whitespacesAndNewlines),
                createdBy: session.user.id.uuidString
            )
            
            try await supabase
                .from("inventory_parts")
                .insert(newPart)
                .execute()
            
            clearForm()
            await fetchParts()
            return true
        } catch {
            errorMessage = "Failed to add part: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func updatePart(_ part: InventoryPart) async -> Bool {
        guard validateForm() else { return false }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct UpdatePart: Encodable {
                let partNumber: String
                let partName: String
                let category: String
                let description: String?
                let quantity: Int
                let unitCost: Decimal
                let reorderLevel: Int
                let supplierName: String?
                let supplierContact: String?
                let location: String?
                let notes: String?
                
                enum CodingKeys: String, CodingKey {
                    case partNumber = "part_number"
                    case partName = "part_name"
                    case category, description, quantity
                    case unitCost = "unit_cost"
                    case reorderLevel = "reorder_level"
                    case supplierName = "supplier_name"
                    case supplierContact = "supplier_contact"
                    case location, notes
                }
            }
            
            let updatedPart = UpdatePart(
                partNumber: partNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                partName: partName.trimmingCharacters(in: .whitespacesAndNewlines),
                category: category.rawValue,
                description: description.isEmpty ? nil : description.trimmingCharacters(in: .whitespacesAndNewlines),
                quantity: Int(quantity) ?? 0,
                unitCost: Decimal(string: unitCost) ?? 0,
                reorderLevel: Int(reorderLevel) ?? 10,
                supplierName: supplierName.isEmpty ? nil : supplierName.trimmingCharacters(in: .whitespacesAndNewlines),
                supplierContact: supplierContact.isEmpty ? nil : supplierContact.trimmingCharacters(in: .whitespacesAndNewlines),
                location: location.isEmpty ? nil : location.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes.isEmpty ? nil : notes.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            
            try await supabase
                .from("inventory_parts")
                .update(updatedPart)
                .eq("id", value: part.id.uuidString)
                .execute()
            
            clearForm()
            await fetchParts()
            return true
        } catch {
            errorMessage = "Failed to update part: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func deletePart(_ part: InventoryPart) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await supabase
                .from("inventory_parts")
                .delete()
                .eq("id", value: part.id.uuidString)
                .execute()
            
            await fetchParts()
        } catch {
            errorMessage = "Failed to delete part: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func usePartInMaintenance(partId: UUID, maintenanceId: UUID, quantityUsed: Int, notes: String?) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Get current part to get cost
            let part: InventoryPart = try await supabase
                .from("inventory_parts")
                .select()
                .eq("id", value: partId.uuidString)
                .single()
                .execute()
                .value
            
            struct NewPartUsage: Encodable {
                let maintenanceId: String
                let partId: String
                let quantityUsed: Int
                let costAtTime: Decimal
                let notes: String?
                
                enum CodingKeys: String, CodingKey {
                    case maintenanceId = "maintenance_id"
                    case partId = "part_id"
                    case quantityUsed = "quantity_used"
                    case costAtTime = "cost_at_time"
                    case notes
                }
            }
            
            let newUsage = NewPartUsage(
                maintenanceId: maintenanceId.uuidString,
                partId: partId.uuidString,
                quantityUsed: quantityUsed,
                costAtTime: part.unitCost * Decimal(quantityUsed),
                notes: notes
            )
            
            try await supabase
                .from("maintenance_parts_used")
                .insert(newUsage)
                .execute()
            
            await fetchParts()
            return true
        } catch {
            errorMessage = "Failed to use part: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    // MARK: - Helper Methods
    
    func loadPartData(_ part: InventoryPart) {
        partNumber = part.partNumber
        partName = part.partName
        category = part.category
        description = part.description ?? ""
        quantity = String(part.quantity)
        unitCost = String(describing: part.unitCost)
        reorderLevel = String(part.reorderLevel)
        supplierName = part.supplierName ?? ""
        supplierContact = part.supplierContact ?? ""
        location = part.location ?? ""
        notes = part.notes ?? ""
    }
    
    func getLowStockParts() -> [InventoryPart] {
        return parts.filter { $0.isLowStock }
    }
    
    func getTotalInventoryValue() -> Decimal {
        return parts.reduce(0) { $0 + $1.totalValue }
    }
    
    func getPartsByCategory(_ category: PartCategory) -> [InventoryPart] {
        return parts.filter { $0.category == category }
    }
    
    private func validateForm() -> Bool {
        let trimmedPartNumber = partNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPartName = partName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedPartNumber.isEmpty else {
            errorMessage = "Part number is required"
            showError = true
            return false
        }
        
        guard !trimmedPartName.isEmpty else {
            errorMessage = "Part name is required"
            showError = true
            return false
        }
        
        guard let qty = Int(quantity), qty >= 0 else {
            errorMessage = "Please enter a valid quantity"
            showError = true
            return false
        }
        
        guard Decimal(string: unitCost) != nil else {
            errorMessage = "Please enter a valid unit cost"
            showError = true
            return false
        }
        
        guard let reorder = Int(reorderLevel), reorder >= 0 else {
            errorMessage = "Please enter a valid reorder level"
            showError = true
            return false
        }
        
        return true
    }
    
    func clearForm() {
        partNumber = ""
        partName = ""
        category = .other
        description = ""
        quantity = ""
        unitCost = ""
        reorderLevel = ""
        supplierName = ""
        supplierContact = ""
        location = ""
        notes = ""
    }
}
