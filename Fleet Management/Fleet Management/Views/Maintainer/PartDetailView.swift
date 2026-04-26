//
//  PartDetailView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct PartDetailView: View {
    let part: InventoryPart
    @ObservedObject var viewModel: InventoryViewModel
    @State private var showEditSheet = false
    @State private var showDeleteAlert = false
    @State private var showRestockSheet = false
    @State private var restockQuantity = ""
    @Environment(\.dismiss) var dismiss
    
    var categoryIcon: String {
        switch part.category {
        case .engine: return "engine.combustion.fill"
        case .brakes: return "brakesignal"
        case .tires: return "tire" // Custom symbol or use generic
        case .fluids: return "drop.fill"
        case .electrical: return "bolt.fill"
        case .body: return "car.side.fill"
        case .other: return "cube.box.fill"
        default: return "gearshape.fill"
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // MARK: - Header Section
                NativeSectionCard(
                    icon: categoryIcon,
                    color: .purple,
                    title: part.partName,
                    subtitle: part.partNumber
                ) {
                    HStack {
                        Text(part.category.displayName)
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.purple)
                            .clipShape(Capsule())
                        
                        if part.isLowStock {
                            HStack(spacing: 4) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                Text("Low Stock")
                            }
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.red)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.red.opacity(0.1))
                            .clipShape(Capsule())
                        }
                    }
                    .padding(.top, 4)
                }
                
                // MARK: - Inventory Status
                VStack(spacing: 0) {
                    NativeDetailRow(
                        icon: "shippingbox.fill",
                        color: .blue,
                        label: "Quantity in Stock",
                        value: "\(part.quantity)"
                    )
                    Divider().padding(.leading, 44)
                    
                    NativeDetailRow(
                        icon: "arrow.down.circle.fill",
                        color: .orange,
                        label: "Reorder Level",
                        value: "\(part.reorderLevel)"
                    )
                }
                .padding()
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(16)
                
                // MARK: - Financials
                VStack(spacing: 0) {
                    NativeDetailRow(
                        icon: "tag.fill",
                        color: .green,
                        label: "Unit Cost",
                        value: "₹\(part.unitCost.formatted())"
                    )
                    Divider().padding(.leading, 44)
                    
                    NativeDetailRow(
                        icon: "indianrupeesign.circle.fill",
                        color: .indigo,
                        label: "Total Value",
                        value: "₹\(part.totalValue.formatted())"
                    )
                }
                .padding()
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(16)
                
                // MARK: - Additional Details
                if part.supplierName != nil || part.location != nil || part.notes != nil {
                     VStack(alignment: .leading, spacing: 16) {
                        Text("Details")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 4)
                        
                        // Supplier
                        if let supplier = part.supplierName {
                            NativeSectionCard(
                                icon: "building.2.fill",
                                color: .gray,
                                title: "Supplier",
                                subtitle: supplier
                            ) {
                                if let contact = part.supplierContact {
                                    Text(contact)
                                        .font(.subheadline)
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                        
                        // Location
                        if let location = part.location {
                            NativeSectionCard(
                                icon: "location.fill",
                                color: .red,
                                title: "Location",
                                subtitle: location
                            ) { EmptyView() }
                        }
                         
                        // Notes
                        if let notes = part.notes {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Notes", systemImage: "note.text")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(notes)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(16)
                        }
                     }
                }

                // MARK: - Primary Action
                NativeActionButton(
                    title: "Restock Inventory",
                    icon: "plus.circle.fill",
                    color: .green
                ) {
                    showRestockSheet = true
                }
                .padding(.top, 8)
                .accessibilityLabel("Restock Inventory")
                .accessibilityHint("Double tap to restock this part")
                .accessibilityAddTraits(.isButton)
                
            }
            .padding()
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Part Details")
        .navigationBarTitleDisplayMode(.inline)
        .fontDesign(.rounded)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(action: { showEditSheet = true }) {
                        Label("Edit Part", systemImage: "pencil")
                    }
                    Button(role: .destructive, action: { showDeleteAlert = true }) {
                        Label("Delete Part", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("More options")
                .accessibilityHint("Double tap to access edit and delete options")
            }
        }
        .sheet(isPresented: $showEditSheet) {
            NavigationStack {
                AddEditPartView(viewModel: viewModel, part: part)
            }
        }
        .sheet(isPresented: $showRestockSheet) {
            RestockSheet(part: part, viewModel: viewModel, restockQuantity: $restockQuantity)
        }
        .alert("Delete Part", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task {
                    await viewModel.deletePart(part)
                    dismiss()
                }
            }
        } message: {
            Text("Are you sure you want to delete this part? This action cannot be undone.")
        }
    }
}

// MARK: - Restock Sheet
private struct RestockSheet: View {
    let part: InventoryPart
    @ObservedObject var viewModel: InventoryViewModel
    @Binding var restockQuantity: String
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Current Quantity")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(part.quantity)")
                            .fontWeight(.semibold)
                    }
                }
                
                Section("Restock") {
                    TextField("Quantity to Add", text: $restockQuantity)
                        .keyboardType(.numberPad)
                        .accessibilityLabel("Quantity to Add")
                        .accessibilityHint("Enter the quantity to add to current stock")
                    
                    if let qty = Int(restockQuantity), qty > 0 {
                        HStack {
                            Text("New Quantity")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(part.quantity + qty)")
                                .fontWeight(.semibold)
                                .foregroundStyle(.green)
                        }
                    }
                }
                
                Section {
                    Button {
                        Task {
                            guard let qty = Int(restockQuantity), qty > 0 else { return }
                            
                            // Load existing data first to ensure validity
                            viewModel.loadPartData(part)
                            
                            // Update quantity
                            viewModel.quantity = String(part.quantity + qty)
                            
                            let success = await viewModel.updatePart(part)
                            if success {
                                dismiss()
                            }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if viewModel.isLoading {
                                ProgressView()
                            } else {
                                Text("Confirm Restock")
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                            }
                            Spacer()
                        }
                    }
                    .listRowBackground(Color.green)
                    .disabled(viewModel.isLoading || restockQuantity.isEmpty || Int(restockQuantity) == nil || Int(restockQuantity)! <= 0)
                }
            }
            .navigationTitle("Restock Part")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .accessibilityLabel("Cancel")
                    .accessibilityHint("Double tap to cancel restocking")
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        PartDetailView(
            part: InventoryPart(
                id: UUID(),
                partNumber: "BRK-001",
                partName: "Brake Pads",
                category: .brakes,
                description: "High quality brake pads",
                quantity: 15,
                unitCost: 500,
                reorderLevel: 10,
                supplierName: "Auto Parts Inc.",
                supplierContact: "+91 98765 43210",
                location: "Shelf A-12",
                notes: "Compatible with most vehicles",
                createdAt: Date(),
                updatedAt: Date()
            ),
            viewModel: InventoryViewModel.shared
        )
    }
}

#Preview {
    NavigationStack {
        PartDetailView(
            part: InventoryPart(
                id: UUID(),
                partNumber: "BRK-001",
                partName: "Brake Pads",
                category: .brakes,
                description: "High quality brake pads",
                quantity: 15,
                unitCost: 500,
                reorderLevel: 10,
                supplierName: "Auto Parts Inc.",
                supplierContact: "+91 98765 43210",
                location: "Shelf A-12",
                notes: "Compatible with most vehicles",
                createdAt: Date(),
                updatedAt: Date()
            ),
            viewModel: InventoryViewModel.shared
        )
    }
}
