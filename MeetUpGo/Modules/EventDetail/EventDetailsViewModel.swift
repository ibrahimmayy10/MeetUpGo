//
//  EventDetailsViewModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 19.09.2025.
//

import Firebase

enum EventDetailsError: Error, LocalizedError {
    case userNotAuthenticated
    case eventNotFound
    case eventCapacityFull
    case requestAlreadyPending
    case networkError(String)
    case unknownError
    
    var errorDescription: String? {
        switch self {
        case .userNotAuthenticated:
            return "Giriş yapmanız gerekmektedir"
        case .eventNotFound:
            return "Etkinlik bulunamadı"
        case .eventCapacityFull:
            return "Etkinlik katılımcı kapasitesi dolmuştur"
        case .requestAlreadyPending:
            return "Zaten bekleyen bir katılım isteğiniz var"
        case .networkError(let message):
            return message
        case .unknownError:
            return "Bilinmeyen bir hata oluştu"
        }
    }
}

enum ParticipationStatus {
    case notParticipant
    case requestPending
    case approved
}

enum JoinEventResult {
    case requestSent
    case requestCancelled
    case left
    case error(EventDetailsError)
}

protocol EventDetailsViewModelProtocol: AnyObject {
    func eventJoinStatusChanged(_ result: JoinEventResult)
    func eventDataUpdated()
    func participationStatusChanged(_ status: ParticipationStatus)
}

final class EventDetailsViewModel {
    weak var delegate: EventDetailsViewModelProtocol?
    private let firestore = Firestore.firestore()
    private var eventListener: ListenerRegistration?
    
    func sendJoinRequest(eventID: String, receiverID: String, eventName: String, eventImageUrl: String) {
        guard let userID = Auth.auth().currentUser?.uid else {
            delegate?.eventJoinStatusChanged(.error(.userNotAuthenticated))
            return
        }
        
        let eventRef = firestore.collection("Events").document(eventID)
        
        firestore.runTransaction({ [weak self] (transaction, errorPointer) -> Any? in
            let document: DocumentSnapshot
            do {
                document = try transaction.getDocument(eventRef)
            } catch let error as NSError {
                errorPointer?.pointee = error
                return nil
            }
            
            guard document.exists, let data = document.data() else {
                errorPointer?.pointee = NSError(
                    domain: "EventError",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Etkinlik bulunamadı"]
                )
                return nil
            }
            
            var pendingRequests = data["pendingRequests"] as? [String] ?? []
            let participants = data["participants"] as? [String] ?? []
            let participantLimit = data["participantLimit"] as? Int
            
            if participants.contains(userID) {
                var updatedParticipants = participants
                updatedParticipants.removeAll { $0 == userID }
                transaction.updateData(["participants": updatedParticipants], forDocument: eventRef)
                return "left"
            }
            
            if pendingRequests.contains(userID) {
                pendingRequests.removeAll { $0 == userID }
                transaction.updateData(["pendingRequests": pendingRequests], forDocument: eventRef)
                return "requestCancelled"
            }
            
            if let limit = participantLimit, limit > 0, participants.count >= limit {
                errorPointer?.pointee = NSError(
                    domain: "EventError",
                    code: -2,
                    userInfo: [NSLocalizedDescriptionKey: "Etkinlik katılımcı kapasitesi dolmuştur"]
                )
                return nil
            }
            
            pendingRequests.append(userID)
            transaction.updateData(["pendingRequests": pendingRequests], forDocument: eventRef)
            return "requestSent"
            
        }) { [weak self] (result, error) in
            DispatchQueue.main.async {
                if let error = error {
                    let joinError: EventDetailsError
                    if error.localizedDescription.contains("katılımcı kapasitesi") {
                        joinError = .eventCapacityFull
                    } else if error.localizedDescription.contains("bulunamadı") {
                        joinError = .eventNotFound
                    } else {
                        joinError = .networkError(error.localizedDescription)
                    }
                    self?.delegate?.eventJoinStatusChanged(.error(joinError))
                } else if let result = result as? String {
                    switch result {
                    case "requestSent":
                        self?.delegate?.eventJoinStatusChanged(.requestSent)
                        self?.sendRequestNotification(to: userID, receiverID: receiverID, eventID: eventID, message: "notification_wants_to_join", type: "requests", eventName: eventName, eventImageUrl: eventImageUrl)
                    case "requestCancelled":
                        self?.delegate?.eventJoinStatusChanged(.requestCancelled)
                        self?.deleteRequestNotification(senderID: userID, receiverID: receiverID, eventID: eventID)
                    case "left":
                        self?.delegate?.eventJoinStatusChanged(.left)
                        self?.sendRequestNotification(to: userID, receiverID: receiverID, eventID: eventID, message: "notification_left_event", type: "other", eventName: eventName, eventImageUrl: eventImageUrl)
                    default:
                        self?.delegate?.eventJoinStatusChanged(.error(.unknownError))
                    }
                } else {
                    self?.delegate?.eventJoinStatusChanged(.error(.unknownError))
                }
            }
        }
    }
    
