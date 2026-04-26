//
//  LocationManager.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    
    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isTracking = false
    
    static let shared = LocationManager()
    
    // Callback for location updates
    var onLocationUpdate: ((CLLocation) -> Void)?
    
    // Tracking configuration
    private var trackingTripId: UUID?
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 50 // Update every 50 meters
    }
    
    // MARK: - Permission Management
    
    func requestWhenInUseAuthorization() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestAlwaysAuthorization() {
        locationManager.requestAlwaysAuthorization()
    }
    
    func requestLocation() {
        locationManager.requestLocation()
    }
    
    // Temporary storage for precise location callback
    private var preciseLocationCallback: ((CLLocation?) -> Void)?
    private var preciseLocationTimer: Timer?
    private var originalAccuracy: CLLocationAccuracy?
    private var originalDistanceFilter: CLLocationDistance?
    
    /// Request precise location by temporarily starting location updates
    func requestPreciseLocation(completion: @escaping (CLLocation?) -> Void) {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            completion(nil)
            return
        }
        
        // Store callback
        preciseLocationCallback = completion
        
        // Store original settings
        originalAccuracy = locationManager.desiredAccuracy
        originalDistanceFilter = locationManager.distanceFilter
        
        // Set to best accuracy for precise location
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = kCLDistanceFilterNone
        
        // Start updating location
        locationManager.startUpdatingLocation()
        
        // Timeout after 10 seconds
        preciseLocationTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.restoreLocationSettings()
            self.preciseLocationCallback?(self.location)
            self.preciseLocationCallback = nil
            self.preciseLocationTimer?.invalidate()
            self.preciseLocationTimer = nil
        }
    }
    
    private func handlePreciseLocationUpdate(_ location: CLLocation) {
        // Use location if it's accurate enough (within 10 meters) or after a few updates
        if location.horizontalAccuracy <= 10 {
            restoreLocationSettings()
            preciseLocationCallback?(location)
            preciseLocationCallback = nil
            preciseLocationTimer?.invalidate()
            preciseLocationTimer = nil
        }
    }
    
    private func restoreLocationSettings() {
        if let accuracy = originalAccuracy {
            locationManager.desiredAccuracy = accuracy
        }
        if let distanceFilter = originalDistanceFilter {
            locationManager.distanceFilter = distanceFilter
        }
        locationManager.stopUpdatingLocation()
        originalAccuracy = nil
        originalDistanceFilter = nil
    }
    
    // MARK: - Tracking Control
    
    /// Start continuous location tracking for a trip
    func startTracking(for tripId: UUID) {
        trackingTripId = tripId
        isTracking = true
        
        if authorizationStatus == .authorizedAlways || authorizationStatus == .authorizedWhenInUse {
            locationManager.startUpdatingLocation()
        } else {
            requestAlwaysAuthorization()
        }
    }
    
    /// Stop continuous location tracking
    func stopTracking() {
        trackingTripId = nil
        isTracking = false
        locationManager.stopUpdatingLocation()
        onLocationUpdate = nil
    }
    
    /// Check if tracking for a specific trip
    func isTracking(tripId: UUID) -> Bool {
        return isTracking && trackingTripId == tripId
    }
    
    // MARK: - CLLocationManagerDelegate
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        
        if isTracking && (authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways) {
            locationManager.startUpdatingLocation()
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        // Filter out old or inaccurate locations
        let age = abs(location.timestamp.timeIntervalSinceNow)
        guard age < 15 && location.horizontalAccuracy > 0 && location.horizontalAccuracy < 100 else {
            return
        }
        
        self.location = location
        
        // Handle precise location request if active
        if preciseLocationCallback != nil {
            handlePreciseLocationUpdate(location)
        }
        
        // Call the callback if tracking is active
        if isTracking {
            onLocationUpdate?(location)
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location manager error: \(error.localizedDescription)")
    }
    
    // MARK: - Region Monitoring (Geofencing)
    
    /// Start monitoring a circular region (geofence)
    func startMonitoring(region: CLCircularRegion) {
        if CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) {
            locationManager.startMonitoring(for: region)
        }
    }
    
    /// Stop monitoring a region
    func stopMonitoring(region: CLCircularRegion) {
        locationManager.stopMonitoring(for: region)
    }
    
    /// Stop monitoring all regions
    func stopMonitoringAllRegions() {
        for region in locationManager.monitoredRegions {
            locationManager.stopMonitoring(for: region)
        }
    }
    
    // Region monitoring callbacks
    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        print("Entered region: \(region.identifier)")
        // Will be handled by GeofenceViewModel
    }
    
    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        print("Exited region: \(region.identifier)")
        // Will be handled by GeofenceViewModel
    }
    
    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        print("Monitoring failed for region: \(error.localizedDescription)")
    }
}
