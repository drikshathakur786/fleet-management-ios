//
//  MaintenanceDetailView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI
import Supabase

struct MaintenanceDetailView: View {
    let record: MaintenanceRecord
    @ObservedObject var viewModel: MaintenanceViewModel
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var inventoryViewModel = InventoryViewModel.shared
    @StateObject private var authViewModel = AuthViewModel.shared
    
    // UI States
    @State private var showEditSheet = false
    @State private var showDeleteAlert = false
    @State private var showCompleteSheet = false
    @State private var showAddPartSheet = false
    @State private var finalCost = ""
    @State private var maintainerName: String?
    @State private var isAssigning = false
    @Environment(\.dismiss) var dismiss
    
    // Computed Properties
    var vehicle: Vehicle? {
        vehicleViewModel.vehicles.first { $0.id == record.vehicleId }
    }
    
    var partsUsed: [MaintenancePartUsage] {
        viewModel.maintenancePartsUsage[record.id] ?? []
    }
    
    var totalPartsCost: Decimal {
        partsUsed.reduce(Decimal(0)) { $0 + $1.totalCost }
    }
    
    var totalMaintenanceCost: Decimal {
        let laborCost = record.cost ?? 0
        return laborCost + totalPartsCost
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // MARK: - Header Section
                // Compact header with Icon, Title, and Status
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: record.maintenanceType.icon)
                            .font(.system(size: 24))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(record.maintenanceType.color)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .accessibilityHidden(true)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(record.title)
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundStyle(.primary)
                            
