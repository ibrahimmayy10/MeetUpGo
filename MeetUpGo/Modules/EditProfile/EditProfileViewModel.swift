//
//  EditProfileViewModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 23.10.2025.
//

import Foundation
import UIKit
import Firebase

protocol EditProfileViewModelProtocol {
    var delegate: EditProfileViewControllerProtocol? { get set }
    var isLoading: Bool { get }
    
    func loadUserData()
    func updateUserInfo(name: String, surname: String, phoneNumber: String, image: UIImage, completion: @escaping (Result<Void, ServiceEditProfileError>) -> Void)
    func validateInput(name: String, surname: String, phoneNumber: String, image: UIImage) -> ServiceEditProfileError?
}

final class EditProfileViewModel: EditProfileViewModelProtocol {
    private enum Constants {
        static let imageCompressionQuality: CGFloat = 0.8
        static let minimumNameLength = 2
        static let minimumSurnameLength = 2
        static let minimumPhoneLength = 10
        static let maxImageSize = CGSize(width: 800, height: 800)
        static let storageURL = "gs://meetupgo-3fcd1.firebasestorage.app"
        static let usersCollection = "Users"
        static let userImagesPath = "user_images"
        static let imageFormat = "jpg"
        static let contentType = "image/jpeg"
    }
    
    weak var delegate: EditProfileViewControllerProtocol?
    
    var user: UserModel?
    private(set) var isLoading: Bool = false
    private let editProfileService: ServiceEditProfileProtocol
    
    private let firestore: Firestore
    private let storage: Storage
    private let auth: Auth
    
    init(editProfileService: ServiceEditProfileProtocol = ServiceEditProfile(), auth: Auth = Auth.auth(), firestore: Firestore = Firestore.firestore(), storage: Storage = Storage.storage(url: Constants.storageURL)) {
        self.editProfileService = editProfileService
        self.auth = auth
        self.firestore = firestore
        self.storage = storage
    }
    
    func loadUserData() {
        guard !isLoading else { return }
        
        setLoading(true)
        
        editProfileService.fetchUserInfo { [weak self] result in
            switch result {
            case .success(let user):
                DispatchQueue.main.async {
                    self?.user = user
                    self?.delegate?.userLoadDidSucceed()
                    self?.delegate?.setUserInfo(user: user)
                    self?.setLoading(false)
                }
            case .failure(let error):
                DispatchQueue.main.async {
                    self?.delegate?.userLoadDidFail(with: error)
                    self?.setLoading(false)
                }
            }
        }
    }
    
    private func setLoading(_ loading: Bool) {
        isLoading = loading
        delegate?.loadingStateDidChange(isLoading: loading)
    }
}

extension EditProfileViewModel {
    func validateInput(name: String, surname: String, phoneNumber: String, image: UIImage) -> ServiceEditProfileError? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedName.count >= Constants.minimumNameLength else {
            return .validationError(String(format: NSLocalizedString("name_length", comment: ""), Constants.minimumNameLength))
        }
        
        let trimmedSurname = surname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedSurname.count >= Constants.minimumSurnameLength else {
            return .validationError(String(format: NSLocalizedString("surname_length", comment: ""), Constants.minimumSurnameLength))
        }
        
        let trimmedPhoneNumber = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedPhoneNumber.count >= Constants.minimumPhoneLength else {
            return .validationError(NSLocalizedString("invalid_phone_number", comment: ""))
        }
        
