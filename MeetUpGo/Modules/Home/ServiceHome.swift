//
//  ServiceHome.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 17.09.2025.
//

import Firebase
import CoreLocation

enum ServiceHomeError: Error, LocalizedError {
    case networkError
    case dataParsingError
    case noUsersFound
    case noEventsFound
    case authenticationError
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .networkError:
            return NSLocalizedString("network_error", comment: "")
        case .dataParsingError:
            return NSLocalizedString("data_parsing", comment: "")
        case .noUsersFound:
            return NSLocalizedString("user_not_found_error", comment: "")
        case .noEventsFound:
            return NSLocalizedString("events_not_found_message", comment: "")
        case .authenticationError:
            return NSLocalizedString("authentication_error", comment: "")
        case .unknownError(let message):
            return message
        }
    }
}

protocol ServiceHomeProtocol {
    func fetchUserInfo(completion: @escaping (Result<UserModel, ServiceHomeError>) -> Void)
    func fetchEvents(completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void)
    func fetchPopularEvents(completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void)
    func searchEvents(query: String, completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void)
    func fetchUserParticipatedEvents(completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void)
}

final class ServiceHome: ServiceHomeProtocol {
    private enum Constants {
        static let usersCollection = "Users"
        static let eventsCollection = "Events"
        static let userIDField = "userID"
        static let participantsField = "participants"
        static let eventDateField = "eventDate"
        static let eventTimeField = "eventTime"
        static let searchQueryMinLength = 2
    }
    
    private let firestore: Firestore
    private let auth: Auth
    private var cachedEvents: [EventModel] = []
    private var cachedUserParticipatedEvents: [EventModel] = []
    private var lastUpdateTime: Date?
    private var lastUserEventsUpdateTime: Date?
    private let cacheTimeout: TimeInterval = 300
    
    init(firestore: Firestore = Firestore.firestore(), auth: Auth = Auth.auth()) {
        self.firestore = firestore
        self.auth = auth
    }
    
    func fetchUserParticipatedEvents(completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void) {
        guard let currentUserID = auth.currentUser?.uid else {
            completion(.failure(.authenticationError))
            return
        }
        
        if let lastUpdate = lastUserEventsUpdateTime ,
           Date().timeIntervalSince(lastUpdate) < cacheTimeout,
           !cachedUserParticipatedEvents.isEmpty {
            completion(.success(cachedUserParticipatedEvents))
            return
        }
        
        firestore.collection(Constants.eventsCollection)
            .whereField(Constants.participantsField, arrayContains: currentUserID)
            .order(by: Constants.eventDateField, descending: true)
            .getDocuments { [weak self] snapshot, error in
                if let error = error {
                    self?.handleFirestoreError(error, completion: completion)
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    completion(.failure(.noEventsFound))
                    return
                }
                
                if documents.isEmpty {
                    completion(.success([]))
                    return
                }
                
                self?.parseUserParticipatedEvents(from: documents, completion: completion)
            }
    }
    
