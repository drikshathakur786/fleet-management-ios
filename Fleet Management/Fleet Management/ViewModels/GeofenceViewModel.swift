//
//  GeofenceViewModel.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import Foundation
import CoreLocation
import Combine
import Supabase

@MainActor
class GeofenceViewModel: ObservableObject {
    static let shared = GeofenceViewModel()
    
    @Published var isTracking = false
    @Published var isWithinGeofence = true
    @Published var currentGeofence: Geofence?
    @Published var lastViolationTime: Date?
    @Published var errorMessage: String?
    
    private let locationManager = LocationManager.shared
    private let geofenceService = GeofenceService.shared
    private var currentTripId: UUID?
    private var currentDriverId: UUID?
    private var currentVehicleId: UUID?
    private var lastViolationCheck: Date?
    private var locationUpdateTimer: Timer?
    
    // Violation cooldown to prevent spam (5 minutes)
    private let violationCooldown: TimeInterval = 300
    
    private init() {}
    
    // MARK: - Start/Stop Tracking
    func startTracking(trip: Trip, driverId: UUID, vehicleId: UUID?) async {
        currentTripId = trip.id
        currentDriverId = driverId
        currentVehicleId = vehicleId
        
        do {
            // Create or fetch geofence
            if let existingGeofence = try? await geofenceService.fetchGeofence(for: trip.id) {
                currentGeofence = existingGeofence
            } else {
                currentGeofence = try await geofenceService.createGeofence(for: trip)
            }
            
            // Start location tracking
            locationManager.startTracking(for: trip.id)
            isTracking = true
            
            // Set up location update callback
            locationManager.onLocationUpdate = { [weak self] location in
                Task { @MainActor in
                    await self?.handleLocationUpdate(location)
                }
            }
            
            // Start periodic location updates (every 30 seconds)
            startLocationUpdateTimer()
            
        } catch {
            errorMessage = "Failed to start tracking: \(error.localizedDescription)"
            isTracking = false
        }
    }
    
    func stopTracking() {
        locationManager.stopTracking()
        locationUpdateTimer?.invalidate()
        locationUpdateTimer = nil
        
        isTracking = false
        currentTripId = nil
        currentDriverId = nil
        currentVehicleId = nil
        lastViolationCheck = nil
        
        geofenceService.clearGeofence()
    }
    
    // MARK: - Location Update Handling
    
    private func handleLocationUpdate(_ location: CLLocation) async {
        guard let tripId = currentTripId,
              let driverId = currentDriverId else {
            return
        }
        
        // Send location update to backend
        do {
            try await geofenceService.sendLocationUpdate(
                tripId: tripId,
                driverId: driverId,
                location: location
            )
        } catch {
            print("Failed to send location update: \(error.localizedDescription)")
        }
        
        // Check geofence
        let withinGeofence = await geofenceService.checkGeofence(location: location, for: tripId)
        isWithinGeofence = withinGeofence
        
        // Handle violation
        if !withinGeofence {
            await handleGeofenceViolation(location: location)
        }
    }
    
    private func handleGeofenceViolation(location: CLLocation) async {
        guard let tripId = currentTripId,
              let driverId = currentDriverId else {
            return
        }
        
        // Check cooldown to prevent spam
        if let lastCheck = lastViolationCheck,
           Date().timeIntervalSince(lastCheck) < violationCooldown {
            return
        }
        
        lastViolationCheck = Date()
        lastViolationTime = Date()
        
        do {
            // Record violation
            let violation = try await geofenceService.recordViolation(
                tripId: tripId,
                driverId: driverId,
                vehicleId: currentVehicleId,
                location: location
            )
            
            // Notify admins
            try await notifyAdminsOfViolation(violation: violation)
            
        } catch {
            errorMessage = "Failed to record violation: \(error.localizedDescription)"
        }
    }
    
    private func notifyAdminsOfViolation(violation: GeofenceViolation) async throws {
        print("🚨 START: notifyAdminsOfViolation for violation \(violation.id)")
        
        do {
            // Fetch trip details directly from database
            let supabase = AuthViewModel.shared.supabase
            
            let tripResponse: [Trip] = try await supabase
                .from("trips")
                .select()
                .eq("id", value: violation.tripId.uuidString)
                .execute()
                .value
            
            guard let trip = tripResponse.first else {
                print("❌ Trip not found for violation")
                return
            }
            
            // Fetch vehicle details if available
            var vehicleNumber: String?
            if let vehicleId = violation.vehicleId {
                let vehicleResponse: [Vehicle] = try await supabase
                    .from("vehicles")
                    .select()
                    .eq("id", value: vehicleId.uuidString)
                    .execute()
                    .value
                vehicleNumber = vehicleResponse.first?.vehicleNumber
            }
            
            // Fetch driver email using Edge Function
            print("🔎 Fetching driver details for: \(violation.driverId.uuidString)")
            let driverName = await fetchDriverName(driverId: violation.driverId) ?? "Driver (\(violation.driverId.uuidString.prefix(8)))"
            
            print("📧 Sending notification - Trip: \(trip.tripNumber), Vehicle: \(vehicleNumber ?? "N/A"), Driver: \(driverName)")
            
            // Send notification to admins
            try await NotificationService.notifyAdminsOfViolation(
                violation: violation,
                tripNumber: trip.tripNumber,
                vehicleNumber: vehicleNumber,
                driverName: driverName
            )
            
            print("✅ Admin notifications sent successfully")
            
        } catch {
            print("❌ Failed to notify admins: \(error.localizedDescription)")
            errorMessage = "Failed to notify admins: \(error.localizedDescription)"
            throw error
        }
    }
    
    private func fetchDriverName(driverId: UUID) async -> String? {
        do {
            // Use the Edge Function to get user details
            let edgeClient = EdgeFunctionClient()
            let response: UserListResponse = try await edgeClient.invoke("list-users", body: EmptyBody())
            
            print("🔍 Fetching driver name for ID: \(driverId.uuidString)")
            print("📋 Total users returned: \(response.users.count)")
            
            // Find the driver in the user list
            if let driver = response.users.first(where: { $0.id == driverId }) {
                let name = driver.email ?? "Driver (\(driverId.uuidString.prefix(8)))"
                print("✅ Found driver: \(name)")
                return name
            }
            
            print("⚠️ Driver not found in user list")
            return nil
        } catch {
            print("❌ Failed to fetch driver name: \(error.localizedDescription)")
            return nil
        }
    }
    
    // MARK: - Timer Management
    
    private func startLocationUpdateTimer() {
        locationUpdateTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self = self,
                  let location = self.locationManager.location else {
                return
            }
            
            Task { @MainActor in
                await self.handleLocationUpdate(location)
            }
        }
    }
    
    // MARK: - Fetch Data
    
    /// Fetch violations for a trip
    func fetchViolations(for tripId: UUID) async -> [GeofenceViolation] {
        do {
            return try await geofenceService.fetchViolations(for: tripId)
        } catch {
            errorMessage = "Failed to fetch violations: \(error.localizedDescription)"
            return []
        }
    }
    
    /// Fetch location history for a trip
    func fetchLocationHistory(for tripId: UUID) async -> [LocationUpdate] {
        do {
            return try await geofenceService.fetchLocationHistory(for: tripId)
        } catch {
            errorMessage = "Failed to fetch location history: \(error.localizedDescription)"
            return []
        }
    }
}

