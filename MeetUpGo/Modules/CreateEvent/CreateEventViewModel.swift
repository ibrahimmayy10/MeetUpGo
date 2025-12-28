//
//  CreateEventViewModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 12.09.2025.
//

import Firebase
import UIKit
import CoreLocation

enum CreateEventError: Error, LocalizedError {
    case networkError
    case imageUploadFailed
    case eventCreationFailed
    case authenticationError
    case invalidPhoneNumber
    case validationError(String)
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .networkError:
            return NSLocalizedString("network_error", comment: "")
        case .imageUploadFailed:
            return NSLocalizedString("image_upload_failed", comment: "")
        case .eventCreationFailed:
            return NSLocalizedString("event_not_create", comment: "")
        case .validationError(let message):
            return message
        case .authenticationError:
            return NSLocalizedString("authentication_error", comment: "")
        case .invalidPhoneNumber:
            return NSLocalizedString("invalid_phone_number", comment: "")
        case .unknownError(let message):
            return message
        }
    }
}

protocol CreateEventViewModelProtocol {
    func createEvent(
        eventName: String,
        eventDescription: String,
        eventCategory: String,
        eventDate: Date,
        eventTime: Date,
        location: CLLocationCoordinate2D,
        address: String,
        placeName: String,
        organizerName: String,
        phoneNumber: String,
        isPaid: Bool,
        price: Double,
        participantLimit: Int,
        participants: [String],
        image: UIImage,
        completion: @escaping (Result<Void, CreateEventError>) -> Void
    )
    
    func validateInput(
        eventName: String,
        eventDescription: String,
        eventCategory: String,
        eventDate: Date,
        eventTime: Date,
        location: CLLocationCoordinate2D,
        address: String,
        placeName: String,
        organizerName: String,
        phoneNumber: String,
        image: UIImage) -> CreateEventError?
    
    func updateEvent(
        eventID: String,
        eventName: String,
        eventDescription: String,
        eventCategory: String,
        eventDate: Date,
        eventTime: Date,
        location: CLLocationCoordinate2D,
        address: String,
        placeName: String,
        organizerName: String,
        phoneNumber: String,
        isPaid: Bool,
        price: Double,
        participantLimit: Int,
        participants: [String],
        image: UIImage,
        currentImageUrl: String?,
        completion: @escaping (Result<Void, CreateEventError>) -> Void
    )
}

final class CreateEventViewModel: CreateEventViewModelProtocol {
    private enum Constants {
        static let imageCompressionQuality: CGFloat = 0.8
        static let minimumNameLength = 2
        static let minimumDescriptionLength = 10
        static let minimumOrganizerNameLength = 2
        static let minimumPhoneLength = 10
        static let storageURL = "gs://meetupgo-3fcd1.firebasestorage.app"
        static let eventsCollection = "Events"
        static let eventImagesPath = "event_images"
        static let imageFormat = "jpg"
        static let contentType = "image/jpeg"
        static let maxImageSize: CGSize = CGSize(width: 1024, height: 1024)
    }
    
    private let firestore: Firestore
    private let storage: Storage
    private let auth: Auth
    
    init(firestore: Firestore = Firestore.firestore(),
         storage: Storage = Storage.storage(url: Constants.storageURL),
         auth: Auth = Auth.auth()) {
        self.firestore = firestore
        self.storage = storage
        self.auth = auth
    }
    