    private func parseUserParticipatedEvents(from documents: [QueryDocumentSnapshot], completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void) {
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
            completion(.success([]))
        } else {
            cachedUserParticipatedEvents = events
            lastUserEventsUpdateTime = Date()
            completion(.success(events))
        }
    }
    
    func fetchEvents(completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void) {
        let now = Date()
        
        if let lastUpdate = lastUpdateTime,
           Date().timeIntervalSince(lastUpdate) < cacheTimeout,
           !cachedEvents.isEmpty {
            completion(.success(cachedEvents))
            return
        }
        
        firestore.collection(Constants.eventsCollection)
            .whereField(Constants.eventDateField, isGreaterThan: now)
            .order(by: Constants.eventDateField)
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
    
    func searchEvents(query: String, completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void) {
        guard query.count >= Constants.searchQueryMinLength else {
            completion(.success(cachedEvents))
            return  
        }
        
        guard !cachedEvents.isEmpty else {
            fetchEvents { result in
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
    
    func fetchPopularEvents(completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void) {
        fetchEvents { result in
            switch result {
            case .success(let events):
                let popularEvents = self.sortEventsByPopularity(events)
                completion(.success(popularEvents))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    func fetchUserInfo(completion: @escaping (Result<UserModel, ServiceHomeError>) -> Void) {
        guard let currentUser = auth.currentUser else {
            completion(.failure(.authenticationError))
            return
        }
        
        firestore.collection(Constants.usersCollection)
            .document(currentUser.uid)
            .getDocument { [weak self] document, error in
                self?.handleSingleDocumentResponse(document: document, error: error, completion: completion)
            }
    }
    
    private func handleSingleDocumentResponse(document: DocumentSnapshot?, error: Error?, completion: @escaping (Result<UserModel, ServiceHomeError>) -> Void) {
        if let error = error {
            completion(.failure(.networkError))
            return
        }
        
        guard let document = document, document.exists else {
            completion(.failure(.noUsersFound))
            return
        }
        
        guard let data = document.data() else {
            completion(.failure(.dataParsingError))
            return
        }
        
        do {
            let userModel = try parseUserModel(from: data, documentId: document.documentID)
            completion(.success(userModel))
        } catch {
            if let serviceError = error as? ServiceHomeError {
                completion(.failure(serviceError))
            } else {
                completion(.failure(.dataParsingError))
            }
        }
    }
    
    private func handleFirestoreError<T>(_ error: Error, completion: @escaping (Result<T, ServiceHomeError>) -> Void) {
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
    
    private func filterUpcomingEvents(_ events: [EventModel]) -> [EventModel] {
        let now = Date()
        
        return events.filter { event in
            let calendar = Calendar.current
            
            let eventDateComponents = calendar.dateComponents([.year, .month, .day], from: event.eventDate)
            
            let eventTimeComponents = calendar.dateComponents([.hour, .minute], from: event.eventTime)
            
            var combinedComponents = eventDateComponents
            combinedComponents.hour = eventTimeComponents.hour
            combinedComponents.minute = eventTimeComponents.minute
            
            guard let eventDateTime = calendar.date(from: combinedComponents) else {
                return false
            }
            
            return eventDateTime > now
        }
    }
    
    private func sortEventsByPopularity(_ events: [EventModel]) -> [EventModel] {
        guard !events.isEmpty else { return [] }
        let eventsWithParticipants = events.filter { event in
            let participantCount = event.participants?.count ?? 0
            return participantCount > 0
        }
        
        let sortedEvents = eventsWithParticipants.sorted { event1, event2 in
            let participants1Count = event1.participants?.count ?? 0
            let participants2Count = event2.participants?.count ?? 0
            
            if participants1Count != participants2Count {
                return participants1Count > participants2Count
            }
            
            return event1.eventDate < event2.eventDate
        }
        
        return sortedEvents
    }
    
    private func parseEvents(from documents: [QueryDocumentSnapshot], completion: @escaping (Result<[EventModel], ServiceHomeError>) -> Void) {
        var events: [EventModel] = []
        
        for document in documents {
            do {
                let event = try parseEventFromDocument(document)
                events.append(event)
            } catch {
                continue
            }
        }
        
        cachedEvents = events
        lastUpdateTime = Date()
        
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
    
    private func parseUserModel(from data: [String: Any], documentId: String) throws -> UserModel {
        guard let userID = data["userID"] as? String,
              let email = data["email"] as? String,
              let createdAt = data["createdAt"] as? Timestamp,
              let imageUrl = data["imageUrl"] as? String,
              let name = data["name"] as? String,
              let surname = data["surname"] as? String,
              let phoneNumber = data["phoneNumber"] as? String else {
            throw ServiceHomeError.dataParsingError
        }
        
        let createDate = createdAt.dateValue()
        
        return UserModel(
            userID: userID,
            name: name,
            surname: surname,
            email: email,
            phoneNumber: phoneNumber,
            imageUrl: imageUrl,
            createdAt: createDate
        )
    }
    
    func clearCache() {
        cachedEvents.removeAll()
        cachedUserParticipatedEvents.removeAll()
        lastUpdateTime = nil
        lastUserEventsUpdateTime = nil
    }
}
