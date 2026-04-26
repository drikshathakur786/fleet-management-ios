//
//  MaintainerComponents.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 11/01/26.
//

import SwiftUI

// MARK: - Maintenance Stat Card
struct MaintenanceStatCard: View {
    let title: String
    let count: Int
    let color: Color
    let icon: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .accessibilityHidden(true)
            
            Text("\(count)")
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(color)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(count)")
    }
}

// MARK: - Vehicle Maintenance Card
struct VehicleMaintenanceCard: View {
    let vehicle: Vehicle
    let nextMaintenanceDate: Date?
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "car.fill")
                        .font(.title2)
                        .foregroundStyle(.purple)
                        .accessibilityHidden(true)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(vehicle.vehicleNumber)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        
                        Text("\(vehicle.make) \(vehicle.model)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                
                if let nextDate = nextMaintenanceDate {
                    HStack {
                        Image(systemName: "calendar")
                            .font(.caption)
                            .accessibilityHidden(true)
                        Text("Next: \(nextDate.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("No maintenance scheduled")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Vehicle \(vehicle.vehicleNumber), \(vehicle.make) \(vehicle.model)\(nextMaintenanceDate != nil ? ", next maintenance \(nextMaintenanceDate!.formatted(date: .abbreviated, time: .omitted))" : ", no maintenance scheduled")")
        .accessibilityHint("Double tap to view vehicle details")
    }
}

// MARK: - Part Card
struct PartCard: View {
    let part: InventoryPart
    let action: () -> Void
    var onEdit: (() -> Void)? = nil
    var onDelete: (() -> Void)? = nil
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: part.category.icon)
                        .font(.title2)
                        .foregroundStyle(.purple)
                        .accessibilityHidden(true)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(part.partName)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        
                        Text(part.partNumber)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    if part.isLowStock {
                        LowStockBadge()
                            .accessibilityLabel("Low Stock")
                    }
                    
                    if onEdit != nil || onDelete != nil {
                        Menu {
                            if let onEdit = onEdit {
                                Button {
                                    onEdit()
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                            }
                            if let onDelete = onDelete {
                                Button(role: .destructive) {
                                    onDelete()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                                .padding(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                
                Divider()
                    .accessibilityHidden(true)
                
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Quantity")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("\(part.quantity)")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(part.isLowStock ? .red : .primary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Unit Cost")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("₹\(part.unitCost.formatted())")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                }
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Part: \(part.partName), part number \(part.partNumber), quantity \(part.quantity)\(part.isLowStock ? ", low stock" : ""), unit cost ₹\(part.unitCost.formatted())")
        .accessibilityHint("Double tap to view part details")
    }
}

// MARK: - Low Stock Badge
struct LowStockBadge: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.caption2)
            Text("Low Stock")
                .font(.caption2)
                .fontWeight(.semibold)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.red)
        .cornerRadius(6)
    }
}

// MARK: - Maintenance Action Button
struct MaintenanceActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .accessibilityHidden(true)
                Text(title)
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .padding()
            .frame(maxWidth: .infinity)
            .background(color)
            .cornerRadius(12)
        }
        .accessibilityLabel(title)
        .accessibilityHint("Double tap to \(title.lowercased())")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Category Pill
struct CategoryPill: View {
    let category: PartCategory
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: category.icon)
                    .font(.caption)
                    .accessibilityHidden(true)
                Text(category.displayName)
                    .font(.subheadline)
            }
            .fontWeight(isSelected ? .semibold : .regular)
            .foregroundStyle(isSelected ? .white : .purple)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? Color.purple : Color.purple.opacity(0.1))
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.purple.opacity(isSelected ? 0 : 0.3), lineWidth: 1)
            )
        }
        .accessibilityLabel(category.displayName)
        .accessibilityHint(isSelected ? "Selected category. Double tap to deselect" : "Double tap to filter by \(category.displayName)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Maintenance Record Row
struct MaintenanceRecordRow: View {
    let record: MaintenanceRecord
    let vehicle: Vehicle?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(record.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    
                    if let vehicle = vehicle {
                        Text("\(vehicle.vehicleNumber) - \(vehicle.make) \(vehicle.model)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Spacer()
                
                MaintenanceStatusBadge(status: record.status)
            }
            
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.caption)
                        .accessibilityHidden(true)
                    Text(record.scheduledDate.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
                
                Spacer()
                
                if let cost = record.cost {
                    Text("₹\(cost.formatted())")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.purple)
                }
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Maintenance: \(record.title)\(vehicle != nil ? ", vehicle \(vehicle!.vehicleNumber) \(vehicle!.make) \(vehicle!.model)" : ""), scheduled \(record.scheduledDate.formatted(date: .abbreviated, time: .omitted)), status \(record.status.displayName)\(record.cost != nil ? ", cost ₹\(record.cost!.formatted())" : "")")
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        MaintenanceStatCard(title: "Pending", count: 5, color: .blue, icon: "clock.fill")
        
        LowStockBadge()
        
        CategoryPill(category: .engine, isSelected: true, action: {})
        CategoryPill(category: .brakes, isSelected: false, action: {})
    }
    .padding()
}