    func createEvent(eventName: String, eventDescription: String, eventCategory: String, eventDate: Date, eventTime: Date, location: CLLocationCoordinate2D, address: String, placeName: String, organizerName: String, phoneNumber: String, isPaid: Bool, price: Double, participantLimit: Int, participants: [String], image: UIImage, completion: @escaping (Result<Void, CreateEventError>) -> Void) {
        if let validationError = validateInput(eventName: eventName, eventDescription: eventDescription, eventCategory: eventCategory, eventDate: eventDate, eventTime: eventTime, location: location, address: address, placeName: placeName, organizerName: organizerName, phoneNumber: phoneNumber, image: image) {
            completion(.failure(validationError))
            return
        }
        
        guard auth.currentUser != nil else {
            completion(.failure(.authenticationError))
            return
        }
        
        uploadImageAndCreateEvent(eventName: eventName,
                                  eventDescription: eventDescription,
                                  eventCategory: eventCategory,
                                  eventDate: eventDate,
                                  eventTime: eventTime,
                                  location: location,
                                  address: address,
                                  placeName: placeName,
                                  organizerName: organizerName,
                                  phoneNumber: phoneNumber,
                                  isPaid: isPaid,
                                  price: price,
                                  participantLimit: participantLimit,
                                  participants: participants,
                                  image: image,
                                  completion: completion)
    }
    
    func validateInput(eventName: String, eventDescription: String, eventCategory: String, eventDate: Date, eventTime: Date, location: CLLocationCoordinate2D, address: String, placeName: String, organizerName: String, phoneNumber: String, image: UIImage) -> CreateEventError? {
        
        let trimmedName = eventName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedName.count >= Constants.minimumNameLength else {
            return .validationError(String(format: NSLocalizedString("event_name_character_long", comment: ""), Constants.minimumNameLength))
        }
        
        let trimmedDescription = eventDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedDescription.count >= Constants.minimumDescriptionLength else {
            return .validationError(String(format: NSLocalizedString("event_description_character_long", comment: ""), Constants.minimumDescriptionLength))
        }
        
        let trimmedOrganizer = organizerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedOrganizer.count >= Constants.minimumOrganizerNameLength else {
            return .validationError(String(format: NSLocalizedString("organizer_name_character_long", comment: ""), Constants.minimumOrganizerNameLength))
        }
        
        let trimmedPhoneNumber = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedPhoneNumber.count >= Constants.minimumPhoneLength else {
            return .validationError(NSLocalizedString("invalid_phone_number", comment: ""))
        }
        
        guard !eventCategory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .validationError(NSLocalizedString("please_select_category", comment: ""))
        }
        
        let calendar = Calendar.current
        let now = Date()
        let eventDateTime = calendar.date(
            bySettingHour: calendar.component(.hour, from: eventTime),
            minute: calendar.component(.minute, from: eventTime),
            second: 0,
            of: eventDate
        )
        
        guard let combinedDateTime = eventDateTime, combinedDateTime > now else {
            return .validationError(NSLocalizedString("event_date_future", comment: ""))
        }
        
        guard location.latitude != 0 || location.longitude != 0 else {
            return .validationError(NSLocalizedString("please_valid_location", comment: ""))
        }
        
