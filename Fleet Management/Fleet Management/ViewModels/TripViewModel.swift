//
//  TripViewModel.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import Foundation
import Supabase
import Combine
import MapKit
import CoreLocation

enum TripStatus: String, Codable, CaseIterable {
    case scheduled = "scheduled"
    case inProgress = "in_progress"
    case completed = "completed"
    case cancelled = "cancelled"
    
    var displayName: String {
        switch self {
        case .scheduled: return "Scheduled"
        case .inProgress: return "In Progress"
        case .completed: return "Completed"
        case .cancelled: return "Cancelled"
        }
    }
    
    var color: String {
        switch self {
        case .scheduled: return "orange"
        case .inProgress: return "blue"
        case .completed: return "green"
        case .cancelled: return "red"
        }
    }
}

struct Trip: Codable, Identifiable {
    let id: UUID
    let vehicleId: UUID
    let driverId: UUID
    let tripNumber: String
    var status: TripStatus
    var startLocation: String
    var endLocation: String
    var startTime: Date?
    var endTime: Date?
    var scheduledStart: Date
    var startLat: Double?
    var startLng: Double?
    var endLat: Double?
    var endLng: Double?
    var distanceKm: Decimal?
    var purpose: String?
    var notes: String?
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case vehicleId = "vehicle_id"
        case driverId = "driver_id"
        case tripNumber = "trip_number"
        case status
        case startLocation = "start_location"
        case endLocation = "end_location"
        case startTime = "start_time"
        case endTime = "end_time"
        case scheduledStart = "scheduled_start"
        case startLat = "start_lat"
        case startLng = "start_lng"
        case endLat = "end_lat"
        case endLng = "end_lng"
        case distanceKm = "distance_km"
        case purpose, notes
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
    
    var duration: TimeInterval? {
        guard let start = startTime, let end = endTime else { return nil }
        return end.timeIntervalSince(start)
    }
    
    var isActive: Bool {
        return status == .inProgress
    }
    
    var isUpcoming: Bool {
        return status == .scheduled && scheduledStart > Date()
    }
    
    var isToday: Bool {
        return Calendar.current.isDateInToday(scheduledStart)
    }
    
    var startCoordinate: CLLocationCoordinate2D? {
        guard let lat = startLat, let lng = startLng else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }
    
    var endCoordinate: CLLocationCoordinate2D? {
        guard let lat = endLat, let lng = endLng else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }
}

struct TripWithDetails: Codable, Identifiable {
    let trip: Trip
    let vehicle: Vehicle?
    let driverName: String?
    
    var id: UUID { trip.id }
}

@MainActor
final class TripViewModel: ObservableObject {
    static let shared = TripViewModel()

    @Published var trips: [Trip] = []
    @Published var currentTrip: Trip?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    // Geofencing
    private let geofenceViewModel = GeofenceViewModel.shared
    
    // Form fields for trip creation/editing
    @Published var selectedDriverId: UUID?
    @Published var selectedVehicleId: UUID?
    @Published var startLocation = ""
    @Published var endLocation = ""
    @Published var scheduledStart = Date()
    @Published var startCoordinate: CLLocationCoordinate2D? {
        didSet {
            // Recalculate if both coordinates are set
            if startCoordinate != nil && endCoordinate != nil {
                calculateRoute()
            }
        }
    }
    @Published var endCoordinate: CLLocationCoordinate2D? {
        didSet {
            // Recalculate if both coordinates are set
            if startCoordinate != nil && endCoordinate != nil {
                calculateRoute()
            }
        }
    }
    @Published var estimatedDistance = ""
    @Published var purpose = ""
    @Published var notes = ""
    
    // For trip completion
    @Published var actualDistance = ""
    @Published var completionNotes = ""
    
    private let supabase: SupabaseClient
    
    private init(supabase: SupabaseClient = AuthViewModel.shared.supabase) {
        self.supabase = supabase
    }
    
    // MARK: - Filter State
    @Published var filterSegment = 0 // 0: Today, 1: This Week, 2: All
    @Published var filterStatus: TripStatus? = nil
    @Published var searchText = ""
    
    // MARK: - Fetch Operations
    
