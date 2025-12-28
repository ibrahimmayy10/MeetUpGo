//
//  NotificationBadgeManager.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 10.10.2025.
//

import Foundation
import Firebase

class NotificationBadgeManager {
    static let shared = NotificationBadgeManager()
    
    static let badgeUpdateNotification = Notification.Name("BadgeUpdateNotification")
    static let badgeCountKey = "badgeCount"
    
    private let firestore: Firestore
    private let auth: Auth
    private var notificationListener: ListenerRegistration?
    
    private init(firestore: Firestore = Firestore.firestore(), auth: Auth = Auth.auth()) {
        self.firestore = firestore
        self.auth = auth
    }
    
    func updateBadge(count: Int) {
        NotificationCenter.default.post(
            name: NotificationBadgeManager.badgeUpdateNotification,
            object: nil,
            userInfo: [NotificationBadgeManager.badgeCountKey: count]
        )
    }
    
    func startListeningForBadgeUpdates() {
        guard let currentUserID = auth.currentUser?.uid else { return }
        
        stopListening()
        
        notificationListener = firestore.collection("Notifications")
            .whereField("receiverID", isEqualTo: currentUserID)
            .whereField("isRead", isEqualTo: false)
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("Badge güncelleme hatası: \(error.localizedDescription)")
                    return
                }
                
                let unreadCount = snapshot?.documents.count ?? 0
                self?.updateBadge(count: unreadCount)
            }
    }
    
    func stopListening() {
        notificationListener?.remove()
        notificationListener = nil
    }
    
    func fetchUnreadCount(completion: @escaping (Int) -> Void) {
        guard let currentUserID = auth.currentUser?.uid else {
            completion(0)
            return
        }
        
        firestore.collection("Notifications")
            .whereField("receiverID", isEqualTo: currentUserID)
            .whereField("isRead", isEqualTo: false)
            .getDocuments { snapshot, error in
                if let error = error {
                    print("Okunmamış bildirim sayısı alınamadı: \(error.localizedDescription)")
                    completion(0)
                    return
                }
                
                let count = snapshot?.documents.count ?? 0
                completion(count)
            }
    }
}
