//
//  NotificationViewModel.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import Foundation
import Combine

@MainActor
class NotificationViewModel: ObservableObject {
    static let shared = NotificationViewModel()
    
    @Published var notifications: [Notification] = []
    @Published var unreadCount: Int = 0
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    private let notificationService = NotificationService.shared
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        // Observe notification service
        notificationService.$notifications
            .assign(to: &$notifications)
        
        notificationService.$unreadCount
            .assign(to: &$unreadCount)
        
        notificationService.$isLoading
            .assign(to: &$isLoading)
        
        notificationService.$errorMessage
            .compactMap { $0 }
            .sink { [weak self] message in
                self?.errorMessage = message
                self?.showError = true
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Fetch Operations
    
    func fetchNotifications() async {
        await notificationService.fetchNotifications()
    }
    
    func fetchUnreadCount() async {
        await notificationService.fetchUnreadCount()
    }
    
    // MARK: - Mark as Read
    
    func markAsRead(_ notification: Notification) async {
        await notificationService.markAsRead(notification)
    }
    
    func markAllAsRead() async {
        await notificationService.markAllAsRead()
    }
    
    // MARK: - Filtering
    
    func notifications(ofType type: NotificationType) -> [Notification] {
        notifications.filter { $0.type == type }
    }
    
    var unreadNotifications: [Notification] {
        notifications.filter { !$0.isRead }
    }
    
    var geofenceViolations: [Notification] {
        notifications.filter { $0.type == .geofenceViolation }
    }
    
    // MARK: - Realtime
    
    func subscribeToNotifications() async {
        await notificationService.subscribeToNotifications()
    }
    
    func unsubscribe() async {
        await notificationService.unsubscribe()
    }
}
