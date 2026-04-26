//
//  GeofenceModels.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import Foundation
import CoreLocation

// MARK: - Notification Type
enum NotificationType: String, Codable, CaseIterable {
    case geofenceViolation = "geofence_violation"
    case maintenanceDue = "maintenance_due"
    case tripStarted = "trip_started"
    case tripCompleted = "trip_completed"
    case vehicleIssue = "vehicle_issue"
    case general = "general"
    
    var displayName: String {
        switch self {
        case .geofenceViolation: return "Geofence Violation"
        case .maintenanceDue: return "Maintenance Due"
        case .tripStarted: return "Trip Started"
        case .tripCompleted: return "Trip Completed"
        case .vehicleIssue: return "Vehicle Issue"
        case .general: return "General"
        }
    }
    
    var icon: String {
        switch self {
        case .geofenceViolation: return "exclamationmark.triangle.fill"
        case .maintenanceDue: return "wrench.and.screwdriver.fill"
        case .tripStarted: return "play.circle.fill"
        case .tripCompleted: return "checkmark.circle.fill"
        case .vehicleIssue: return "car.fill"
        case .general: return "bell.fill"
        }
    }
    
    var color: String {
        switch self {
        case .geofenceViolation: return "red"
        case .maintenanceDue: return "orange"
        case .tripStarted: return "blue"
        case .tripCompleted: return "green"
        case .vehicleIssue: return "purple"
        case .general: return "gray"
        }
    }
}

// MARK: - Geofence
struct Geofence: Codable, Identifiable {
    let id: UUID
    let tripId: UUID
    let startLat: Double
    let startLng: Double
    let endLat: Double
    let endLng: Double
    let radiusMeters: Int
    let routePolyline: String?
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case tripId = "trip_id"
        case startLat = "start_lat"
        case startLng = "start_lng"
        case endLat = "end_lat"
        case endLng = "end_lng"
        case radiusMeters = "radius_meters"
        case routePolyline = "route_polyline"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
    
    var startCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: startLat, longitude: startLng)
    }
    
    var endCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: endLat, longitude: endLng)
    }
    
    var centerCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: (startLat + endLat) / 2,
            longitude: (startLng + endLng) / 2
        )
    }
}

// MARK: - Location Update
struct LocationUpdate: Codable, Identifiable {
    let id: UUID
    let tripId: UUID
    let driverId: UUID
    let latitude: Double
    let longitude: Double
    let accuracy: Double?
    let speed: Double?
    let heading: Double?
    let timestamp: Date
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case tripId = "trip_id"
        case driverId = "driver_id"
        case latitude
        case longitude
        case accuracy
        case speed
        case heading
        case timestamp
        case createdAt = "created_at"
    }
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    var location: CLLocation {
        CLLocation(
            coordinate: coordinate,
            altitude: 0,
            horizontalAccuracy: accuracy ?? -1,
            verticalAccuracy: -1,
            course: heading ?? -1,
            speed: (speed ?? 0) / 3.6, // Convert km/h to m/s
            timestamp: timestamp
        )
    }
}

// MARK: - Geofence Violation
struct GeofenceViolation: Codable, Identifiable {
    let id: UUID
    let tripId: UUID
    let driverId: UUID
    let vehicleId: UUID?
    let violationType: String
    let latitude: Double
    let longitude: Double
    let distanceFromGeofence: Double?
    let timestamp: Date
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case tripId = "trip_id"
        case driverId = "driver_id"
        case vehicleId = "vehicle_id"
        case violationType = "violation_type"
        case latitude
        case longitude
        case distanceFromGeofence = "distance_from_geofence"
        case timestamp
        case createdAt = "created_at"
    }
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    var distanceText: String {
        guard let distance = distanceFromGeofence else { return "Unknown" }
        if distance < 1000 {
            return String(format: "%.0f m", distance)
        } else {
            return String(format: "%.2f km", distance / 1000)
        }
    }
}

// MARK: - Notification
struct Notification: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let type: NotificationType
    let title: String
    let message: String
    let data: NotificationData?
    let isRead: Bool
    let createdAt: Date
    let readAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case type
        case title
        case message
        case data
        case isRead = "is_read"
        case createdAt = "created_at"
        case readAt = "read_at"
    }
    
    var timeAgo: String {
        let now = Date()
        let interval = now.timeIntervalSince(createdAt)
        
        if interval < 60 {
            return "Just now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes)m ago"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "\(hours)h ago"
        } else {
            let days = Int(interval / 86400)
            return "\(days)d ago"
        }
    }
}

// MARK: - Notification Data
struct NotificationData: Codable {
    let tripId: String?
    let vehicleId: String?
    let driverId: String?
    let violationId: String?
    let vehicleNumber: String?
    let driverName: String?
    let tripNumber: String?
    let distance: Double?
    let latitude: Double?
    let longitude: Double?
    
    enum CodingKeys: String, CodingKey {
        case tripId = "trip_id"
        case vehicleId = "vehicle_id"
        case driverId = "driver_id"
        case violationId = "violation_id"
        case vehicleNumber = "vehicle_number"
        case driverName = "driver_name"
        case tripNumber = "trip_number"
        case distance
        case latitude
        case longitude
    }
}

// MARK: - Helper Structs for API Requests

struct CreateGeofenceRequest: Encodable {
    let trip_id: String
    let start_lat: Double
    let start_lng: Double
    let end_lat: Double
    let end_lng: Double
    let radius_meters: Int
    let route_polyline: String?
}

struct CreateLocationUpdateRequest: Encodable {
    let trip_id: String
    let driver_id: String
    let latitude: Double
    let longitude: Double
    let accuracy: Double?
    let speed: Double?
    let heading: Double?
    let timestamp: String
}

struct CreateViolationRequest: Encodable {
    let trip_id: String
    let driver_id: String
    let vehicle_id: String?
    let violation_type: String
    let latitude: Double
    let longitude: Double
    let distance_from_geofence: Double?
    let timestamp: String
}

struct CreateNotificationRequest: Encodable {
    let user_id: String
    let type: String
    let title: String
    let message: String
    let data: NotificationData?
}

struct MarkNotificationReadRequest: Encodable {
    let is_read: Bool
    let read_at: String
}
