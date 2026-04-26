//
//  NotificationService.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import Foundation
import Supabase
import Combine

@MainActor
class NotificationService: ObservableObject {
    static let shared = NotificationService()
    
    private let supabase: SupabaseClient
    
    @Published var notifications: [Notification] = []
    @Published var unreadCount: Int = 0
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var realtimeChannel: RealtimeChannelV2?
    
    private init(supabase: SupabaseClient = AuthViewModel.shared.supabase) {
        self.supabase = supabase
    }
    
    // MARK: - Fetch Notifications
    
    /// Fetch all notifications for current user
    func fetchNotifications() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let session = try await supabase.auth.session
            
            let response: [Notification] = try await supabase
                .from("notifications")
                .select()
                .eq("user_id", value: session.user.id.uuidString)
                .order("created_at", ascending: false)
                .execute()
                .value
            
            
            // Also fetch violations directly
            let violations = await fetchViolationsAsNotifications()
            
            // Merge and sort
            let allNotifications = response + violations
            notifications = allNotifications.sorted { $0.createdAt > $1.createdAt }
            
            updateUnreadCount()
        } catch {
            errorMessage = "Failed to load notifications: \(error.localizedDescription)"
        }
    }
    
    /// Fetch unread notifications count
    func fetchUnreadCount() async {
        do {
            let session = try await supabase.auth.session
            
            let response: [Notification] = try await supabase
                .from("notifications")
                .select()
                .eq("user_id", value: session.user.id.uuidString)
                .eq("is_read", value: false)
                .execute()
                .value
            
            let violationsCount = await fetchViolationsAsNotifications().count
            unreadCount = response.count + violationsCount
        } catch {
            errorMessage = "Failed to load unread count: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Create Notification
    
    /// Create a notification for a user
    static func createNotification(
        userId: UUID,
        type: NotificationType,
        title: String,
        message: String,
        data: NotificationData? = nil
    ) async throws {
        let supabase = AuthViewModel.shared.supabase
        
        let request = CreateNotificationRequest(
            user_id: userId.uuidString,
            type: type.rawValue,
            title: title,
            message: message,
            data: data
        )
        
        try await supabase
            .from("notifications")
            .insert(request)
            .execute()
    }
    
    /// Create geofence violation notification for admins
    static func notifyAdminsOfViolation(
        violation: GeofenceViolation,
        tripNumber: String,
        vehicleNumber: String?,
        driverName: String?
    ) async throws {
        let supabase = AuthViewModel.shared.supabase
        
        print("📨 NotificationService: Fetching admin users...")
        
        // Local struct to match the profiles table structure exactly
        struct Profile: Decodable {
            let id: UUID
            let role: String?
        }
        
        // Fetch all admin users directly from database
        print("🔎 Querying profiles table for role = 'admin'...")
        let response: [Profile] = try await supabase
            .from("profiles")
            .select() // Selects all columns: id, role, created_at, must_set_password
            .eq("role", value: "admin")
            .execute()
            .value
        
        print("👥 Found \(response.count) admin users")
        if response.isEmpty {
            print("⚠️ WARNING: No admins found. Notifications will not be sent.")
            print("💡 TIP: Check if 'profiles' table has users with role='admin' and if RLS allows reading them.")
        }
        
        let distanceText: String
        if let distance = violation.distanceFromGeofence {
            if distance < 1000 {
                distanceText = String(format: "%.0f meters", distance)
            } else {
                distanceText = String(format: "%.2f km", distance / 1000)
            }
        } else {
            distanceText = "unknown distance"
        }
        
        let notificationData = NotificationData(
            tripId: violation.tripId.uuidString,
            vehicleId: violation.vehicleId?.uuidString,
            driverId: violation.driverId.uuidString,
            violationId: violation.id.uuidString,
            vehicleNumber: vehicleNumber,
            driverName: driverName,
            tripNumber: tripNumber,
            distance: violation.distanceFromGeofence,
            latitude: violation.latitude,
            longitude: violation.longitude
        )
        
        // Create notification for each admin
        for admin in response {
            print("📬 Creating notification for admin: \(admin.id.uuidString)")
            try await createNotification(
                userId: admin.id,
                type: .geofenceViolation,
                title: "Geofence Violation Alert",
                message: "\(driverName ?? "Driver") in \(vehicleNumber ?? "vehicle") (Trip \(tripNumber)) has left the designated route by \(distanceText).",
                data: notificationData
            )
        }
        
        print("✅ All admin notifications created successfully")
    }
    
    // MARK: - Mark as Read
    
    /// Mark a notification as read
    func markAsRead(_ notification: Notification) async {
        do {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            
            let request = MarkNotificationReadRequest(
                is_read: true,
                read_at: formatter.string(from: Date())
            )
            
            try await supabase
                .from("notifications")
                .update(request)
                .eq("id", value: notification.id.uuidString)
                .execute()
            
            // Update local state
            if let index = notifications.firstIndex(where: { $0.id == notification.id }) {
                var updated = notifications[index]
                notifications[index] = Notification(
                    id: updated.id,
                    userId: updated.userId,
                    type: updated.type,
                    title: updated.title,
                    message: updated.message,
                    data: updated.data,
                    isRead: true,
                    createdAt: updated.createdAt,
                    readAt: Date()
                )
            }
            
            updateUnreadCount()
        } catch {
            errorMessage = "Failed to mark notification as read: \(error.localizedDescription)"
        }
    }
    
    /// Mark all notifications as read
    func markAllAsRead() async {
        do {
            let session = try await supabase.auth.session
            
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            
            let request = MarkNotificationReadRequest(
                is_read: true,
                read_at: formatter.string(from: Date())
            )
            
            try await supabase
                .from("notifications")
                .update(request)
                .eq("user_id", value: session.user.id.uuidString)
                .eq("is_read", value: false)
                .execute()
            
            // Update local state
            notifications = notifications.map { notification in
                Notification(
                    id: notification.id,
                    userId: notification.userId,
                    type: notification.type,
                    title: notification.title,
                    message: notification.message,
                    data: notification.data,
                    isRead: true,
                    createdAt: notification.createdAt,
                    readAt: Date()
                )
            }
            
            updateUnreadCount()
        } catch {
            errorMessage = "Failed to mark all notifications as read: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Realtime Subscription
    
    /// Subscribe to realtime notification updates
    func subscribeToNotifications() async {
        do {
            let session = try await supabase.auth.session
            
            realtimeChannel = await supabase.realtimeV2.channel("notifications")
            
            let insertions = await realtimeChannel!.postgresChange(
                InsertAction.self,
                schema: "public",
                table: "notifications",
                filter: "user_id=eq.\(session.user.id.uuidString)"
            )
            
            await realtimeChannel!.subscribe()
            
            // Listen for new notifications
            Task {
                for await insertion in insertions {
                    if let notification = try? JSONDecoder().decode(Notification.self, from: JSONEncoder().encode(insertion.record)) {
                        notifications.insert(notification, at: 0)
                        updateUnreadCount()
                    }
                }
            }
        } catch {
            errorMessage = "Failed to subscribe to notifications: \(error.localizedDescription)"
        }
    }
    
    /// Unsubscribe from realtime updates
    func unsubscribe() async {
        if let channel = realtimeChannel {
            await channel.unsubscribe()
            realtimeChannel = nil
        }
    }
    
    // MARK: - Direct Violation Fetching
    
    /// Fetch geofence violations directly and convert to notifications
    func fetchViolationsAsNotifications() async -> [Notification] {
        do {
            // Fetch recent violations (last 50)
            let violations: [GeofenceViolation] = try await supabase
                .from("geofence_violations")
                .select()
                .order("created_at", ascending: false)
                .limit(50)
                .execute()
                .value
            
            var convertedNotifications: [Notification] = []
            
            for violation in violations {
                let driverName = "Driver (\(violation.driverId.uuidString.prefix(8)))"
                var vehicleInfo = "Vehicle (\(violation.vehicleId?.uuidString.prefix(8) ?? "Unknown"))"
                
                // Construct message
                let distanceText: String
                if let distance = violation.distanceFromGeofence {
                    if distance < 1000 {
                        distanceText = String(format: "%.0f m", distance)
                    } else {
                        distanceText = String(format: "%.2f km", distance / 1000)
                    }
                } else {
                    distanceText = "unknown distance"
                }
                
                let message = "\(driverName) has left the designated route by \(distanceText)."
                
                let data = NotificationData(
                    tripId: violation.tripId.uuidString,
                    vehicleId: violation.vehicleId?.uuidString,
                    driverId: violation.driverId.uuidString,
                    violationId: violation.id.uuidString,
                    vehicleNumber: nil,
                    driverName: nil,
                    tripNumber: nil,
                    distance: violation.distanceFromGeofence,
                    latitude: violation.latitude,
                    longitude: violation.longitude
                )
                
                // Create a synthetic notification object
                // We use the current user's ID as the "owner" so it shows up in their list
                let session = try? await supabase.auth.session
                let userId = session?.user.id ?? UUID()
                
                let notification = Notification(
                    id: violation.id, // Use violation ID as notification ID
                    userId: userId,
                    type: .geofenceViolation,
                    title: "Geofence Violation",
                    message: message,
                    data: data,
                    isRead: false, 
                    createdAt: violation.createdAt,
                    readAt: nil
                )
                
                convertedNotifications.append(notification)
            }
            
            return convertedNotifications
            
        } catch {
            print("Failed to fetch violations directly: \(error.localizedDescription)")
            return []
        }
    }
    
    // MARK: - Helper Methods
    
    private func updateUnreadCount() {
        unreadCount = notifications.filter { !$0.isRead }.count
    }
}
