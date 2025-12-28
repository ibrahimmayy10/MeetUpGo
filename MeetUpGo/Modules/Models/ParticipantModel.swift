//
//  ParticipantModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 3.10.2025.
//

import Foundation

struct ParticipantModel {
    let userID: String
    let name: String
    let surname: String
    let email: String
    let phoneNumber: String
    let imageUrl: String
    var joinedAt: Date
    
    var fullName: String {
        return "\(name) \(surname)"
    }
}
