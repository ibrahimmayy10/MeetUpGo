//
//  SignUpViewModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 2.09.2025.
//

import Firebase
import UIKit

enum SignUpError: Error, LocalizedError {
    case invalidEmail
    case emailAlreadyInUse
    case weakPassword
    case invalidPhoneNumber
    case networkError
    case imageUploadFailed
    case userCreationFailed
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidEmail:
            return NSLocalizedString("invalid_email_error", comment: "Invalid email error")
        case .emailAlreadyInUse:
            return NSLocalizedString("email_already_in_use", comment: "")
        case .weakPassword:
            return NSLocalizedString("weak_password", comment: "")
        case .invalidPhoneNumber:
            return NSLocalizedString("invalid_phone_number", comment: "")
        case .networkError:
            return NSLocalizedString("network_error", comment: "")
        case .imageUploadFailed:
            return NSLocalizedString("image_upload_failed", comment: "")
        case .userCreationFailed:
            return NSLocalizedString("user_creation_failed", comment: "")
        case .unknownError(let message):
            return message
        }
    }
}

protocol SignUpViewModelProtocol {
    func signUp(name: String, surname: String, phoneNumber: String, email: String, password: String, image: UIImage, completion: @escaping (Result<Void, SignUpError>) -> Void)
    func validateInput(name: String, surname: String, phoneNumber: String, email: String, password: String) -> SignUpError?
}

final class SignUpViewModel: SignUpViewModelProtocol {
    private enum Constants {
        static let imageCompressionQuality: CGFloat = 0.8
        static let minimumPasswordLength = 6
        static let minimumNameLength = 2
        static let minimumPhoneLength = 10
        static let storageURL = "gs://meetupgo-3fcd1.firebasestorage.app"
        static let usersCollection = "Users"
        static let userImagesPath = "user_images"
        static let imageFormat = "jpg"
        static let contentType = "image/jpeg"
    }
    
    private let firestore: Firestore
    private let storage: Storage
    private let auth: Auth
    

    private var isSignUpInProgress = false
    
    init(firestore: Firestore = Firestore.firestore(),
         storage: Storage = Storage.storage(url: Constants.storageURL),
         auth: Auth = Auth.auth()) {
        self.firestore = firestore
        self.storage = storage
        self.auth = auth
    }
    
    func signUp(name: String, surname: String, phoneNumber: String, email: String, password: String, image: UIImage, completion: @escaping (Result<Void, SignUpError>) -> Void) {
        if let validationError = validateInput(name: name, surname: surname, phoneNumber: phoneNumber, email: email, password: password) {
            completion(.failure(validationError))
            return
        }
        
        isSignUpInProgress = true
        
        createUserAccount(email: email, password: password) { [weak self] result in
            switch result {
            case .success(let user):
                self?.uploadImageAndCreateUser(user: user, name: name, surname: surname, phoneNumber: "+90\(phoneNumber)", email: email, image: image) { result in
                    self?.isSignUpInProgress = false
                    completion(result)
                }
            case .failure(let error):
                self?.isSignUpInProgress = false
                completion(.failure(error))
            }
        }
    }
    
    func validateInput(name: String, surname: String, phoneNumber: String, email: String, password: String) -> SignUpError? {
        guard name.trimmingCharacters(in: .whitespacesAndNewlines).count >= Constants.minimumNameLength else {
            return .userCreationFailed
        }
        
        guard surname.trimmingCharacters(in: .whitespacesAndNewlines).count >= Constants.minimumNameLength else {
            return .userCreationFailed
        }
        
        guard isValidEmail(email) else {
            return .invalidEmail
        }
        
        let cleanPhone = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanPhone.count >= Constants.minimumPhoneLength, isValidPhoneNumber(cleanPhone) else {
            return .invalidPhoneNumber
        }
        
        guard password.count >= Constants.minimumPasswordLength else {
            return .weakPassword
        }
        
        return nil
    }
    
