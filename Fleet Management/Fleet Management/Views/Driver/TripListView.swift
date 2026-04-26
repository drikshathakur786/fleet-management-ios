//
//  TripListView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct TripListView: View {
    @StateObject private var viewModel = TripViewModel.shared
    @State private var showingTripDetail: Trip?
    
    private var filteredTrips: [Trip] {
        var trips: [Trip]
        
        switch viewModel.filterSegment {
        case 0: // Today
            trips = viewModel.filterTrips(today: true)
        case 1: // This Week
            trips = viewModel.filterTrips(thisWeek: true)
        default: // All
            trips = viewModel.trips
        }
        
        if let status = viewModel.filterStatus {
            trips = trips.filter { $0.status == status }
        }
        
        if !viewModel.searchText.isEmpty {
            trips = trips.filter {
                $0.tripNumber.localizedCaseInsensitiveContains(viewModel.searchText) ||
                $0.startLocation.localizedCaseInsensitiveContains(viewModel.searchText) ||
                $0.endLocation.localizedCaseInsensitiveContains(viewModel.searchText) ||
                ($0.purpose?.localizedCaseInsensitiveContains(viewModel.searchText) ?? false)
            }
        }
        
        return trips
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Segmented Control
            Picker("Time Range", selection: $viewModel.filterSegment) {
                Text("Today").tag(0)
                Text("This Week").tag(1)
                Text("All").tag(2)
            }
            .pickerStyle(.segmented)
            .padding()
            .accessibilityLabel("Time Range")
            .accessibilityHint("Select time range filter: Today, This Week, or All")
            
            // Trip List
            ScrollView {
                LazyVStack(spacing: 12) {
                    if viewModel.isLoading {
                        ProgressView("Loading trips...")
                            .frame(maxWidth: .infinity)
                            .padding(40)
                    } else if filteredTrips.isEmpty {
                        EmptyTripsView(
                            hasFilters: viewModel.filterStatus != nil || !viewModel.searchText.isEmpty
                        )
                    } else {
                        ForEach(filteredTrips) { trip in
                            TripCard(trip: trip) {
                                showingTripDetail = trip
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
        }
        .navigationTitle("My Trips")
        .searchable(text: $viewModel.searchText, prompt: "Search trips...")
        .accessibilityLabel("Search trips")
        .accessibilityHint("Enter text to search for trips by trip number, location, or purpose")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Menu {
                    Button(action: {
                        viewModel.filterStatus = nil
                    }) {
                        HStack {
                            Text("All")
                            if viewModel.filterStatus == nil {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                    
                    ForEach(TripStatus.allCases, id: \.self) { status in
                        Button(action: {
                            viewModel.filterStatus = status
                        }) {
                            HStack {
                                Text(status.displayName)
                                if viewModel.filterStatus == status {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                        if let status = viewModel.filterStatus {
                            Text(status.displayName)
                        }
                    }
                }
                .accessibilityLabel("Filter trips")
                .accessibilityHint("Double tap to filter trips by status. Currently showing \(viewModel.filterStatus?.displayName ?? "All")")
            }
        }
        .toolbarTitleDisplayMode(.large)
        .task {
            await viewModel.fetchMyTrips()
        }
        .refreshable {
            await viewModel.fetchMyTrips()
        }
        .sheet(item: $showingTripDetail, onDismiss: {
            Task {
                await viewModel.fetchMyTrips()
            }
        }) { trip in
            TripDetailView(trip: trip)
        }
    }
}

// MARK: - Filter Chip
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .medium)
                .foregroundColor(isSelected ? .white : .purple)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.purple : Color.purple.opacity(0.1))
                .cornerRadius(20)
        }
    }
}

// MARK: - Trip Card
struct TripCard: View {
    let trip: Trip
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                // Header
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(formatDate(trip.scheduledStart))
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        Text("Trip #\(trip.tripNumber.suffix(6))")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(4)
                    }
                    
                    Spacer()
                    
                    // Status Badge
                    Text(trip.status.displayName)
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(statusColor(for: trip.status))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(statusColor(for: trip.status).opacity(0.1))
                        .clipShape(Capsule())
                }
                .padding(.bottom, 16)
                
                // Route Visualization
                HStack(alignment: .top, spacing: 12) {
                    // Timeline Line
                    VStack(spacing: 0) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 10, height: 10)
                            .background(
                                Circle()
                                    .fill(Color.green.opacity(0.2))
                                    .frame(width: 18, height: 18)
                            )
                        
                        Rectangle()
                            .fill(LinearGradient(colors: [.green, .red], startPoint: .top, endPoint: .bottom))
                            .frame(width: 2)
                            .frame(minHeight: 30)
                        
                        Circle()
                            .fill(Color.red)
                            .frame(width: 10, height: 10)
                            .background(
                                Circle()
                                    .fill(Color.red.opacity(0.2))
                                    .frame(width: 18, height: 18)
                            )
                    }
                    .padding(.vertical, 4)
                    .accessibilityHidden(true)
                    
                    // Locations
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Start Location")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .textCase(.uppercase)
                            Text(trip.startLocation)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Destination")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .textCase(.uppercase)
                            Text(trip.endLocation)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 16)
                
                Divider()
                    .padding(.bottom, 12)
                
                // Footer Info
                HStack {
                    if let distance = trip.distanceKm {
                        HStack(spacing: 4) {
                            Image(systemName: "location.fill")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(distance) km")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    if let purpose = trip.purpose, !purpose.isEmpty {
                        Text(purpose)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.05))
                            .cornerRadius(4)
                    }
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.gray.opacity(0.5))
                        .padding(.leading, 4)
                        .accessibilityHidden(true)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
                    .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.primary.opacity(0.03), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Trip \(trip.tripNumber), scheduled \(formatDate(trip.scheduledStart)), status \(trip.status.displayName), from \(trip.startLocation) to \(trip.endLocation)\(trip.distanceKm != nil ? ", distance \(trip.distanceKm!) kilometers" : "")\(trip.purpose != nil && !trip.purpose!.isEmpty ? ", purpose \(trip.purpose!)" : "")")
        .accessibilityHint("Double tap to view trip details")
    }
    
    private func statusColor(for status: TripStatus) -> Color {
        switch status {
        case .scheduled: return .orange
        case .inProgress: return .blue
        case .completed: return .green
        case .cancelled: return .red
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    

}

// MARK: - Empty State
struct EmptyTripsView: View {
    let hasFilters: Bool
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: hasFilters ? "line.3.horizontal.decrease.circle" : "map")
                .font(.system(size: 60))
                .foregroundStyle(.purple.opacity(0.3))
            
            Text(hasFilters ? "No trips found" : "No trips yet")
                .font(.headline)
                .foregroundStyle(.secondary)
            
            Text(hasFilters ? "Try adjusting your filters" : "Your assigned trips will appear here")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }
}

#Preview {
    NavigationView {
        TripListView()
    }
}
