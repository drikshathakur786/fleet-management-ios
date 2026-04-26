//
//  MaintainerInventoryView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct MaintainerInventoryView: View {
    @StateObject private var viewModel = InventoryViewModel.shared
    @State private var searchText = ""
    @State private var selectedCategory: PartCategory?
    @State private var showAddSheet = false
    
    var filteredParts: [InventoryPart] {
        var parts = viewModel.parts
        
        // Filter by category
        if let category = selectedCategory {
            parts = parts.filter { $0.category == category }
        }
        
        // Filter by search
        if !searchText.isEmpty {
            parts = parts.filter { part in
                part.partName.localizedCaseInsensitiveContains(searchText) ||
                part.partNumber.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return parts
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // MARK: - Quick Stats Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    NativeStatTile(
                        title: "Total Parts",
                        value: "\(viewModel.parts.count)",
                        icon: "shippingbox.fill",
                        color: .purple
                    )
                    NativeStatTile(
                        title: "Low Stock",
                        value: "\(viewModel.getLowStockParts().count)",
                        icon: "exclamationmark.triangle.fill",
                        color: .red
                    )
                    NativeStatTile(
                        title: "Value",
                        value: "₹\(viewModel.getTotalInventoryValue().formatted(.number.notation(.compactName)))",
                        icon: "indianrupeesign.circle.fill",
                        color: .green
                    )
                }
                
                // MARK: - Parts List
                if viewModel.isLoading {
                    ProgressView("Loading parts...")
                        .padding(40)
                        .frame(maxWidth: .infinity)
                } else if filteredParts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "shippingbox")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary.opacity(0.5))
                        Text("No parts found")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                        
                        if searchText.isEmpty && selectedCategory == nil {
                             Button("Add Part") { showAddSheet = true }
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                    }
                    .padding(.top, 40)
                    .frame(maxWidth: .infinity)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredParts) { part in
                            NavigationLink(destination: PartDetailView(part: part, viewModel: viewModel)) {
                                NativeInventoryRow(part: part)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .contextMenu {
                                Button {
                                    viewModel.loadPartData(part)
                                    showAddSheet = true
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    Task { await viewModel.deletePart(part) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Inventory")
        .fontDesign(.rounded)
        .searchable(text: $searchText, prompt: "Search parts...")
        .accessibilityLabel("Search parts")
        .accessibilityHint("Enter text to search for parts by name or part number")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Picker("Category", selection: $selectedCategory) {
                        Text("All").tag(nil as PartCategory?)
                        ForEach(PartCategory.allCases, id: \.self) { category in
                            Text(category.displayName).tag(category as PartCategory?)
                        }
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(selectedCategory == nil ? .purple : .white)
                        .background(selectedCategory == nil ? Color.clear : Color.purple)
                        .clipShape(Circle())
                }
                .accessibilityLabel("Filter by category")
                .accessibilityHint("Double tap to filter parts by category. Currently showing \(selectedCategory?.displayName ?? "All")")
            }
            
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(.purple)
                }
                .accessibilityLabel("Add Part")
                .accessibilityHint("Double tap to add a new part to inventory")
            }
        }
        .refreshable {
            await viewModel.fetchParts()
        }
        .task {
            await viewModel.fetchParts()
        }
        .sheet(isPresented: $showAddSheet) {
            NavigationStack {
                AddEditPartView(viewModel: viewModel)
            }
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "An error occurred")
        }
    }
}

// MARK: - Native Stat Tile
private struct NativeStatTile: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.headline)
                    .accessibilityHidden(true)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
                
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.03), radius: 3, x: 0, y: 1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

// MARK: - Native Inventory Row
private struct NativeInventoryRow: View {
    let part: InventoryPart
    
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
    
    var statusColor: Color {
        if part.quantity <= part.reorderLevel { return .red }
        if part.quantity <= part.reorderLevel + 5 { return .orange }
        return .green
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: categoryIcon)
                .font(.system(size: 20))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Color.purple)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            
            VStack(spacing: 4) {
                // Top Row: Name + Price
                HStack {
                    Text(part.partName)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text("₹\(part.unitCost.formatted())")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }
                
                // Bottom Row: Part Number + Stock Badge
                HStack {
                    Text(part.partNumber)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospaced()
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        Text("\(part.quantity) left")
                            .font(.caption2)
                            .fontWeight(.bold)
                        
                        if part.quantity <= part.reorderLevel {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption2)
                        }
                    }
                    .foregroundStyle(statusColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(statusColor.opacity(0.1))
                    .clipShape(Capsule())
                }
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.02), radius: 2, x: 0, y: 1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Part: \(part.partName), part number \(part.partNumber), unit cost ₹\(part.unitCost.formatted()), quantity \(part.quantity) left\(part.quantity <= part.reorderLevel ? ", low stock" : "")")
        .accessibilityHint("Double tap to view part details")
    }
}

#Preview {
    NavigationStack {
        MaintainerInventoryView()
    }
}
