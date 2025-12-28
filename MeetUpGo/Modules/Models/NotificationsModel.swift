//
//  NotificationsModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 7.10.2025.
//

import Firebase

struct NotificationsModel {
    let notificationID: String
    let eventID: String
    var isRead: Bool
    let message: String
    let timestamp: Timestamp
    let type: String
    let receiverID: String
    let senderID: String
    let eventName: String?
    let eventImageUrl: String?
}
