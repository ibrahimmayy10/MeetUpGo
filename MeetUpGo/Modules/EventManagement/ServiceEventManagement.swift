//
//  ServiceEventManagement.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 3.10.2025.
//

import Firebase

enum ServiceEventManagementError: Error {
    case eventNotFound
    case requestNotFound
    case userNotFound
    case capacityFull
    
    var localizedDescription: String {
        switch self {
        case .eventNotFound:
            return NSLocalizedString("event_not_found_error", comment: "Event not found")
        case .requestNotFound:
            return NSLocalizedString("pending_request_not_found_error", comment: "Pending request not found")
        case .userNotFound:
            return NSLocalizedString("user_not_found_error", comment: "User not found")
        case .capacityFull:
            return NSLocalizedString("event_capacity_full_error", comment: "Event participant capacity is full")
        }
    }
}

protocol ServiceEventManagementProtocol {
    func fetchParticipants(for eventID: String, completion: @escaping (Result<[ParticipantModel], ServiceEventManagementError>) -> Void)
    func fetchPendingRequests(for eventID: String, completion: @escaping (Result<[ParticipantModel], ServiceEventManagementError>) -> Void)
    func fetchEventStatictics(for eventID: String, completion: @escaping (Result<EventStatistics, ServiceEventManagementError>) -> Void)
    func removeParticipant(userID: String, from eventID: String, completion: @escaping (Result<Void, ServiceEventManagementError>) -> Void)
    func approveParticipant(senderID: String, receiverID: String, for eventID: String, eventName: String, eventImageUrl: String, completion: @escaping (Result<Void, ServiceEventManagementError>) -> Void)
    func rejectParticipant(senderID: String, receiverID: String, for eventID: String, eventName: String, eventImageUrl: String, completion: @escaping (Result<Void, ServiceEventManagementError>) -> Void)
}

final class ServiceEventManagement: ServiceEventManagementProtocol {
    private enum Constants {
        static let usersCollection = "Users"
        static let eventsCollection = "Events"
        static let participantsField = "participants"
        static let participantLimitField = "participantLimit"
        static let pendingRequestsField = "pendingRequests"
        static let userIDField = "userID"
    }
    
    private let firestore: Firestore
    
    init(firestore: Firestore = Firestore.firestore()) {
        self.firestore = firestore
    }
    
    func fetchParticipants(for eventID: String, completion: @escaping (Result<[ParticipantModel], ServiceEventManagementError>) -> Void) {
        let eventRef = firestore.collection(Constants.eventsCollection).document(eventID)
        
        eventRef.getDocument { [weak self] document, error in
            if let _ = error {
                completion(.failure(.eventNotFound))
                return
            }
            
            guard let document = document, document.exists,
                  let data = document.data(),
                  let participantIDs = data[Constants.participantsField] as? [String] else {
                completion(.success([]))
                return
            }
            
            if participantIDs.isEmpty {
                completion(.success([]))
                return
            }
            
            self?.fetchParticipantDetails(participantIDs: participantIDs, completion: completion)
        }
    }
    
    func fetchPendingRequests(for eventID: String, completion: @escaping (Result<[ParticipantModel], ServiceEventManagementError>) -> Void) {
        let eventRef = firestore.collection(Constants.eventsCollection).document(eventID)
        
        eventRef.getDocument { document, error in
            if let _ = error {
                completion(.failure(.eventNotFound))
                return
            }
            
            guard let data = document?.data(),
                  let pendingIDs = data["pendingRequests"] as? [String] else {
                completion(.success([]))
                return
            }
            
            if pendingIDs.isEmpty {
                completion(.success([]))
                return
            }
            
            self.fetchParticipantDetails(participantIDs: pendingIDs, completion: completion)
        }
    }
    
    func removeParticipant(userID: String, from eventID: String, completion: @escaping (Result<Void, ServiceEventManagementError>) -> Void) {
        let eventRef = firestore.collection(Constants.eventsCollection).document(eventID)
        
        eventRef.updateData([
            Constants.participantsField: FieldValue.arrayRemove([userID])
        ]) { error in
            if let _ = error {
                completion(.failure(.eventNotFound))
            } else {
                completion(.success(()))
            }
        }
    }
    