        return nil
    }
    
    func updateUserInfo(name: String, surname: String, phoneNumber: String, image: UIImage, completion: @escaping (Result<Void, ServiceEditProfileError>) -> Void) {
        if let validationError = validateInput(name: name, surname: surname, phoneNumber: phoneNumber, image: image) {
            completion(.failure(validationError))
            return
        }
        
        guard auth.currentUser != nil else {
            completion(.failure(.authenticationError))
            return
        }
        
        setLoading(true)
        
        checkIfImageChanged(image: image, currentImageUrl: user?.imageUrl) { [weak self] hasChanged in
            guard let self = self else { return }
            
            if hasChanged {
                self.uploadNewImageAndDeleteOld(name: name, surname: surname, phoneNumber: phoneNumber, image: image, completion: completion)
            } else {
                self.updateUserDocument(name: name, surname: surname, phoneNumber: phoneNumber, imageUrl: self.user?.imageUrl ?? "", completion: completion)
            }
        }
    }
    
    private func checkIfImageChanged(
        image: UIImage,
        currentImageUrl: String?,
        completion: @escaping (Bool) -> Void
    ) {
        guard let currentImageUrl = currentImageUrl,
              let url = URL(string: currentImageUrl) else {
            completion(true)
            return
        }
        
        DispatchQueue.global(qos: .userInitiated).async {
            guard let currentImageData = try? Data(contentsOf: url),
                  let currentImage = UIImage(data: currentImageData),
                  let newImageData = image.jpegData(compressionQuality: Constants.imageCompressionQuality),
                  let currentImageJpegData = currentImage.jpegData(compressionQuality: Constants.imageCompressionQuality) else {
                DispatchQueue.main.async {
                    completion(true)
                }
                return
            }
            
            let hasChanged = newImageData != currentImageJpegData
            DispatchQueue.main.async {
                completion(hasChanged)
            }
        }
    }
    
    private func uploadNewImageAndDeleteOld(name: String, surname: String, phoneNumber: String, image: UIImage, completion: @escaping (Result<Void, ServiceEditProfileError>) -> Void) {
        guard let currentUserID = auth.currentUser?.uid else {
            setLoading(false)
            completion(.failure(.authenticationError))
            return
        }
        
        let resizedImage = resizeImage(image: image, targetSize: Constants.maxImageSize)
        
        guard let imageData = resizedImage.jpegData(compressionQuality: Constants.imageCompressionQuality) else {
            setLoading(false)
            completion(.failure(.imageUploadFailed))
            return
        }
        
        let imageName = "\(currentUserID)_\(UUID().uuidString).\(Constants.imageFormat)"
        let imageRef = storage.reference().child("\(Constants.userImagesPath)/\(imageName)")
        
        let metadata = StorageMetadata()
        metadata.contentType = Constants.contentType
        
        imageRef.putData(imageData, metadata: metadata) { [weak self] metadata, error in
            guard let self = self else { return }
            
            if let error = error {
                self.setLoading(false)
                completion(.failure(.imageUploadFailed))
                return
            }
            
            imageRef.downloadURL { downloadURL, error in
                if let error = error {
                    self.setLoading(false)
                    completion(.failure(.imageUploadFailed))
                    return
                }
                
                guard let downloadURL = downloadURL else {
                    self.setLoading(false)
                    completion(.failure(.imageUploadFailed))
                    return
                }
                
                let imageUrlString = downloadURL.absoluteString
                
                self.updateUserDocument(name: name, surname: surname, phoneNumber: phoneNumber, imageUrl: imageUrlString) { result in
                    switch result {
                    case .success:
                        if let oldImageUrl = self.user?.imageUrl {
                            self.deleteOldImage(imageUrl: oldImageUrl)
                        }
                        
                        self.user?.name = name
                        self.user?.surname = surname
                        self.user?.phoneNumber = phoneNumber
                        self.user?.imageUrl = imageUrlString
                        
                        self.setLoading(false)
                        completion(.success(()))
                    case .failure(let error):
                        self.setLoading(false)
                        completion(.failure(error))
                    }
                }
            }
        }
    }
    
    private func deleteOldImage(imageUrl: String) {
        guard let url = URL(string: imageUrl) else { return }
        
        let imagePath = url.lastPathComponent
        let imageRef = storage.reference().child("\(Constants.userImagesPath)/\(imagePath)")
        
        imageRef.delete { error in
            if let error = error {
                print("Eski fotoğraf silme hatası: \(error.localizedDescription)")
            } else {
                print("Eski fotoğraf başarıyla silindi")
            }
        }
    }
    
    private func updateUserDocument(name: String, surname: String, phoneNumber: String, imageUrl: String, completion: @escaping (Result<Void, ServiceEditProfileError>) -> Void) {
        guard let currentUserID = auth.currentUser?.uid else {
            setLoading(false)
            completion(.failure(.authenticationError))
            return
        }
        
        let userRef = firestore.collection(Constants.usersCollection).document(currentUserID)
        
        let updateData: [String: Any] = [
            "name": name.trimmingCharacters(in: .whitespacesAndNewlines),
            "surname": surname.trimmingCharacters(in: .whitespacesAndNewlines),
            "phoneNumber": phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines),
            "imageUrl": imageUrl
        ]
        
        userRef.updateData(updateData) { [weak self] error in
            guard let self = self else { return }
            
            if let error = error {
                self.setLoading(false)
                completion(.failure(.updateError))
                return
            }
            
            self.user?.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            self.user?.surname = surname.trimmingCharacters(in: .whitespacesAndNewlines)
            self.user?.phoneNumber = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
            self.user?.imageUrl = imageUrl
            
            self.setLoading(false)
            completion(.success(()))
        }
    }
    
    private func resizeImage(image: UIImage, targetSize: CGSize) -> UIImage {
        let size = image.size
        
        let widthRatio  = targetSize.width  / size.width
        let heightRatio = targetSize.height / size.height
        
        let ratio = min(widthRatio, heightRatio)
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        
        let rect = CGRect(origin: .zero, size: newSize)
        
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: rect)
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return newImage ?? image
    }
}
