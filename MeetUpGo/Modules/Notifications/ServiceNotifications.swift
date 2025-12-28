//
//  ServiceNotifications.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 7.10.2025.
//

import Firebase

enum ServiceNotificationsError: Error, LocalizedError {
    case networkError
    case dataParsingError
    case noNotificationsFound
    case authenticationError
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .networkError:
            return NSLocalizedString("network_error", comment: "Network error message")
        case .dataParsingError:
            return NSLocalizedString("data_parsing", comment: "Data parsing error message")
        case .noNotificationsFound:
            return NSLocalizedString("no_notifications_label", comment: "No notifications found message")
        case .authenticationError:
            return NSLocalizedString("authentication_error", comment: "Authentication error message")
        case .unknownError(let message):
            return message
        }
    }
}

protocol ServiceNotificationsProtocol {
    func fetchNotifications(completion: @escaping (Result<[NotificationsModel], ServiceNotificationsError>) -> Void)
    func fetchSenderInfo(senderID: String, completion: @escaping (Result<UserModel, ServiceNotificationsError>) -> Void)
    func clearCache()
    func markNotificationAsRead(notificationID: String, completion: @escaping (Result<Void, ServiceNotificationsError>) -> Void)
}

final class ServiceNotifications: ServiceNotificationsProtocol {
    private enum Constants {
        static let notificationsCollection = "Notifications"
        static let usersCollection = "Users"
        static let userIDField = "receiverID"
        static let searchQueryMinLength = 2
    }
    
    private var cachedNotifications: [NotificationsModel] = []
    private var lastUpdateTime: Date?
    
    private let firestore: Firestore
    private let auth: Auth
    
    init(firestore: Firestore = Firestore.firestore(), auth: Auth = Auth.auth()) {
        self.firestore = firestore
        self.auth = auth
    }
    
    func clearCache() {
        cachedNotifications.removeAll()
        lastUpdateTime = nil
    }
    
    func markNotificationAsRead(notificationID: String, completion: @escaping (Result<Void, ServiceNotificationsError>) -> Void) {
        firestore.collection(Constants.notificationsCollection)
            .document(notificationID)
            .updateData(["isRead": true]) { error in
                if let error = error {
                    self.handleFirestoreError(error, completion: completion)
                    return
                }
                completion(.success(()))
            }
    }
    
    func fetchNotifications(completion: @escaping (Result<[NotificationsModel], ServiceNotificationsError>) -> Void) {
        guard let currentUserID = auth.currentUser?.uid else {
            completion(.failure(.authenticationError))
            return
        }
        
        firestore.collection(Constants.notificationsCollection)
            .whereField(Constants.userIDField, isEqualTo: currentUserID)
            .getDocuments { [weak self] snapshot, error in
                if let error = error {
                    self?.handleFirestoreError(error, completion: completion)
                    return
                }
                
                guard let documents = snapshot?.documents,
                      !documents.isEmpty else {
                    completion(.failure(.noNotificationsFound))
                    return
                }
                
                self?.parseNotifications(from: documents, completion: completion)
            }
    }
    
    func fetchSenderInfo(senderID: String, completion: @escaping (Result<UserModel, ServiceNotificationsError>) -> Void) {
        firestore.collection(Constants.usersCollection)
            .document(senderID)
            .getDocument { [weak self] snapshot, error in
                if let error = error {
                    self?.handleFirestoreError(error, completion: completion)
                    return
                }
                
                guard let data = snapshot?.data() else {
                    completion(.failure(.dataParsingError))
                    return
                }
                
                do {
                    let userInfo = try self?.parseUserInfo(from: data) ?? UserModel(
                        userID: "",
                        name: "",
                        surname: "",
                        email: "",
                        phoneNumber: "",
                        imageUrl: "",
                        createdAt: Date()
                    )
                    completion(.success(userInfo))
                } catch {
                    completion(.failure(.dataParsingError))
                }
            }
    }
    
    private func parseNotifications(from documents: [QueryDocumentSnapshot], completion: @escaping (Result<[NotificationsModel], ServiceNotificationsError>) -> Void) {
        var notifications: [NotificationsModel] = []
        
        for document in documents {
            do {
                let notification = try parseNotificationFromDocument(document)
                notifications.append(notification)
            } catch {
                print("Event parse error: \(error)")
                continue
            }
        }
        
        if notifications.isEmpty {
            completion(.failure(.noNotificationsFound))
        } else {
            cachedNotifications = notifications
            lastUpdateTime = Date()
            completion(.success(notifications))
        }
    }
    
    private func parseNotificationFromDocument(_ document: QueryDocumentSnapshot) throws -> NotificationsModel {
        let data = document.data()
        
        guard let receiverID = data["receiverID"] as? String,
              let senderID = data["senderID"] as? String,
              let notificatinID = data["notificationID"] as? String,
              let eventID = data["eventID"] as? String,
              let isRead = data["isRead"] as? Bool,
              let message = data["message"] as? String,
              let timestamp = data["timestamp"] as? Timestamp,
              let type = data["type"] as? String else {
            throw ServiceNotificationsError.dataParsingError
        }
        
        let eventName = data["eventName"] as? String
        let eventImageUrl = data["eventImageUrl"] as? String
                
        return NotificationsModel(
            notificationID: notificatinID,
            eventID: eventID,
            isRead: isRead,
            message: message,
            timestamp: timestamp,
            type: type,
            receiverID: receiverID,
            senderID: senderID,
            eventName: eventName,
            eventImageUrl: eventImageUrl
        )
    }
    
    private func parseUserInfo(from data: [String: Any]) throws -> UserModel {
        guard let name = data["name"] as? String,
              let surname = data["surname"] as? String,
              let userID = data["userID"] as? String,
              let phoneNumber = data["phoneNumber"] as? String,
              let email = data["email"] as? String,
              let imageUrl = data["imageUrl"] as? String,
              let createdAt = data["createdAt"] as? Timestamp else {
            throw ServiceNotificationsError.dataParsingError
        }
        
        return UserModel(
            userID: userID,
            name: name,
            surname: surname,
            email: email,
            phoneNumber: phoneNumber,
            imageUrl: imageUrl,
            createdAt: createdAt.dateValue()
        )
    }
    
    private func handleFirestoreError<T>(_ error: Error, completion: @escaping (Result<T, ServiceNotificationsError>) -> Void) {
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
}