    func approveParticipant(senderID: String, receiverID: String, for eventID: String, eventName: String, eventImageUrl: String, completion: @escaping (Result<Void, ServiceEventManagementError>) -> Void) {
        let eventRef = firestore.collection("Events").document(eventID)
        
        firestore.runTransaction({ (transaction, errorPointer) -> Any? in
            let document: DocumentSnapshot
            do {
                document = try transaction.getDocument(eventRef)
            } catch let error as NSError {
                errorPointer?.pointee = error
                return nil
            }
            
            guard let data = document.data() else {
                errorPointer?.pointee = NSError(
                    domain: "EventError",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("event_not_found_error", comment: "Event not found")]
                )
                return nil
            }
            
            var pendingRequests = data["pendingRequests"] as? [String] ?? []
            var participants = data["participants"] as? [String] ?? []
            let participantLimit = data["participantLimit"] as? Int
            
            guard pendingRequests.contains(receiverID) else {
                errorPointer?.pointee = NSError(
                    domain: "EventError",
                    code: -2,
                    userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("pending_request_not_found_error", comment: "Pending request not found")]
                )
                return nil
            }
            
            if let limit = participantLimit, limit > 0, participants.count >= limit {
                errorPointer?.pointee = NSError(
                    domain: "EventError",
                    code: -3,
                    userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("event_capacity_full_error", comment: "Event capacity full")]
                )
                return nil
            }
            
            pendingRequests.removeAll { $0 == receiverID }
            participants.append(receiverID)
            
            transaction.updateData([
                "pendingRequests": pendingRequests,
                "participants": participants
            ], forDocument: eventRef)
            