    /// Fetch trips for the current driver (filtered by driver_id)
    func fetchMyTrips() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let session = try await supabase.auth.session
            
            let response: [Trip] = try await supabase
                .from("trips")
                .select()
                .eq("driver_id", value: session.user.id.uuidString)
                .order("scheduled_start", ascending: false)
                .execute()
                .value
            
            trips = response
            
            // Update current trip
            currentTrip = response.first { $0.status == .inProgress }
        } catch {
            errorMessage = "Failed to load trips: \(error.localizedDescription)"
            showError = true
        }
    }
    
    /// Fetch all trips (admin only)
    func fetchAllTrips() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let response: [Trip] = try await supabase
                .from("trips")
                .select()
                .order("scheduled_start", ascending: false)
                .execute()
                .value
            
            trips = response
        } catch {
            errorMessage = "Failed to load trips: \(error.localizedDescription)"
            showError = true
        }
    }
    
    /// Fetch a single trip by ID
    func fetchTripDetails(_ tripId: UUID) async -> Trip? {
        do {
            let response: [Trip] = try await supabase
                .from("trips")
                .select()
                .eq("id", value: tripId.uuidString)
                .execute()
                .value
            
            return response.first
        } catch {
            errorMessage = "Failed to load trip details: \(error.localizedDescription)"
            showError = true
            return nil
        }
    }
    
    /// Get current active trip for the driver
    func fetchCurrentTrip() async {
        do {
            let session = try await supabase.auth.session
            
            let response: [Trip] = try await supabase
                .from("trips")
                .select()
                .eq("driver_id", value: session.user.id.uuidString)
                .eq("status", value: "in_progress")
                .execute()
                .value
            
            currentTrip = response.first
        } catch {
            errorMessage = "Failed to load current trip: \(error.localizedDescription)"
            showError = true
        }
    }
    
    // MARK: - Trip Actions
    
    /// Start a scheduled trip
    func startTrip(_ trip: Trip) async -> Bool {
        guard trip.status == .scheduled else {
            errorMessage = "Trip cannot be started. Current status: \(trip.status.displayName)"
            showError = true
            return false
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct TripUpdate: Encodable {
                let status: String
                let start_time: String
            }
            
            let update = TripUpdate(
                status: "in_progress",
                start_time: ISO8601DateFormatter().string(from: Date())
            )
            
            try await supabase
                .from("trips")
                .update(update)
                .eq("id", value: trip.id.uuidString)
                .execute()
            
            currentTrip = await fetchTripDetails(trip.id)
            await fetchMyTrips()
            
            // Start geofence tracking
            if let updatedTrip = currentTrip {
                let session = try await supabase.auth.session
                await geofenceViewModel.startTracking(
                    trip: updatedTrip,
                    driverId: session.user.id,
                    vehicleId: trip.vehicleId
                )
            }
            
            return true
        } catch {
            errorMessage = "Failed to start trip: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    /// Complete an active trip
    func completeTrip(_ trip: Trip, distanceKm: Decimal, notes: String? = nil) async -> Bool {
        guard trip.status == .inProgress else {
            errorMessage = "Trip is not in progress"
            showError = true
            return false
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct TripCompletion: Encodable {
                let status: String
                let end_time: String
                let distance_km: Decimal
                let notes: String?
            }
            
            let completion = TripCompletion(
                status: "completed",
                end_time: ISO8601DateFormatter().string(from: Date()),
                distance_km: distanceKm,
                notes: notes
            )
            
            try await supabase
                .from("trips")
                .update(completion)
                .eq("id", value: trip.id.uuidString)
                .execute()
            
            // Stop geofence tracking
            geofenceViewModel.stopTracking()
            
            currentTrip = nil
            await fetchMyTrips()
            return true
        } catch {
            errorMessage = "Failed to complete trip: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    /// Cancel a trip (admin only)
    func cancelTrip(_ trip: Trip, reason: String? = nil) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct TripCancellation: Encodable {
                let status: String
                let notes: String?
            }
            
            let cancellation = TripCancellation(
                status: "cancelled",
                notes: reason
            )
            
            try await supabase
                .from("trips")
                .update(cancellation)
                .eq("id", value: trip.id.uuidString)
                .execute()
            
            // Stop geofence tracking if this was the active trip
            if trip.status == .inProgress {
                geofenceViewModel.stopTracking()
            }
            
            await fetchAllTrips()
            return true
        } catch {
            errorMessage = "Failed to cancel trip: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    // MARK: - Admin Operations
    
    /// Create a new trip (admin only)
    func createTrip() async -> Bool {
        guard validateTripForm() else { return false }
        
        // Validate that driver matches vehicle assignment
        guard await validateDriverVehicleMatch() else { return false }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let session = try await supabase.auth.session
            
            struct NewTrip: Encodable {
                let vehicle_id: String
                let driver_id: String
                let trip_number: String
                let status: String
                let start_location: String
                let end_location: String
                let scheduled_start: String
                let start_lat: Double?
                let start_lng: Double?
                let end_lat: Double?
                let end_lng: Double?
                let distance_km: Decimal?
                let purpose: String?
                let notes: String?
                let created_by: String
            }
            
            // Generate trip number (format: TRIP-YYYYMMDD-XXX)
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyyMMdd"
            let dateString = dateFormatter.string(from: Date())
            let randomSuffix = String(format: "%03d", Int.random(in: 1...999))
            let tripNumber = "TRIP-\(dateString)-\(randomSuffix)"
            
            let newTrip = NewTrip(
                vehicle_id: selectedVehicleId!.uuidString,
                driver_id: selectedDriverId!.uuidString,
                trip_number: tripNumber,
                status: "scheduled",
                start_location: startLocation.trimmingCharacters(in: .whitespacesAndNewlines),
                end_location: endLocation.trimmingCharacters(in: .whitespacesAndNewlines),
                scheduled_start: ISO8601DateFormatter().string(from: scheduledStart),
                start_lat: startCoordinate?.latitude,
                start_lng: startCoordinate?.longitude,
                end_lat: endCoordinate?.latitude,
                end_lng: endCoordinate?.longitude,
                distance_km: estimatedDistance.isEmpty ? nil : Decimal(string: estimatedDistance),
                purpose: purpose.isEmpty ? nil : purpose.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes.isEmpty ? nil : notes.trimmingCharacters(in: .whitespacesAndNewlines),
                created_by: session.user.id.uuidString
            )
            
            try await supabase
                .from("trips")
                .insert(newTrip)
                .execute()
            
            clearForm()
            await fetchAllTrips()
            return true
        } catch {
            errorMessage = "Failed to create trip: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    /// Update an existing trip (admin only)
    func updateTrip(_ trip: Trip) async -> Bool {
        guard validateTripForm() else { return false }
        
        // Validate that driver matches vehicle assignment
        guard await validateDriverVehicleMatch() else { return false }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            struct TripUpdate: Encodable {
                let vehicle_id: String
                let driver_id: String
                let start_location: String
                let end_location: String
                let scheduled_start: String
                let start_lat: Double?
                let start_lng: Double?
                let end_lat: Double?
                let end_lng: Double?
                let distance_km: Decimal?
                let purpose: String?
                let notes: String?
            }
            
            let update = TripUpdate(
                vehicle_id: selectedVehicleId!.uuidString,
                driver_id: selectedDriverId!.uuidString,
                start_location: startLocation.trimmingCharacters(in: .whitespacesAndNewlines),
                end_location: endLocation.trimmingCharacters(in: .whitespacesAndNewlines),
                scheduled_start: ISO8601DateFormatter().string(from: scheduledStart),
                start_lat: startCoordinate?.latitude,
                start_lng: startCoordinate?.longitude,
                end_lat: endCoordinate?.latitude,
                end_lng: endCoordinate?.longitude,
                distance_km: estimatedDistance.isEmpty ? nil : Decimal(string: estimatedDistance),
                purpose: purpose.isEmpty ? nil : purpose.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes.isEmpty ? nil : notes.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            
            try await supabase
                .from("trips")
                .update(update)
                .eq("id", value: trip.id.uuidString)
                .execute()
            
            clearForm()
            await fetchAllTrips()
            return true
        } catch {
            errorMessage = "Failed to update trip: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    /// Delete a trip (admin only)
    func deleteTrip(_ trip: Trip) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await supabase
                .from("trips")
                .delete()
                .eq("id", value: trip.id.uuidString)
                .execute()
            
            await fetchAllTrips()
            return true
        } catch {
            errorMessage = "Failed to delete trip: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    // MARK: - Helper Methods
    
    func loadTripData(_ trip: Trip) {
        selectedDriverId = trip.driverId
        selectedVehicleId = trip.vehicleId
        startLocation = trip.startLocation
        endLocation = trip.endLocation
        scheduledStart = trip.scheduledStart
        startCoordinate = trip.startCoordinate
        endCoordinate = trip.endCoordinate
        estimatedDistance = trip.distanceKm != nil ? String(describing: trip.distanceKm!) : ""
        purpose = trip.purpose ?? ""
        notes = trip.notes ?? ""
    }
    
    private func validateTripForm() -> Bool {
        guard selectedDriverId != nil else {
            errorMessage = "Please select a driver"
            showError = true
            return false
        }
        
        guard selectedVehicleId != nil else {
            errorMessage = "Please select a vehicle"
            showError = true
            return false
        }
        
        let trimmedStart = startLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedStart.isEmpty else {
            errorMessage = "Start location is required"
            showError = true
            return false
        }
        
        let trimmedEnd = endLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEnd.isEmpty else {
            errorMessage = "End location is required"
            showError = true
            return false
        }
        
        if !estimatedDistance.isEmpty, Decimal(string: estimatedDistance) == nil {
            errorMessage = "Please enter a valid distance"
            showError = true
            return false
        }
        
        return true
    }
    
    /// Validate that the selected driver matches the vehicle's assigned driver
    func validateDriverVehicleMatch() async -> Bool {
        guard let driverId = selectedDriverId, let vehicleId = selectedVehicleId else {
            return false
        }
        
        do {
            let response: [Vehicle] = try await supabase
                .from("vehicles")
                .select()
                .eq("id", value: vehicleId.uuidString)
                .execute()
                .value
            
            guard let vehicle = response.first else {
                errorMessage = "Vehicle not found"
                showError = true
                return false
            }
            
            // Check if driver matches the vehicle's assigned driver
            if let assignedDriverId = vehicle.assignedDriverId {
                if assignedDriverId != driverId {
                    errorMessage = "This vehicle is permanently assigned to another driver. Trips must use the vehicle's assigned driver. Please select a different vehicle or change the vehicle's driver assignment first."
                    showError = true
                    return false
                }
            } else {
                // Vehicle has no assigned driver
                errorMessage = "This vehicle has no assigned driver. Please assign a driver to the vehicle first before creating a trip."
                showError = true
                return false
            }
            
            return true
        } catch {
            errorMessage = "Failed to validate driver-vehicle match: \(error.localizedDescription)"
            showError = true
            return false
        }
    }
    
    func clearForm() {
        selectedDriverId = nil
        selectedVehicleId = nil
        startLocation = ""
        endLocation = ""
        scheduledStart = Date()
        startCoordinate = nil
        endCoordinate = nil
        estimatedDistance = ""
        purpose = ""
        notes = ""
        actualDistance = ""
        completionNotes = ""
    }
    
    func calculateRoute() {
        guard let start = startCoordinate, let end = endCoordinate else { return }
        
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: start))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: end))
        request.transportType = .automobile
        
        let directions = MKDirections(request: request)
        directions.calculate { [weak self] response, error in
            guard let self = self, let response = response, let route = response.routes.first else {
                return
            }
            
            let distanceInKm = route.distance / 1000
            self.estimatedDistance = String(format: "%.1f", distanceInKm)
        }
    }
    
    // MARK: - Filtering
    
    func filterTrips(by status: TripStatus? = nil, today: Bool = false, thisWeek: Bool = false) -> [Trip] {
        var filtered = trips
        
        if let status = status {
            filtered = filtered.filter { $0.status == status }
        }
        
        if today {
            filtered = filtered.filter { Calendar.current.isDateInToday($0.scheduledStart) }
        } else if thisWeek {
            let calendar = Calendar.current
            let now = Date()
            filtered = filtered.filter {
                calendar.isDate($0.scheduledStart, equalTo: now, toGranularity: .weekOfYear)
            }
        }
        
        return filtered
    }
}