    private func sendRequestNotification(to senderID: String, receiverID: String, eventID: String, message: String, type: String, eventName: String, eventImageUrl: String) {
        let notificationRef = firestore.collection("Notifications").document()
        
        let notificationData: [String: Any] = [
            "notificationID": notificationRef.documentID,
            "receiverID": receiverID,
            "senderID": senderID,
            "eventID": eventID,
            "type": type,
            "message": message,
            "timestamp": Timestamp(date: Date()),
            "isRead": false,
            "eventName": eventName,
            "eventImageUrl": eventImageUrl
        ]
        
        notificationRef.setData(notificationData)
    }
    
    private func deleteRequestNotification(senderID: String, receiverID: String, eventID: String) {
        firestore.collection("Notifications")
            .whereField("senderID", isEqualTo: senderID)
            .whereField("receiverID", isEqualTo: receiverID)
            .whereField("eventID", isEqualTo: eventID)
            .whereField("type", isEqualTo: "requests")
            .getDocuments { (querySnapshot, error) in
                if let error = error {
                    print("Bildirim silme hatası: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = querySnapshot?.documents else { return }
                
                for document in documents {
                    document.reference.delete { error in
                        if let error = error {
                            print("Bildirim silinemedi: \(error.localizedDescription)")
                        } else {
                            print("Katılım isteği bildirimi başarıyla silindi")
                        }
                    }
                }
            }
    }
    
    func checkUserParticipationStatus(eventID: String, completion: @escaping (ParticipationStatus, Int, Int?) -> Void) {
        guard let userID = Auth.auth().currentUser?.uid else {
            completion(.notParticipant, 0, nil)
            return
        }
        
        let eventRef = firestore.collection("Events").document(eventID)
        
        eventRef.getDocument { (document, error) in
            guard let data = document?.data() else {
                completion(.notParticipant, 0, nil)
                return
            }
            
            let participants = data["participants"] as? [String] ?? []
            let pendingRequests = data["pendingRequests"] as? [String] ?? []
            let participantLimit = data["participantLimit"] as? Int
            
            let status: ParticipationStatus
            if participants.contains(userID) {
                status = .approved
            } else if pendingRequests.contains(userID) {
                status = .requestPending
            } else {
                status = .notParticipant
            }
            
            let validLimit = (participantLimit != nil && participantLimit! > 0) ? participantLimit : nil
            
            DispatchQueue.main.async {
                completion(status, participants.count, validLimit)
            }
        }
    }
    
    func startListeningForEventUpdates(eventID: String) {
        let eventRef = firestore.collection("Events").document(eventID)
        
        eventListener = eventRef.addSnapshotListener { [weak self] (document, error) in
            if let error = error {
                print("Event listener error: \(error.localizedDescription)")
                return
            }
            
            DispatchQueue.main.async {
                self?.delegate?.eventDataUpdated()
            }
        }
    }
    
    func stopListeningForEventUpdates() {
        eventListener?.remove()
        eventListener = nil
    }
    
    deinit {
        stopListeningForEventUpdates()
    }
}