        guard !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .validationError(NSLocalizedString("please_enter_address", comment: ""))
        }
        
        guard !placeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .validationError(NSLocalizedString("please_enter_place_name", comment: ""))
        }
        
        return nil
    }
    
    private func uploadImageAndCreateEvent(eventName: String, eventDescription: String, eventCategory: String, eventDate: Date, eventTime: Date, location: CLLocationCoordinate2D, address: String, placeName: String, organizerName: String, phoneNumber: String, isPaid: Bool, price: Double, participantLimit: Int, participants: [String], image: UIImage, completion: @escaping (Result<Void, CreateEventError>) -> Void) {
        
        let resizedImage = resizeImage(image: image, targetSize: Constants.maxImageSize)
        
        uploadEventImage(image: resizedImage) { [weak self] result in
            switch result {
            case .success(let imageUrl):
                self?.createEventDocument(eventName: eventName,
                                          eventDescription: eventDescription,
                                          eventCategory: eventCategory,
                                          eventDate: eventDate,
                                          eventTime: eventTime,
                                          location: location,
                                          address: address,
                                          placeName: placeName,
                                          organizerName: organizerName,
                                          phoneNumber: phoneNumber,
                                          isPaid: isPaid,
                                          price: price,
                                          participantLimit: participantLimit,
                                          participants: participants,
                                          imageUrl: imageUrl,
                                          completion: completion)
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    private func uploadEventImage(image: UIImage, completion: @escaping (Result<String, CreateEventError>) -> Void) {
        guard let imageData = image.jpegData(compressionQuality: Constants.imageCompressionQuality) else {
            completion(.failure(.imageUploadFailed))
            return
        }
        
        let fileName = "\(UUID().uuidString)_\(Date().timeIntervalSince1970)"
        let imageRef = storage.reference().child("\(Constants.eventImagesPath)/\(fileName).\(Constants.imageFormat)")
        
        let metadata = StorageMetadata()
        metadata.contentType = Constants.contentType
        metadata.customMetadata = ["uploadedAt": ISO8601DateFormatter().string(from: Date())]
        
        imageRef.putData(imageData, metadata: metadata) { _, error in
            if let error = error {
                completion(.failure(.imageUploadFailed))
            } else {
                imageRef.downloadURL { url, error in
                    if let error = error {
                        completion(.failure(.imageUploadFailed))
                    } else if let url = url {
                        completion(.success(url.absoluteString))
                    } else {
                        completion(.failure(.imageUploadFailed))
                    }
                }
            }
        }
    }
    
    private func createEventDocument(eventName: String, eventDescription: String, eventCategory: String, eventDate: Date, eventTime: Date, location: CLLocationCoordinate2D, address: String, placeName: String, organizerName: String, phoneNumber: String, isPaid: Bool, price: Double, participantLimit: Int, participants: [String], imageUrl: String, completion: @escaping (Result<Void, CreateEventError>) -> Void) {
        
        guard let currentUserID = auth.currentUser?.uid else {
            completion(.failure(.authenticationError))
            return
        }
        
        let eventRef = firestore.collection(Constants.eventsCollection).document()
        let eventModel = EventModel(
            eventID: eventRef.documentID,
            userID: currentUserID,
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
        
        eventRef.setData(eventModel.dictionary) { error in
            if let error = error {
                completion(.failure(.eventCreationFailed))
            } else {
                completion(.success(()))
            }
        }
    }
    
    private func resizeImage(image: UIImage, targetSize: CGSize) -> UIImage {
        let size = image.size
        
        let widthRatio  = targetSize.width  / size.width
        let heightRatio = targetSize.height / size.height
        
        let newSize: CGSize
        if widthRatio > heightRatio {
            newSize = CGSize(width: size.width * heightRatio, height: size.height * heightRatio)
        } else {
            newSize = CGSize(width: size.width * widthRatio, height: size.height * widthRatio)
        }
        
        if newSize.width >= size.width && newSize.height >= size.height {
            return image
        }
        
        let rect = CGRect(origin: .zero, size: newSize)
        
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: rect)
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return newImage ?? image
    }
}

extension CreateEventViewModel {
    func updateEvent(eventID: String, eventName: String, eventDescription: String, eventCategory: String, eventDate: Date, eventTime: Date, location: CLLocationCoordinate2D, address: String, placeName: String, organizerName: String, phoneNumber: String, isPaid: Bool, price: Double, participantLimit: Int, participants: [String], image: UIImage, currentImageUrl: String?, completion: @escaping (Result<Void, CreateEventError>) -> Void) {
        if let validationError = validateInput(
            eventName: eventName,
            eventDescription: eventDescription,
            eventCategory: eventCategory,
            eventDate: eventDate,
            eventTime: eventTime,
            location: location,
            address: address,
            placeName: placeName,
            organizerName: organizerName,
            phoneNumber: phoneNumber,
            image: image
        ) {
            completion(.failure(validationError))
            return
        }
        
        guard auth.currentUser != nil else {
            completion(.failure(.authenticationError))
            return
        }
        
        checkIfImageChanged(image: image, currentImageUrl: currentImageUrl) { [weak self] needsUpload in
            guard let self = self else { return }
            
            if needsUpload {
                self.uploadNewImageAndDeleteOld(
                    newImage: image,
                    oldImageUrl: currentImageUrl,
                    eventID: eventID,
                    eventName: eventName,
                    eventDescription: eventDescription,
                    eventCategory: eventCategory,
                    eventDate: eventDate,
                    eventTime: eventTime,
                    location: location,
                    address: address,
                    placeName: placeName,
                    organizerName: organizerName,
                    phoneNumber: phoneNumber,
                    isPaid: isPaid,
                    price: price,
                    participantLimit: participantLimit,
                    participants: participants,
                    completion: completion
                )
            } else {
                self.updateEventDocument(
                    eventID: eventID,
                    eventName: eventName,
                    eventDescription: eventDescription,
                    eventCategory: eventCategory,
                    eventDate: eventDate,
                    eventTime: eventTime,
                    location: location,
                    address: address,
                    placeName: placeName,
                    organizerName: organizerName,
                    phoneNumber: phoneNumber,
                    isPaid: isPaid,
                    price: price,
                    participantLimit: participantLimit,
                    participants: participants,
                    imageUrl: currentImageUrl ?? "",
                    completion: completion
                )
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
    
    private func uploadNewImageAndDeleteOld(
        newImage: UIImage,
        oldImageUrl: String?,
        eventID: String,
        eventName: String,
        eventDescription: String,
        eventCategory: String,
        eventDate: Date,
        eventTime: Date,
        location: CLLocationCoordinate2D,
        address: String,
        placeName: String,
        organizerName: String,
        phoneNumber: String,
        isPaid: Bool,
        price: Double,
        participantLimit: Int,
        participants: [String],
        completion: @escaping (Result<Void, CreateEventError>) -> Void
    ) {
        let resizedImage = resizeImage(image: newImage, targetSize: Constants.maxImageSize)
        
        uploadEventImage(image: resizedImage) { [weak self] result in
            guard let self = self else { return }
            
            switch result {
            case .success(let newImageUrl):
                if let oldImageUrl = oldImageUrl {
                    self.deleteOldImage(imageUrl: oldImageUrl)
                }
                
                self.updateEventDocument(
                    eventID: eventID,
                    eventName: eventName,
                    eventDescription: eventDescription,
                    eventCategory: eventCategory,
                    eventDate: eventDate,
                    eventTime: eventTime,
                    location: location,
                    address: address,
                    placeName: placeName,
                    organizerName: organizerName,
                    phoneNumber: phoneNumber,
                    isPaid: isPaid,
                    price: price,
                    participantLimit: participantLimit,
                    participants: participants,
                    imageUrl: newImageUrl,
                    completion: completion
                )
                
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    private func deleteOldImage(imageUrl: String) {
        guard let url = URL(string: imageUrl) else { return }
        
        let imagePath = url.lastPathComponent
        let imageRef = storage.reference().child("\(Constants.eventImagesPath)/\(imagePath)")
        
        imageRef.delete { error in
            if let error = error {
                print("Old image deletion error: \(error.localizedDescription)")
            } else {
                print("Old image deleted successfully")
            }
        }
    }
    
    private func updateEventDocument(
        eventID: String,
        eventName: String,
        eventDescription: String,
        eventCategory: String,
        eventDate: Date,
        eventTime: Date,
        location: CLLocationCoordinate2D,
        address: String,
        placeName: String,
        organizerName: String,
        phoneNumber: String,
        isPaid: Bool,
        price: Double,
        participantLimit: Int,
        participants: [String],
        imageUrl: String,
        completion: @escaping (Result<Void, CreateEventError>) -> Void
    ) {
        guard let currentUserID = auth.currentUser?.uid else {
            completion(.failure(.authenticationError))
            return
        }
        
        let eventRef = firestore.collection(Constants.eventsCollection).document(eventID)
        
        let updatedEventModel = EventModel(
            eventID: eventID,
            userID: currentUserID,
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
        
        eventRef.updateData(updatedEventModel.dictionary) { error in
            if let error = error {
                completion(.failure(.eventCreationFailed))
            } else {
                completion(.success(()))
            }
        }
    }
}
