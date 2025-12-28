//
//  NotificationDisplayModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 10.10.2025.
//

import Foundation

struct NotificationDisplayModel {
    var notification: NotificationsModel
    var senderInfo: UserModel?
    
    var isLoadingSender: Bool {
        return senderInfo == nil
    }
    
    var senderFullName: String {
        guard let info = senderInfo else { return "" }
        return "\(info.name) \(info.surname)"
    }
    
    var senderImageUrl: String {
        return senderInfo?.imageUrl ?? ""
    }
}
