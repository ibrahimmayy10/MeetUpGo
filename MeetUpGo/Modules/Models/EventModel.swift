//
//  EventModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 12.09.2025.
//

import Firebase
import CoreLocation
import MapKit

class EventModel: NSObject {
    let eventID: String
    let userID: String
    let eventName: String
    let eventDescription: String
    let eventCategory: String
    let organizerName: String
    let phoneNumber: String
    let price: Double
    let isPaid: Bool
    let eventDate: Date
    let eventTime: Date
    let eventLocation: CLLocationCoordinate2D
    let address: String
    let placeName: String
    let imageUrl: String
    let participantLimit: Int
    let participants: [String]?
    
    init(eventID: String,
         userID: String,
         eventName: String,
         eventDescription: String,
         eventCategory: String,
         organizerName: String,
         phoneNumber: String,
         price: Double,
         isPaid: Bool,
         eventDate: Date,
         eventTime: Date,
         eventLocation: CLLocationCoordinate2D,
         address: String,
         placeName: String,
         imageUrl: String,
         participantLimit: Int,
         participants: [String]?) {
        
        self.eventID = eventID
        self.userID = userID
        self.eventName = eventName
        self.eventDescription = eventDescription
        self.eventCategory = eventCategory
        self.organizerName = organizerName
        self.phoneNumber = phoneNumber
        self.price = price
        self.isPaid = isPaid
        self.eventDate = eventDate
        self.eventTime = eventTime
        self.eventLocation = eventLocation
        self.address = address
        self.placeName = placeName
        self.imageUrl = imageUrl
        self.participantLimit = participantLimit
        self.participants = participants
        
        super.init()
    }
    
    var dictionary: [String: Any] {
        return [
            "eventID": eventID,
            "userID": userID,
            "eventName": eventName,
            "eventDescription": eventDescription,
            "eventCategory": eventCategory,
            "organizerName": organizerName,
            "phoneNumber": phoneNumber,
            "price": price,
            "isPaid": isPaid,
            "eventDate": Timestamp(date: eventDate),
            "eventTime": Timestamp(date: eventTime),
            "eventLocation": GeoPoint(latitude: eventLocation.latitude, longitude: eventLocation.longitude),
            "address": address,
            "placeName": placeName,
            "imageUrl": imageUrl,
            "participantLimit": participantLimit,
            "participants": participants
        ]
    }
    
    var startDateTime: Date {
        let calendar = Calendar.current
        return calendar.date(
            bySettingHour: calendar.component(.hour, from: eventTime),
            minute: calendar.component(.minute, from: eventTime),
            second: 0,
            of: eventDate
        ) ?? eventDate
    }
    
    var isPastEvent: Bool {
        return startDateTime < Date()
    }
    
    var timeUntilEvent: String {
        let timeInterval = startDateTime.timeIntervalSinceNow
        
        if timeInterval < 0 {
            return NSLocalizedString("past_event", comment: "")
        }
        
        let days = Int(timeInterval) / (24 * 3600)
        let hours = Int(timeInterval) % (24 * 3600) / 3600
        let minutes = Int(timeInterval) % 3600 / 60
        
        if days > 0 {
            return String(format: NSLocalizedString("days_left", comment: ""), days)
        } else if hours > 0 {
            return String(format: NSLocalizedString("hours_left", comment: ""), hours)
        } else if minutes > 0 {
            return String(format: NSLocalizedString("minutes_left", comment: ""), minutes)
        } else {
            return NSLocalizedString("starting_soon", comment: "")
        }
    }
}

extension EventModel: MKAnnotation {
    @objc dynamic var coordinate: CLLocationCoordinate2D {
        return eventLocation
    }
    
    @objc dynamic var title: String? {
        return eventName
    }
    
    @objc dynamic var subtitle: String? {
        return placeName
    }
}

class EventClusterAnnotation: MKClusterAnnotation {
    var events: [EventModel] = []
    
    var clusterTitle: String {
        return String(format: NSLocalizedString("cluster_title", comment: ""), memberAnnotations.count)
    }
    
    var clusterSubtitle: String {
        return NSLocalizedString("cluster_subtitle", comment: "")
    }
}