            return true
            
        }) { (_, error) in
            if let _ = error {
                completion(.failure(.requestNotFound))
            } else {
                self.sendApprovalNotification(to: senderID, receiverID: receiverID, eventID: eventID, eventName: eventName, eventImageUrl: eventImageUrl)
                completion(.success(()))
            }
        }
    }
        
    func rejectParticipant(senderID: String, receiverID: String, for eventID: String, eventName: String, eventImageUrl: String, completion: @escaping (Result<Void, ServiceEventManagementError>) -> Void) {
        let eventRef = firestore.collection("Events").document(eventID)
        
        firestore.runTransaction({ (transaction, errorPointer) -> Any? in
            let document: DocumentSnapshot
            do {
                document = try transaction.getDocument(eventRef)
            } catch let error as NSError {
                errorPointer?.pointee = error
                return nil
            }
            
            guard var pendingRequests = document.data()?["pendingRequests"] as? [String] else {
                errorPointer?.pointee = NSError(
                    domain: "EventError",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("pending_request_not_found_error", comment: "Pending request not found")]
                )
                return nil
            }
            
            pendingRequests.removeAll { $0 == receiverID }
            transaction.updateData(["pendingRequests": pendingRequests], forDocument: eventRef)
            return true
            
        }) { (_, error) in
            if let _ = error {
                completion(.failure(.requestNotFound))
            } else {
                self.sendRejectionNotification(to: senderID, receiverID: receiverID, eventID: eventID, eventName: eventName, eventImageUrl: eventImageUrl)
                completion(.success(()))
            }
        }
    }
    
    private func sendApprovalNotification(to senderID: String, receiverID: String, eventID: String, eventName: String, eventImageUrl: String) {
        let notificationRef = firestore.collection("Notifications").document()
        
        let notificationData: [String: Any] = [
            "notificationID": notificationRef.documentID,
            "receiverID": receiverID,
            "senderID": senderID,
            "eventID": eventID,
            "type": "approved",
            "message": "notification_request_approved",
            "timestamp": Timestamp(date: Date()),
            "isRead": false,
            "eventName": eventName,
            "eventImageUrl": eventImageUrl
        ]
        
        notificationRef.setData(notificationData)
    }
        
    private func sendRejectionNotification(to senderID: String, receiverID: String, eventID: String, eventName: String, eventImageUrl: String) {
        let notificationRef = firestore.collection("Notifications").document()
        
        let notificationData: [String: Any] = [
            "notificationID": notificationRef.documentID,
            "receiverID": receiverID,
            "senderID": senderID,
            "eventID": eventID,
            "type": "other",
            "message": "notification_request_rejected",
            "timestamp": Timestamp(date: Date()),
            "isRead": false,
            "eventName": eventName,
            "eventImageUrl": eventImageUrl
        ]
        
        notificationRef.setData(notificationData)
    }
    
    func fetchEventStatictics(for eventID: String, completion: @escaping (Result<EventStatistics, ServiceEventManagementError>) -> Void) {
        let eventRef = firestore.collection(Constants.eventsCollection).document(eventID)
        
        eventRef.getDocument { document, error in
            if let _ = error {
                completion(.failure(.eventNotFound))
                return
            }
            
            guard let document = document, document.exists, let data = document.data() else {
                completion(.failure(.eventNotFound))
                return
            }
            
            let participantIDs = data[Constants.participantsField] as? [String] ?? []
            let pendingRequests = data[Constants.pendingRequestsField] as? [String] ?? []
            let participantLimit = data[Constants.participantLimitField] as? Int
            
            let totalParticipants = participantIDs.count
            let totalRequests = participantIDs.count + pendingRequests.count
            var availableSlots: Int?
            
            if let limit = participantLimit, limit > 0 {
                availableSlots = max(0, limit - totalParticipants)
            } else {
                availableSlots = nil
            }
            
            let joinRate: Double
            if let limit = participantLimit, limit > 0 {
                joinRate = Double(totalParticipants) / Double(limit) * 100
            } else {
                joinRate = 0
            }
            
            let statistics = EventStatistics(
                totalParticipants: totalParticipants,
                participantLimit: participantLimit,
                availableSlots: availableSlots,
                joinRate: joinRate
            )
            
            completion(.success(statistics))
        }
    }
    
    private func fetchParticipantDetails(participantIDs: [String], completion: @escaping (Result<[ParticipantModel], ServiceEventManagementError>) -> Void) {
        let dispatchGroup = DispatchGroup()
        var participants: [ParticipantModel] = []
        var fetchError: ServiceAccountError?
        
        for userID in participantIDs {
            dispatchGroup.enter()
            
            firestore.collection(Constants.usersCollection).document(userID).getDocument { document, error in
                defer { dispatchGroup.leave() }
                
                if let _ = error {
                    fetchError = .networkError
                    return
                }
                
                guard let document = document, document.exists, let data = document.data() else { return }
                
                do {
                    let participant = try self.parseParticipant(from: data, userID: userID)
                    participants.append(participant)
                } catch {
                    fetchError = .dataParsingError
                }
            }
        }
        
        dispatchGroup.notify(queue: .main) {
            if let _ = fetchError {
                completion(.failure(.userNotFound))
            } else {
                participants.sort { $0.joinedAt > $1.joinedAt }
                completion(.success(participants))
            }
        }
    }
    
    private func parseParticipant(from data: [String: Any], userID: String) throws -> ParticipantModel {
        guard let name = data["name"] as? String,
              let surname = data["surname"] as? String,
              let email = data["email"] as? String,
              let phoneNumber = data["phoneNumber"] as? String,
              let imageUrl = data["imageUrl"] as? String else {
            throw ServiceAccountError.dataParsingError
        }
        
        let joinedAt: Date
        if let createdAtTimestamp = data["createdAt"] as? Timestamp {
            joinedAt = createdAtTimestamp.dateValue()
        } else {
            joinedAt = Date()
        }
        
        return ParticipantModel(
            userID: userID,
            name: name,
            surname: surname,
            email: email,
            phoneNumber: phoneNumber,
            imageUrl: imageUrl,
            joinedAt: joinedAt
        )
    }
}
