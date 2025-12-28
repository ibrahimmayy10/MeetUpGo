//
//  ServiceEvents.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 14.09.2025.
//

import Firebase
import CoreLocation

enum ServiceEventsError: Error, LocalizedError {
    case networkError
    case dataParsingError
    case noEventsFound
    case authenticationError
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .networkError:
            return NSLocalizedString("network_error", comment: "")
        case .dataParsingError:
            return NSLocalizedString("data_parsing", comment: "")
        case .noEventsFound:
            return NSLocalizedString("event_not_found_error", comment: "")
        case .authenticationError:
            return NSLocalizedString("user_not_authenticated_error", comment: "")
        case .unknownError(let message):
            return message
        }
    }
}

protocol ServiceEventsProtocol {
    func fetchUpcomingEvents(completion: @escaping (Result<[EventModel], ServiceEventsError>) -> Void)
    func fetchEventsByCategory(_ category: String, completion: @escaping (Result<[EventModel], ServiceEventsError>) -> Void)
    func fetchUserEvents(completion: @escaping (Result<[EventModel], ServiceEventsError>) -> Void)
    func searchEvents(query: String, completion: @escaping (Result<[EventModel], ServiceEventsError>) -> Void)
}

final class ServiceEvents: ServiceEventsProtocol {
    private enum Constants {
        static let eventsCollection = "Events"
        static let eventDateField = "eventDate"
        static let eventCategoryField = "eventCategory"
        static let userIDField = "userID"
        static let eventNameField = "eventName"
        static let eventDescriptionField = "eventDescription"
        static let maxEventsLimit = 50
        static let searchQueryMinLength = 2
    }
    
    private let firestore: Firestore
    private let auth: Auth
    
    init(firestore: Firestore = Firestore.firestore(), auth: Auth = Auth.auth()) {
        self.firestore = firestore
        self.auth = auth
    }
    
    func fetchUpcomingEvents(completion: @escaping (Result<[EventModel], ServiceEventsError>) -> Void) {
        let now = Date()
        
        firestore.collection(Constants.eventsCollection)
            .whereField(Constants.eventDateField, isGreaterThan: now)
            .order(by: Constants.eventDateField, descending: false)
            .limit(to: Constants.maxEventsLimit)
            .getDocuments { snapshot, error in
                self.handleEventsResponse(snapshot: snapshot, error: error, completion: completion)
            }
    }
    
    func fetchEventsByCategory(_ category: String, completion: @escaping (Result<[EventModel], ServiceEventsError>) -> Void) {
        let now = Date()
        
        firestore.collection(Constants.eventsCollection)
            .whereField(Constants.eventCategoryField, isEqualTo: category)
            .whereField(Constants.eventDateField, isGreaterThan: now)
            .order(by: Constants.eventDateField, descending: false)
            .limit(to: Constants.maxEventsLimit)
            .getDocuments { snapshot, error in
                self.handleEventsResponse(snapshot: snapshot, error: error, completion: completion)
            }
    }
    
    func fetchUserEvents(completion: @escaping (Result<[EventModel], ServiceEventsError>) -> Void) {
        guard let currentUserID = auth.currentUser?.uid else {
            completion(.failure(.authenticationError))
            return
        }
        
        firestore.collection(Constants.eventsCollection)
            .whereField(Constants.userIDField, isEqualTo: currentUserID)
            .order(by: Constants.eventDateField, descending: false)
            .getDocuments { snapshot, error in
                self.handleEventsResponse(snapshot: snapshot, error: error, completion: completion)
            }
    }
    
    func searchEvents(query: String, completion: @escaping (Result<[EventModel], ServiceEventsError>) -> Void) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard trimmedQuery.count >= Constants.searchQueryMinLength else {
            completion(.success([]))
            return
        }
        
        let now = Date()
        let searchQuery = trimmedQuery.lowercased()
        
