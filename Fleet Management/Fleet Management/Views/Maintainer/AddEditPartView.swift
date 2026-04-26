//
//  AddEditPartView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct AddEditPartView: View {
    @ObservedObject var viewModel: InventoryViewModel
    var part: InventoryPart?
    @Environment(\.dismiss) var dismiss
    
    var isEditing: Bool {
        part != nil
    }
    
    var body: some View {
        Form {
            Section("Basic Information") {
                TextField("Part Number *", text: $viewModel.partNumber)
                    .textInputAutocapitalization(.characters)
                    .accessibilityLabel("Part Number")
                    .accessibilityHint("Required field. Enter the part number")
                
                TextField("Part Name *", text: $viewModel.partName)
                    .textInputAutocapitalization(.words)
                    .accessibilityLabel("Part Name")
                    .accessibilityHint("Required field. Enter the part name")
                
                Picker("Category", selection: $viewModel.category) {
                    ForEach(PartCategory.allCases, id: \.self) { category in
                        HStack {
                            Image(systemName: category.icon)
                                .accessibilityHidden(true)
                            Text(category.displayName)
                        }
                        .tag(category)
                    }
                }
                .accessibilityLabel("Category")
                .accessibilityHint("Select the part category")
            }
            
            Section("Description") {
                TextEditor(text: $viewModel.description)
                    .frame(minHeight: 80)
                    .accessibilityLabel("Description")
                    .accessibilityHint("Optional. Enter a description of the part")
            }
            
            Section("Inventory") {
                TextField("Quantity *", text: $viewModel.quantity)
                    .keyboardType(.numberPad)
                    .accessibilityLabel("Quantity")
                    .accessibilityHint("Required field. Enter the quantity in stock")
                
                TextField("Unit Cost *", text: $viewModel.unitCost)
                    .keyboardType(.decimalPad)
                    .accessibilityLabel("Unit Cost")
                    .accessibilityHint("Required field. Enter the unit cost")
                
                TextField("Reorder Level *", text: $viewModel.reorderLevel)
                    .keyboardType(.numberPad)
                    .accessibilityLabel("Reorder Level")
                    .accessibilityHint("Required field. Enter the reorder level threshold")
                
                if let qty = Int(viewModel.quantity), let cost = Decimal(string: viewModel.unitCost) {
                    HStack {
                        Text("Total Value")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("₹\((cost * Decimal(qty)).formatted())")
                            .fontWeight(.semibold)
                            .foregroundStyle(.purple)
                    }
                }
            }
            
            Section("Supplier Information") {
                TextField("Supplier Name", text: $viewModel.supplierName)
                    .textInputAutocapitalization(.words)
                    .accessibilityLabel("Supplier Name")
                    .accessibilityHint("Optional. Enter the supplier name")
                
                TextField("Supplier Contact", text: $viewModel.supplierContact)
                    .keyboardType(.phonePad)
                    .accessibilityLabel("Supplier Contact")
                    .accessibilityHint("Optional. Enter the supplier contact information")
            }
            
            Section("Storage") {
                TextField("Location", text: $viewModel.location)
                    .textInputAutocapitalization(.words)
                    .accessibilityLabel("Location")
                    .accessibilityHint("Optional. Enter the storage location")
            }
            
            Section("Additional Notes") {
                TextEditor(text: $viewModel.notes)
                    .frame(minHeight: 80)
                    .accessibilityLabel("Additional Notes")
                    .accessibilityHint("Optional. Enter any additional notes")
            }
            
            Section {
                Button {
                    Task {
                        let success: Bool
                        if let part = part {
                            success = await viewModel.updatePart(part)
                        } else {
                            success = await viewModel.addPart()
                        }
                        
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
                            Text(isEditing ? "Update Part" : "Add Part")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(viewModel.isLoading)
                .accessibilityLabel(viewModel.isLoading ? "\(isEditing ? "Updating" : "Adding") part, please wait" : isEditing ? "Update Part" : "Add Part")
                .accessibilityHint(isEditing ? "Double tap to update the part" : "Double tap to add the part")
            }
        }
        .navigationTitle(isEditing ? "Edit Part" : "Add Part")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    viewModel.clearForm()
                    dismiss()
                }
                .accessibilityLabel("Cancel")
                .accessibilityHint("Double tap to cancel")
            }
        }
        .onAppear {
            if let part = part {
                viewModel.loadPartData(part)
            }
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "An error occurred")
        }
    }
}

#Preview {
    NavigationStack {
        AddEditPartView(viewModel: InventoryViewModel.shared)
    }
}
