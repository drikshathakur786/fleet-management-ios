//
//  MaintenanceCostAnalyticsView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import SwiftUI

struct MaintenanceCostAnalyticsView: View {
    @StateObject private var viewModel = MaintenanceViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    
    var totalCost: Decimal {
        viewModel.getTotalMaintenanceCost()
    }
    
    var averageCost: Decimal {
        viewModel.getAverageCostPerMaintenance()
    }
    
    var costsByType: [(MaintenanceType, Decimal)] {
        viewModel.getMaintenanceCostsByType()
    }
    
    var vehicleCosts: [(Vehicle, Decimal)] {
        vehicleViewModel.vehicles.compactMap { vehicle in
            let cost = viewModel.getTotalCostForVehicle(vehicle.id)
            return cost > 0 ? (vehicle, cost) : nil
        }.sorted { $0.1 > $1.1 }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Total Cost Overview
                VStack(spacing: 16) {
                    Text("Cost Overview")
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHeading(.h2)
                    
                    HStack(spacing: 16) {
                        CostStatCard(
                            title: "Total Spent",
                            value: "₹\(totalCost.formatted(.number.precision(.fractionLength(0))))",
                            icon: "indianrupeesign.circle.fill",
                            color: .purple
                        )
                        
                        CostStatCard(
                            title: "Average Cost",
                            value: "₹\(averageCost.formatted(.number.precision(.fractionLength(0))))",
                            icon: "chart.bar.fill",
                            color: .blue
                        )
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                
                // Cost by Maintenance Type
                if !costsByType.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Cost by Maintenance Type")
                            .font(.headline)
                            .accessibilityHeading(.h2)
                        
                        ForEach(costsByType, id: \.0) { type, cost in
                            MaintenanceTypeCostRow(
                                type: type,
                                cost: cost,
                                percentage: totalCost > 0 ? (cost / totalCost * 100) : 0
                            )
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                }
                
                // Cost by Vehicle
                if !vehicleCosts.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Cost by Vehicle")
                            .font(.headline)
                            .accessibilityHeading(.h2)
                        
                        ForEach(vehicleCosts, id: \.0.id) { vehicle, cost in
                            NavigationLink {
                                VehicleMaintenanceHistoryView(vehicle: vehicle)
                            } label: {
                                VehicleCostRow(vehicle: vehicle, cost: cost)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                }
            }
            .padding()
        }
        .navigationTitle("Cost Analytics")
        .navigationBarTitleDisplayMode(.large)
        .task {
            await viewModel.fetchMaintenanceRecords()
            await vehicleViewModel.fetchVehicles()
        }
        .refreshable {
            await viewModel.fetchMaintenanceRecords()
            await vehicleViewModel.fetchVehicles()
        }
    }
}

// MARK: - Cost Stat Card
struct CostStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .accessibilityHidden(true)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

// MARK: - Maintenance Type Cost Row
struct MaintenanceTypeCostRow: View {
    let type: MaintenanceType
    let cost: Decimal
    let percentage: Decimal
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: type.icon)
                        .foregroundStyle(type.color)
                        .accessibilityHidden(true)
                    Text(type.displayName)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("₹\(cost.formatted(.number.precision(.fractionLength(0))))")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("\(percentage.formatted(.number.precision(.fractionLength(1))))%")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 6)
                        .cornerRadius(3)
                    
                    Rectangle()
                        .fill(type.color)
                        .frame(width: geometry.size.width * CGFloat(Double(truncating: min(percentage / 100, 1) as NSDecimalNumber)), height: 6)
                        .cornerRadius(3)
                }
            }
            .frame(height: 6)
            .accessibilityLabel("Progress: \(percentage.formatted(.number.precision(.fractionLength(1)))) percent")
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(type.displayName): ₹\(cost.formatted(.number.precision(.fractionLength(0)))), \(percentage.formatted(.number.precision(.fractionLength(1)))) percent of total")
    }
}

// MARK: - Vehicle Cost Row
struct VehicleCostRow: View {
    let vehicle: Vehicle
    let cost: Decimal
    
    var body: some View {
        HStack {
            Image(systemName: "car.fill")
                .font(.title3)
                .foregroundStyle(.purple)
                .frame(width: 40, height: 40)
                .background(Color.purple.opacity(0.1))
                .cornerRadius(8)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(vehicle.vehicleNumber)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                
                Text("\(vehicle.make) \(vehicle.model)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Text("₹\(cost.formatted(.number.precision(.fractionLength(0))))")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.purple)
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Vehicle \(vehicle.vehicleNumber), \(vehicle.make) \(vehicle.model), total cost ₹\(cost.formatted(.number.precision(.fractionLength(0)))))")
        .accessibilityHint("Double tap to view vehicle maintenance history")
    }
}

#Preview {
    NavigationStack {
        MaintenanceCostAnalyticsView()
    }
}