        firestore.collection(Constants.eventsCollection)
            .whereField(Constants.eventDateField, isGreaterThan: now)
            .order(by: Constants.eventDateField, descending: false)
            .limit(to: Constants.maxEventsLimit)
            .getDocuments { snapshot, error in
                if let error = error {
                    print("Search events error: \(error.localizedDescription)")
                    completion(.failure(.networkError))
                    return
                }
                
                guard let snapshot = snapshot else {
                    completion(.failure(.noEventsFound))
                    return
                }
                
                do {
                    let allEvents = try self.parseEvents(from: snapshot)
                    
                    let filteredEvents = allEvents.filter { event in
                        event.eventName.lowercased().contains(searchQuery) ||
                        event.eventDescription.lowercased().contains(searchQuery) ||
                        event.eventCategory.lowercased().contains(searchQuery) ||
                        event.placeName.lowercased().contains(searchQuery)
                    }
                    
                    completion(.success(filteredEvents))
                } catch {
                    print("Parse search events error: \(error.localizedDescription)")
                    completion(.failure(.dataParsingError))
                }
            }
    }
    
    private func handleEventsResponse(snapshot: QuerySnapshot?, error: Error?, completion: @escaping (Result<[EventModel], ServiceEventsError>) -> Void) {
        if let error = error {
            print("Fetch events error: \(error.localizedDescription)")
            completion(.failure(.networkError))
            return
        }
        
        guard let snapshot = snapshot else {
            completion(.failure(.noEventsFound))
            return
        }
        
        guard !snapshot.documents.isEmpty else {
            completion(.failure(.noEventsFound))
            return
        }
        
        do {
            let events = try parseEvents(from: snapshot)
            if events.isEmpty {
                completion(.failure(.noEventsFound))
            } else {
                completion(.success(events))
            }
        } catch {
            print("Parse events error: \(error.localizedDescription)")
            completion(.failure(.dataParsingError))
        }
    }
    
    private func parseEvents(from snapshot: QuerySnapshot) throws -> [EventModel] {
        return snapshot.documents.compactMap { document in
            do {
                return try parseEventModel(from: document.data(), documentId: document.documentID)
            } catch {
                print("Failed to parse event with ID \(document.documentID): \(error)")
                return nil
            }
        }
    }
    
    private func parseEventModel(from data: [String: Any], documentId: String) throws -> EventModel {
        guard let userID = data["userID"] as? String,
              let eventName = data["eventName"] as? String,
              let eventDescription = data["eventDescription"] as? String,
              let eventCategory = data["eventCategory"] as? String,
              let eventDateTimestamp = data["eventDate"] as? Timestamp,
              let eventTimeTimestamp = data["eventTime"] as? Timestamp,
              let address = data["address"] as? String,
              let placeName = data["placeName"] as? String,
              let organizerName = data["organizerName"] as? String,
              let phoneNumber = data["phoneNumber"] as? String,
              let isPaid = data["isPaid"] as? Bool,
              let price = data["price"] as? Double,
              let imageUrl = data["imageUrl"] as? String,
              let participantLimit = data["participantLimit"] as? Int else {
            throw ServiceEventsError.dataParsingError
        }
        
        var latitude: Double
        var longitude: Double
        
        if let geoPoint = data["eventLocation"] as? GeoPoint {
            latitude = geoPoint.latitude
            longitude = geoPoint.longitude
        } else if let locationData = data["eventLocation"] as? [String: Any],
                  let lat = locationData["latitude"] as? Double,
                  let lng = locationData["longitude"] as? Double {
            latitude = lat
            longitude = lng
        } else {
            throw ServiceEventsError.dataParsingError
        }
        
        let eventDate = eventDateTimestamp.dateValue()
        let eventTime = eventTimeTimestamp.dateValue()
        let location = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        
        let participants = data["participants"] as? [String]
        
        return EventModel(
            eventID: documentId,
            userID: userID,
            eventName: eventName,
            eventDescription: eventDescription,
            eventCategory: eventCategory,
            organizerName: organizerName,
            phoneNumber: phoneNumber,
            price: price,
            isPaid: isPaid,
            eventDate: eventDate,
            eventTime: eventTime,
            eventLocation: location,
            address: address,
            placeName: placeName,
            imageUrl: imageUrl,
            participantLimit: participantLimit,
            participants: participants
        )
    }
}
