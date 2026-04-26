//
//  GeofenceService.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import Foundation
import CoreLocation
import Supabase
import Combine

@MainActor
class GeofenceService: ObservableObject {
    static let shared = GeofenceService()
    
    private let supabase: SupabaseClient
    private let defaultRadiusMeters = 10 // 10 meters for testing (change back to 500 for production)
    
    @Published var currentGeofence: Geofence?
    @Published var isWithinGeofence = true
    @Published var lastViolation: GeofenceViolation?
    
    private init(supabase: SupabaseClient = AuthViewModel.shared.supabase) {
        self.supabase = supabase
    }
    
    // MARK: - Geofence Management
    
    /// Create a geofence for a trip
    func createGeofence(for trip: Trip) async throws -> Geofence {
        guard let startLat = trip.startLat,
              let startLng = trip.startLng,
              let endLat = trip.endLat,
              let endLng = trip.endLng else {
            throw GeofenceError.missingCoordinates
        }
        
        let request = CreateGeofenceRequest(
            trip_id: trip.id.uuidString,
            start_lat: startLat,
            start_lng: startLng,
            end_lat: endLat,
            end_lng: endLng,
            radius_meters: defaultRadiusMeters,
            route_polyline: nil
        )
        
        let response: Geofence = try await supabase
            .from("geofences")
            .insert(request)
            .select()
            .single()
            .execute()
            .value
        
        currentGeofence = response
        return response
    }
    
    /// Fetch geofence for a trip
    func fetchGeofence(for tripId: UUID) async throws -> Geofence? {
        let response: [Geofence] = try await supabase
            .from("geofences")
            .select()
            .eq("trip_id", value: tripId.uuidString)
            .execute()
            .value
        
        currentGeofence = response.first
        return response.first
    }
    
    // MARK: - Location Tracking
    
    /// Send location update to backend
    func sendLocationUpdate(
        tripId: UUID,
        driverId: UUID,
        location: CLLocation
    ) async throws {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        let request = CreateLocationUpdateRequest(
            trip_id: tripId.uuidString,
            driver_id: driverId.uuidString,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            accuracy: location.horizontalAccuracy,
            speed: location.speed >= 0 ? location.speed * 3.6 : nil, // Convert m/s to km/h
            heading: location.course >= 0 ? location.course : nil,
            timestamp: formatter.string(from: location.timestamp)
        )
        
        try await supabase
            .from("location_updates")
            .insert(request)
            .execute()
    }
    
    /// Check if location is within geofence
    func checkGeofence(location: CLLocation, for tripId: UUID) async -> Bool {
        // Get geofence (use current or fetch)
        var geofence = currentGeofence
        if geofence == nil {
            geofence = try? await fetchGeofence(for: tripId)
        }
        
        guard let geofence = geofence else {
            // No geofence defined, allow
            return true
        }
        
        let distance = distanceFromRoute(
            point: location.coordinate,
            start: geofence.startCoordinate,
            end: geofence.endCoordinate
        )
        
        let isWithin = distance <= Double(geofence.radiusMeters)
        isWithinGeofence = isWithin
        
        return isWithin
    }
    
    /// Record a geofence violation
    func recordViolation(
        tripId: UUID,
        driverId: UUID,
        vehicleId: UUID?,
        location: CLLocation
    ) async throws -> GeofenceViolation {
        guard let geofence = currentGeofence else {
            throw GeofenceError.noGeofenceFound
        }
        
        let distance = distanceFromRoute(
            point: location.coordinate,
            start: geofence.startCoordinate,
            end: geofence.endCoordinate
        )
        
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        let request = CreateViolationRequest(
            trip_id: tripId.uuidString,
            driver_id: driverId.uuidString,
            vehicle_id: vehicleId?.uuidString,
            violation_type: "outside_geofence",
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            distance_from_geofence: distance,
            timestamp: formatter.string(from: location.timestamp)
        )
        
        let violation: GeofenceViolation = try await supabase
            .from("geofence_violations")
            .insert(request)
            .select()
            .single()
            .execute()
            .value
        
        lastViolation = violation
        return violation
    }
    
    /// Fetch violations for a trip
    func fetchViolations(for tripId: UUID) async throws -> [GeofenceViolation] {
        let response: [GeofenceViolation] = try await supabase
            .from("geofence_violations")
            .select()
            .eq("trip_id", value: tripId.uuidString)
            .order("timestamp", ascending: false)
            .execute()
            .value
        
        return response
    }
    
    /// Fetch location history for a trip
    func fetchLocationHistory(for tripId: UUID) async throws -> [LocationUpdate] {
        let response: [LocationUpdate] = try await supabase
            .from("location_updates")
            .select()
            .eq("trip_id", value: tripId.uuidString)
            .order("timestamp", ascending: true)
            .execute()
            .value
        
        return response
    }
    
    // MARK: - Geometry Calculations
    
    /// Calculate distance from a point to a line segment (route)
    private func distanceFromRoute(
        point: CLLocationCoordinate2D,
        start: CLLocationCoordinate2D,
        end: CLLocationCoordinate2D
    ) -> Double {
        // Convert to radians
        let lat1 = start.latitude * .pi / 180
        let lng1 = start.longitude * .pi / 180
        let lat2 = end.latitude * .pi / 180
        let lng2 = end.longitude * .pi / 180
        let latP = point.latitude * .pi / 180
        let lngP = point.longitude * .pi / 180
        
        // Calculate line segment length squared
        let dx = lng2 - lng1
        let dy = lat2 - lat1
        let lengthSquared = dx * dx + dy * dy
        
        // If line segment is actually a point
        if lengthSquared == 0 {
            return haversineDistance(from: point, to: start)
        }
        
        // Calculate projection parameter
        let t = max(0, min(1, ((lngP - lng1) * dx + (latP - lat1) * dy) / lengthSquared))
        
        // Calculate projection point
        let projectionLat = lat1 + t * dy
        let projectionLng = lng1 + t * dx
        
        let projectionPoint = CLLocationCoordinate2D(
            latitude: projectionLat * 180 / .pi,
            longitude: projectionLng * 180 / .pi
        )
        
        // Return distance from point to projection
        return haversineDistance(from: point, to: projectionPoint)
    }
    
    /// Calculate distance between two coordinates using Haversine formula
    private func haversineDistance(
        from: CLLocationCoordinate2D,
        to: CLLocationCoordinate2D
    ) -> Double {
        let earthRadius = 6371000.0 // Earth radius in meters
        
        let lat1 = from.latitude * .pi / 180
        let lng1 = from.longitude * .pi / 180
        let lat2 = to.latitude * .pi / 180
        let lng2 = to.longitude * .pi / 180
        
        let dlat = lat2 - lat1
        let dlng = lng2 - lng1
        
        let a = sin(dlat / 2) * sin(dlat / 2) +
                cos(lat1) * cos(lat2) *
                sin(dlng / 2) * sin(dlng / 2)
        
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        
        return earthRadius * c
    }
    
    // MARK: - Helper Methods
    
    /// Clear current geofence state
    func clearGeofence() {
        currentGeofence = nil
        isWithinGeofence = true
        lastViolation = nil
    }
}

// MARK: - Errors

enum GeofenceError: LocalizedError {
    case missingCoordinates
    case noGeofenceFound
    case invalidLocation
    
    var errorDescription: String? {
        switch self {
        case .missingCoordinates:
            return "Trip is missing start or end coordinates"
        case .noGeofenceFound:
            return "No geofence found for this trip"
        case .invalidLocation:
            return "Invalid location data"
        }
    }
}
