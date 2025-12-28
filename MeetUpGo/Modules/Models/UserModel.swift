//
//  UserModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 3.09.2025.
//

import Firebase

struct UserModel: Codable {
    let userID: String
    var name: String
    var surname: String
    let email: String
    var phoneNumber: String
    var imageUrl: String
    let createdAt: Date
    
    var dictionary: [String: Any] {
        return [
            "userID": userID,
            "name": name,
            "surname": surname,
            "email": email,
            "phoneNumber": phoneNumber,
            "imageUrl": imageUrl,
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}