                            HStack(spacing: 6) {
                                DetailStatusBadge(status: record.status)
                                
                                // Severity Badge (Parsed)
                                if let desc = record.description {
                                    if desc.contains("Severity Level: Critical") {
                                        SeverityBadge(level: "Critical", color: .purple)
                                    } else if desc.contains("Severity Level: High") {
                                        SeverityBadge(level: "High", color: .red)
                                    } else if desc.contains("Severity Level: Medium") {
                                        SeverityBadge(level: "Medium", color: .orange)
                                    } else if desc.contains("Severity Level: Low") {
                                        SeverityBadge(level: "Low", color: .blue)
                                    }
                                }
                            }
                        }
                        
                        Spacer()
                    }
                    
                    // Safety Issue Highlight
                    if let desc = record.description, desc.contains("SAFETY ISSUE") {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.title3)
                                .foregroundStyle(.red)
                                .accessibilityHidden(true)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Safety Warning")
                                    .font(.headline) // Slightly bigger than caption
                                    .foregroundStyle(.red)
                                
                                Text("This vehicle has a reported safety issue. Do not operate until resolved.")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary.opacity(0.8)) // Softer text
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                        }
                        .padding()
                        .background(Color.red.opacity(0.1)) // Pastel Red
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(Color.red.opacity(0.2), lineWidth: 1) // Subtle border
                        )
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Safety Warning: This vehicle has a reported safety issue. Do not operate until resolved.")
                    }
                    
                    if let description = record.description {
                        // Filter out the raw parsed lines so they don't look redundant
                        let cleanDesc = description
                            .replacingOccurrences(of: "⚠️ SAFETY ISSUE: This vehicle should not be operated until repairs are completed.", with: "")
                            .replacingOccurrences(of: "Severity Level: Low", with: "")
                            .replacingOccurrences(of: "Severity Level: Medium", with: "")
                            .replacingOccurrences(of: "Severity Level: High", with: "")
                            .replacingOccurrences(of: "Severity Level: Critical", with: "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        
                        if !cleanDesc.isEmpty {
                            Text(cleanDesc)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .padding(.top, 4)
                        }
                    }
                }
                .padding()
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(16)
                
                // MARK: - Vehicle Card
                // "Icon on left, Label next to it, Content below"
                if let vehicle = vehicle {
                    NativeSectionCard(
                        icon: "car.fill",
                        color: .blue,
                        title: "Vehicle",
                        subtitle: vehicle.vehicleNumber
                    ) {
                        Text("\(vehicle.make) \(vehicle.model) (\(vehicle.year))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                
                // MARK: - Details Grid
                VStack(spacing: 0) {
                    NativeDetailRow(icon: "calendar", color: .purple, label: "Scheduled", value: record.scheduledDate.formatted(date: .long, time: .shortened))
                    Divider().padding(.leading, 44)
                    
                    if let completedDate = record.completedDate {
                        NativeDetailRow(icon: "checkmark.circle", color: .green, label: "Completed", value: completedDate.formatted(date: .long, time: .shortened))
                        Divider().padding(.leading, 44)
                    }
                    
                    NativeDetailRow(icon: "indianrupeesign.circle", color: .orange, label: "Total Cost", value: "₹\(totalMaintenanceCost.formatted())")
                }
                .padding()
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(16)
                
                // MARK: - Reporter / Maintainer
                HStack(spacing: 12) {
                    // Reporter
                    NativeSmallCard(
                        icon: "person.circle.fill",
                        color: .gray,
                        label: "Reporter",
                        value: record.reporterRole?.capitalized ?? "System"
                    )
                    
                    // Maintenance Personal
                    NativeSmallCard(
                        icon: "wrench.fill",
                        color: .indigo,
                        label: "Maintenance Personal",
                        value: maintainerName ?? "Unassigned"
                    )
                }
                
                // MARK: - Parts Section
                if !partsUsed.isEmpty || record.status == .inProgress {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Parts", systemImage: "gearshape.2.fill")
                                .font(.headline)
                            Spacer()
                            if record.status == .inProgress {
                                Button("Add") { showAddPartSheet = true }
                                    .font(.subheadline)
                            }
                        }
                        
                        if partsUsed.isEmpty {
                            Text("No parts used")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding()
                        } else {
                            ForEach(partsUsed) { part in
                                HStack {
                                    Text(part.quantityUsed.description + "x")
                                        .foregroundStyle(.secondary)
                                        .font(.caption)
                                        .frame(minWidth: 24, alignment: .leading)
                                    
                                    if let p = inventoryViewModel.parts.first(where: { $0.id == part.partId }) {
                                        Text(p.partName).font(.subheadline)
                                    } else {
                                        Text("Part").font(.subheadline)
                                    }
                                    
                                    Spacer()
                                    
                                    Text("₹\(part.totalCost.formatted())")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 4)
                                Divider()
                            }
                        }
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(16)
                }
                
                // MARK: - Actions
                VStack(spacing: 12) {
                    if record.status == .scheduled {
                        NativeActionButton(title: "Start Maintenance", icon: "play.fill", color: .blue) {
                            Task {
                                await viewModel.startMaintenance(record)
                                dismiss()
                            }
                        }
                    } else if record.status == .inProgress {
                        NativeActionButton(title: "Complete Job", icon: "checkmark.circle.fill", color: .green) {
                            showCompleteSheet = true
                        }
                    }
                    
                    if authViewModel.userRole == .maintainer && record.maintainerId == nil {
                         NativeActionButton(title: "Assign to Me", icon: "hand.raised.fill", color: .purple) {
                            Task { await assignToSelf() }
                        }
                    }
                }
                .padding(.top, 8)
            }
            .padding()
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(action: { showEditSheet = true }) { Label("Edit", systemImage: "pencil") }
                    Button(role: .destructive, action: { showDeleteAlert = true }) { Label("Delete", systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("More options")
                .accessibilityHint("Double tap to access edit and delete options")
            }
        }
        .task {
            await vehicleViewModel.fetchVehicles()
            await inventoryViewModel.fetchParts()
            await viewModel.fetchPartsUsedForMaintenance(record.id)
            await fetchMaintainerName()
        }
        .sheet(isPresented: $showEditSheet) {
            NavigationStack { EditMaintenanceView(record: record) }
        }
        .sheet(isPresented: $showCompleteSheet) {
            CompleteMaintenanceSheet(record: record, viewModel: viewModel, finalCost: $finalCost, dismiss: dismiss)
        }
        .sheet(isPresented: $showAddPartSheet) {
            AddPartUsageSheet(record: record, viewModel: viewModel, inventoryViewModel: inventoryViewModel)
        }
        .alert("Delete", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                Task {
                    await viewModel.deleteMaintenance(record)
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Delete this record permanently?")
        }
    }
    
    // MARK: - Helpers
    private func fetchMaintainerName() async {
        guard let maintainerId = record.maintainerId else { return }
        if let maintainer = viewModel.maintainers.first(where: { $0.id == maintainerId.uuidString }) {
            maintainerName = maintainer.fullName ?? maintainer.email
        } else {
            maintainerName = "Unknown"
        }
    }
    
    private func assignToSelf() async {
        isAssigning = true
        defer { isAssigning = false }
        guard let session = try? await authViewModel.supabase.auth.session else { return }
        if await viewModel.assignMaintainer(record, maintainerId: session.user.id) {
            maintainerName = session.user.email
        }
    }
}

// MARK: - Components

struct NativeSectionCard<Content: View>: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String?
    let content: Content
    
    init(icon: String, color: Color, title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.icon = icon
        self.color = color
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.1))
                .clipShape(Circle())
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer()
                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(.secondary)
                    }
                }
                
                content
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title)\(subtitle != nil ? ": \(subtitle!)" : "")")
    }
}