    private func createUserAccount(email: String, password: String, completion: @escaping (Result<User, SignUpError>) -> Void) {
        auth.createUser(withEmail: email, password: password) { authResult, error in
            if let error = error {
                let signUpError = self.mapAuthError(error)
                completion(.failure(signUpError))
            } else if let user = authResult?.user {
                completion(.success(user))
            } else {
                completion(.failure(.userCreationFailed))
            }
        }
    }
    
    private func uploadImageAndCreateUser(user: User, name: String, surname: String, phoneNumber: String, email: String, image: UIImage, completion: @escaping (Result<Void, SignUpError>) -> Void) {
        
        uploadProfileImage(image: image, userID: user.uid) { [weak self] result in
            switch result {
            case .success(let imageURL):
                self?.createUserDocument(user: user, name: name, surname: surname, phoneNumber: phoneNumber, email: email, imageURL: imageURL, completion: completion)
            case .failure(let error):
                user.delete { deleteError in
                    if let deleteError = deleteError {
                        print("Failed to delete user after image upload failure: \(deleteError.localizedDescription)")
                    }
                }
                completion(.failure(error))
            }
        }
    }
    
    private func uploadProfileImage(image: UIImage, userID: String, completion: @escaping (Result<String, SignUpError>) -> Void) {
        guard let imageData = image.jpegData(compressionQuality: Constants.imageCompressionQuality) else {
            completion(.failure(.imageUploadFailed))
            return
        }
        
        let fileName = UUID().uuidString
        let imageRef = storage.reference().child("\(Constants.userImagesPath)/\(fileName).\(Constants.imageFormat)")
        
        let metadata = StorageMetadata()
        metadata.contentType = Constants.contentType
        
        imageRef.putData(imageData, metadata: metadata) { _, error in
            if let error = error {
                print("Image upload error: \(error.localizedDescription)")
                completion(.failure(.imageUploadFailed))
            } else {
                imageRef.downloadURL { url, error in
                    if let error = error {
                        print("Download URL error: \(error.localizedDescription)")
                        completion(.failure(.imageUploadFailed))
                    } else if let downloadURL = url {
                        completion(.success(downloadURL.absoluteString))
                    } else {
                        completion(.failure(.imageUploadFailed))
                    }
                }
            }
        }
    }
    
    private func createUserDocument(user: User, name: String, surname: String, phoneNumber: String, email: String, imageURL: String, completion: @escaping (Result<Void, SignUpError>) -> Void) {
        
        let userModel = UserModel(
            userID: user.uid,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            surname: surname.trimmingCharacters(in: .whitespacesAndNewlines),
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            phoneNumber: phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines),
            imageUrl: imageURL,
            createdAt: Date()
        )
        
        let userRef = firestore.collection(Constants.usersCollection).document(user.uid)
        
        userRef.setData(userModel.dictionary) { error in
            if let error = error {
                print("Firestore error: \(error.localizedDescription)")
                user.delete { deleteError in
                    if let deleteError = deleteError {
                        print("Failed to delete user after Firestore failure: \(deleteError.localizedDescription)")
                    }
                }
                completion(.failure(.userCreationFailed))
            } else {
                completion(.success(()))
            }
        }
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    private func isValidPhoneNumber(_ phone: String) -> Bool {
        let phoneRegex = "^[0-9]{10,15}$"
        let phonePredicate = NSPredicate(format: "SELF MATCHES %@", phoneRegex)
        return phonePredicate.evaluate(with: phone)
    }
    
    private func mapAuthError(_ error: Error) -> SignUpError {
        let nsError = error as NSError
        
        guard let errorCode = AuthErrorCode(rawValue: nsError.code) else {
            return .unknownError(error.localizedDescription)
        }
        
        switch errorCode {
        case .invalidEmail:
            return .invalidEmail
        case .emailAlreadyInUse:
            return .emailAlreadyInUse
        case .weakPassword:
            return .weakPassword
        case .networkError:
            return .networkError
        default:
            return .unknownError(error.localizedDescription)
        }
    }
}
