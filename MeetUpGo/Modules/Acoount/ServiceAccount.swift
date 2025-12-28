//
//  ServiceAccount.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 22.09.2025.
//

import Firebase
import CoreLocation

enum ServiceAccountError: Error, LocalizedError {
    case networkError
    case dataParsingError
    case noUserFound
    case noEventsFound
    case authenticationError
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .networkError:
            return NSLocalizedString("network_error", comment: "")
        case .dataParsingError:
            return NSLocalizedString("data_parsing", comment: "")
        case .noUserFound:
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

protocol ServiceAccountProtocol {
    func fetchUserInfo(completion: @escaping (Result<UserModel, ServiceAccountError>) -> Void)
    func fetchCreatedEvents(completion: @escaping (Result<[EventModel], ServiceAccountError>) -> Void)
    func deleteEvent(_ eventId: String, completion: @escaping (Result<Void, ServiceAccountError>) -> Void)
}

final class ServiceAccount: ServiceAccountProtocol {
    private enum Constants {
        static let userCollection = "Users"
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
    private let cacheTimeout: TimeInterval = 300
    
    init(firestore: Firestore = Firestore.firestore(), auth: Auth = Auth.auth()) {
        self.firestore = firestore
        self.auth = auth
    }
    
    func fetchCreatedEvents(completion: @escaping (Result<[EventModel], ServiceAccountError>) -> Void) {
        guard let userID = auth.currentUser?.uid else {
            completion(.failure(.authenticationError))
            return
        }
        
        if let lastUpdate = lastUpdateTime,
           Date().timeIntervalSince(lastUpdate) < cacheTimeout,
           !cachedEvents.isEmpty {
            completion(.success(cachedEvents))
            return
        }
        
        firestore.collection(Constants.eventsCollection)
            .whereField(Constants.userIDField, isEqualTo: userID)
            .order(by: Constants.eventDateField, descending: true)
            .limit(to: Constants.maxEventsLimit)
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
                    completion(.failure(.noEventsFound))
                    return
                }
                
                self?.parseEvents(from: documents, completion: completion)
            }
    }
    
    func deleteEvent(_ eventId: String, completion: @escaping (Result<Void, ServiceAccountError>) -> Void) {
        guard auth.currentUser != nil else {
            completion(.failure(.authenticationError))
            return
        }
        
        firestore.collection(Constants.eventsCollection)
            .document(eventId)
            .delete { [weak self] error in
                if let error = error {
                    self?.handleFirestoreError(error) { (result: Result<[EventModel], ServiceAccountError>) in
                        switch result {
                        case .success:
                            completion(.success(()))
                        case .failure(let error):
                            completion(.failure(error))
                        }
                    }
                    return
                }
                
                self?.cachedEvents.removeAll { $0.eventID == eventId }
                completion(.success(()))
            }
    }
    
    private func parseEvents(from documents: [QueryDocumentSnapshot], completion: @escaping (Result<[EventModel], ServiceAccountError>) -> Void) {
        var events: [EventModel] = []
        
        for document in documents {
            do {
                let event = try parseEventFromDocument(document)
                events.append(event)
            } catch {
                print("Event parse hatası: \(error)")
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
    
    private func handleFirestoreError<T>(_ error: Error, completion: @escaping (Result<T, ServiceAccountError>) -> Void) {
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
    
    func fetchUserInfo(completion: @escaping (Result<UserModel, ServiceAccountError>) -> Void) {
        guard let currentUserID = auth.currentUser?.uid else {
            completion(.failure(.authenticationError))
            return
        }
        
        firestore.collection(Constants.userCollection)
            .document(currentUserID)
            .getDocument { [weak self] document, error in
                self?.handleSingleDocumentResponse(document: document, error: error, completion: completion)
            }
    }
    
    private func handleSingleDocumentResponse(document: DocumentSnapshot?, error: Error?, completion: @escaping (Result<UserModel, ServiceAccountError>) -> Void) {
        if let error = error {
            completion(.failure(.networkError))
            return
        }
        
        guard let document = document, document.exists else {
            completion(.failure(.noUserFound))
            return
        }
        
        guard let data = document.data() else {
            completion(.failure(.dataParsingError))
            return
        }
        
        do {
            let userModel = try parseUserModel(from: data, documentID: document.documentID)
            completion(.success(userModel))
        } catch {
            if let serviceError = error as? ServiceAccountError {
                completion(.failure(serviceError))
            } else {
                completion(.failure(.dataParsingError))
            }
        }
    }
    
    private func parseUserModel(from data: [String: Any], documentID: String) throws -> UserModel {
        guard let userID = data["userID"] as? String,
              let email = data["email"] as? String,
              let createdAt = data["createdAt"] as? Timestamp,
              let imageUrl = data["imageUrl"] as? String,
              let name = data["name"] as? String,
              let surname = data["surname"] as? String,
              let phoneNumber = data["phoneNumber"] as? String else {
            throw ServiceAccountError.dataParsingError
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
        lastUpdateTime = nil
    }
}