struct NativeDetailRow: View {
    let icon: String
    let color: Color
    let label: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.title3)
                .frame(width: 24)
                .accessibilityHidden(true)
            
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

struct NativeSmallCard: View {
    let icon: String
    let color: Color
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .accessibilityHidden(true)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline)
                    .lineLimit(1)
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

struct NativeActionButton: View {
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
            }
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(color)
            .cornerRadius(14)
            .shadow(color: color.opacity(0.3), radius: 5, x: 0, y: 3)
        }
        .accessibilityLabel(title)
        .accessibilityHint("Double tap to \(title.lowercased())")
        .accessibilityAddTraits(.isButton)
    }
}

struct DetailStatusBadge: View {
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
            .font(.caption)
            .fontWeight(.bold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.1))
            .foregroundStyle(color)
            .clipShape(Capsule())
            .accessibilityLabel("Maintenance status: \(status.displayName)")
    }
}

struct SeverityBadge: View {
    let level: String
    let color: Color
    
    var icon: String {
        switch level {
        case "Critical": return "exclamationmark.octagon.fill"
        case "High": return "exclamationmark.triangle.fill"
        case "Medium": return "exclamationmark.triangle"
        case "Low": return "exclamationmark.circle"
        default: return "exclamationmark.circle"
        }
    }
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text("\(level) Severity")
        }
        .font(.caption2)
        .fontWeight(.bold)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.15))
        .foregroundStyle(color)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .strokeBorder(color.opacity(0.3), lineWidth: 1)
        )
    }
}

// Reuse existing sheet components from previous file if possible, 
// or define minimal placeholders if they were private.
// For brevity, assuming shared components or redefining essential ones locally.
// (I will include the private sub-structs from the original file to ensure compilation)

// MARK: - Legacy Components Redefined for Compilation
private struct CompleteMaintenanceSheet: View {
    let record: MaintenanceRecord
    @ObservedObject var viewModel: MaintenanceViewModel
    @Binding var finalCost: String
    let dismiss: DismissAction
    @Environment(\.dismiss) var dismissSheet
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Final Cost") {
                    TextField("Amount", text: $finalCost).keyboardType(.decimalPad)
                        .accessibilityLabel("Final Cost")
                        .accessibilityHint("Enter the final cost for this maintenance")
                }
                Button("Complete Job") {
                    Task {
                        let cost = Decimal(string: finalCost)
                        if await viewModel.completeMaintenance(record, finalCost: cost) {
                            dismissSheet(); dismiss()
                        }
                    }
                }
                .accessibilityLabel("Complete Job")
                .accessibilityHint("Double tap to complete this maintenance job")
            }
            .navigationTitle("Complete")
            .toolbar{ ToolbarItem(placement: .cancellationAction){ Button("Cancel"){ dismissSheet() } } }
        }
    }
}

private struct AddPartUsageSheet: View {
    let record: MaintenanceRecord
    @ObservedObject var viewModel: MaintenanceViewModel
    @ObservedObject var inventoryViewModel: InventoryViewModel
    @Environment(\.dismiss) var dismiss
    @State private var selectedPartId: UUID?
    @State private var quantityUsed = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Picker("Part", selection: $selectedPartId) {
                    Text("Select Part").tag(nil as UUID?)
                    ForEach(inventoryViewModel.parts) { part in
                        Text(part.partName).tag(part.id as UUID?)
                    }
                }
                .accessibilityLabel("Part")
                .accessibilityHint("Select a part to add")
                TextField("Quantity", text: $quantityUsed).keyboardType(.numberPad)
                    .accessibilityLabel("Quantity")
                    .accessibilityHint("Enter the quantity used")
                Button("Add") {
                    Task {
                        guard let pId = selectedPartId, let qty = Int(quantityUsed), let part = inventoryViewModel.parts.first(where: {$0.id == pId}) else { return }
                        if await viewModel.addPartUsage(maintenanceId: record.id, partId: pId, quantityUsed: qty, costAtTime: part.unitCost, notes: nil) {
                            dismiss()
                        }
                    }
                }
                .accessibilityLabel("Add Part")
                .accessibilityHint("Double tap to add this part to maintenance")
            }
            .navigationTitle("Add Part")
        }
    }
}

#Preview {
    NavigationStack {
        MaintenanceDetailView(
            record: MaintenanceRecord(id: UUID(), vehicleId: UUID(), maintainerId: nil, maintenanceType: .routine, status: .scheduled, title: "Service", description: "Desc", scheduledDate: Date(), completedDate: nil, cost: 500, mileageAtMaintenance: nil, nextMaintenanceDate: nil, notes: nil, createdAt: Date(), updatedAt: Date()),
            viewModel: MaintenanceViewModel.shared
        )
    }
}
