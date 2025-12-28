//
//  ServiceEditProfile.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 23.10.2025.
//

import Firebase

enum ServiceEditProfileError: Error, LocalizedError {
    case networkError
    case dataParsingError
    case noUserFound
    case authenticationError
    case imageUploadFailed
    case invalidPhoneNumber
    case updateError
    case validationError(String)
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .networkError:
            return NSLocalizedString("network_error", comment: "")
        case .dataParsingError:
            return NSLocalizedString("data_parsing", comment: "")
        case .noUserFound:
            return NSLocalizedString("user_not_found_error", comment: "")
        case .authenticationError:
            return NSLocalizedString("authentication_error", comment: "")
        case .imageUploadFailed:
            return NSLocalizedString("image_upload_failed", comment: "")
        case .invalidPhoneNumber:
            return NSLocalizedString("invalid_phone_number", comment: "")
        case .updateError:
            return NSLocalizedString("update_error", comment: "")
        case .validationError(let message):
            return message
        case .unknownError(let message):
            return message
        }
    }
}

protocol ServiceEditProfileProtocol {
    func fetchUserInfo(completion: @escaping (Result<UserModel, ServiceEditProfileError>) -> Void)
}

final class ServiceEditProfile: ServiceEditProfileProtocol {
    private enum Constants {
        static let userCollection = "Users"
        static let userIDField = "userID"
    }
    
    private let firestore: Firestore
    private let auth: Auth
    
    init(firestore: Firestore = Firestore.firestore(), auth: Auth = Auth.auth()) {
        self.firestore = firestore
        self.auth = auth
    }
    
    func fetchUserInfo(completion: @escaping (Result<UserModel, ServiceEditProfileError>) -> Void) {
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
    
    private func handleSingleDocumentResponse(document: DocumentSnapshot?, error: Error?, completion: @escaping (Result<UserModel, ServiceEditProfileError>) -> Void) {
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
            if let serviceError = error as? ServiceEditProfileError {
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
            throw ServiceEditProfileError.dataParsingError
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
}
