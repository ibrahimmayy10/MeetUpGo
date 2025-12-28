//
//  ServiceCreatedEvents.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 20.09.2025.
//

import Firebase
import CoreLocation

enum ServiceCreatedEventsError: Error, LocalizedError {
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

protocol ServiceParticipatedEventsProtocol {
    func fetchJoinedEvents(completion: @escaping (Result<[EventModel], ServiceCreatedEventsError>) -> Void)
    func searchEvents(query: String, completion: @escaping (Result<[EventModel], ServiceCreatedEventsError>) -> Void)
}

final class ServiceParticipatedEvents: ServiceParticipatedEventsProtocol {
    private enum Constants {
        static let eventsCollection = "Events"
        static let eventDateField = "eventDate"
        static let eventCategoryField = "eventCategory"
        static let userIDField = "userID"
        static let eventNameField = "eventName"
        static let eventDescriptionField = "eventDescription"
        static let eventLocationField = "eventLocation"
        static let eventParticipantsField = "participants"
        static let searchQueryMinLength = 2
        static let maxEventsLimit = 100
    }
    
    private let firestore: Firestore
    private let auth: Auth
    private var cachedEvents: [EventModel] = []
    private var lastUpdateTime: Date?
    
    init(firestore: Firestore = Firestore.firestore(), auth: Auth = Auth.auth()) {
        self.firestore = firestore
        self.auth = auth
    }
    
    func fetchJoinedEvents(completion: @escaping (Result<[EventModel], ServiceCreatedEventsError>) -> Void) {
        guard let userID = auth.currentUser?.uid else {
            completion(.failure(.authenticationError))
            return
        }
        
        firestore.collection(Constants.eventsCollection)
            .whereField(Constants.eventParticipantsField, arrayContains: userID)
            .order(by: Constants.eventDateField, descending: false)
            .limit(to: Constants.maxEventsLimit)
            .getDocuments { [weak self] snapshot, error in
                if let error = error {
                    self?.handleFirestoreError(error, completion: completion)
                    return
                }
                
                guard let documents = snapshot?.documents, !documents.isEmpty else {
                    completion(.failure(.noEventsFound))
                    return
                }
                
                self?.parseEvents(from: documents, completion: completion)
            }
    }
    
    func searchEvents(query: String, completion: @escaping (Result<[EventModel], ServiceCreatedEventsError>) -> Void) {
        guard query.count >= Constants.searchQueryMinLength else {
            completion(.success(cachedEvents))
            return
        }
        
        guard !cachedEvents.isEmpty else {
            fetchJoinedEvents { result in
                switch result {
                case .success(let events):
                    let filteredEvents = self.filterEvents(events, with: query)
                    completion(.success(filteredEvents))
                case .failure(let error):
                    completion(.failure(error))
                }
            }
            return
        }
        
        let filteredEvents = filterEvents(cachedEvents, with: query)
        completion(.success(filteredEvents))
    }
    
    private func parseEvents(from documents: [QueryDocumentSnapshot], completion: @escaping (Result<[EventModel], ServiceCreatedEventsError>) -> Void) {
        var events: [EventModel] = []
        
        for document in documents {
            do {
                let event = try parseEventFromDocument(document)
                events.append(event)
            } catch {
                continue
            }
        }
        
        if events.isEmpty {
            completion(.failure(.noEventsFound))
        } else {
            cachedEvents = events
            lastUpdateTime = Date()
            completion(.success(events))
        }
    }
    
    private func parseEventFromDocument(_ document: QueryDocumentSnapshot) throws -> EventModel {
        let data = document.data()
        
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
            eventID: document.documentID,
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
    
    private func filterEvents(_ events: [EventModel], with query: String) -> [EventModel] {
        let lowercasedQuery = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        return events.filter { event in
            event.eventName.lowercased().contains(lowercasedQuery) ||
            event.eventDescription.lowercased().contains(lowercasedQuery) ||
            event.address.lowercased().contains(lowercasedQuery) ||
            event.placeName.lowercased().contains(lowercasedQuery) ||
            event.eventCategory.lowercased().contains(lowercasedQuery)
        }
    }
    
    private func handleFirestoreError<T>(_ error: Error, completion: @escaping (Result<T, ServiceCreatedEventsError>) -> Void) {
        if let firestoreError = error as NSError? {
            switch firestoreError.code {
            case FirestoreErrorCode.notFound.rawValue:
                completion(.failure(.networkError))
            case FirestoreErrorCode.unauthenticated.rawValue:
                completion(.failure(.authenticationError))
            default:
                completion(.failure(.unknownError(error.localizedDescription)))
            }
        } else {
            completion(.failure(.unknownError(error.localizedDescription)))
        }
    }
    
    func clearCache() {
        cachedEvents.removeAll()
        lastUpdateTime = nil
    }
}
