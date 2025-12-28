import Firebase
import CoreLocation

enum NotificationFilter: Int, CaseIterable {
    case requests = 0
    case approved = 1
    case other = 2
    
    var title: String {
        switch self {
        case .requests: return NSLocalizedString("notifications_requests_segment", comment: "Requests filter")
        case .approved: return NSLocalizedString("notifications_approvals_segment", comment: "Approved filter")
        case .other: return NSLocalizedString("notifications_other_segment", comment: "Other filter")
        }
    }
    
    func matches(type: String) -> Bool {
        switch self {
        case .requests:
            return type == "requests"
        case .approved:
            return type == "approved"
        case .other:
            return type != "requests" && type != "approved"
        }
    }
}

protocol NotificationsViewModelProtocol: AnyObject {
    var delegate: NotificationsViewControllerProtocol? { get set }
    var displayNotifications: [NotificationDisplayModel] { get }
    var isLoading: Bool { get }
    
    func loadNotifications()
    func filterNotifications(by filterIndex: Int)
    func getDisplayModel(at index: Int) -> NotificationDisplayModel?
    func refreshNotifications()
    func markUnreadNotificationsAsRead(for filter: NotificationFilter)
    func getUnreadCount(for filter: NotificationFilter) -> Int
    func getAllNotifications() -> [NotificationDisplayModel]
    func fetchEvents(eventID: String, completion: @escaping (Result<EventModel, ServiceNotificationsError>) -> Void)
    func searchNotifications(with query: String)
}

final class NotificationsViewModel: NotificationsViewModelProtocol {
    
    weak var delegate: NotificationsViewControllerProtocol?
    
    private(set) var isLoading: Bool = false
    private(set) var displayNotifications: [NotificationDisplayModel] = []
    var allNotifications: [NotificationDisplayModel] = []
    private var currentFilter: NotificationFilter = .requests
    private var searchQuery: String = ""
    
    private let notificationsService: ServiceNotificationsProtocol
    
    init(notificationsService: ServiceNotificationsProtocol = ServiceNotifications()) {
        self.notificationsService = notificationsService
    }
    
    func searchNotifications(with query: String) {
        searchQuery = query.trimmingCharacters(in: .whitespaces)
        applyCurrentFilter()
    }
    
    func fetchEvents(eventID: String, completion: @escaping (Result<EventModel, ServiceNotificationsError>) -> Void) {
        Firestore.firestore().collection("Events")
            .document(eventID)
            .getDocument { document, error in
                if let error = error {
                    completion(.failure(.noNotificationsFound))
                    return
                }
                
                guard let document = document, let data = document.data() else {
                    completion(.failure(.dataParsingError))
                    return
                }
                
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
                    completion(.failure(.noNotificationsFound))
                    return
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
                    completion(.failure(.dataParsingError))
                    return
                }
                
                let eventDate = eventDateTimestamp.dateValue()
                let eventTime = eventTimeTimestamp.dateValue()
                let location = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
                
                let participants = data["participants"] as? [String]
                
                let event = EventModel(
                    eventID: eventID,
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
                
                completion(.success(event))
            }
    }
    
    func getUnreadCount(for filter: NotificationFilter) -> Int {
        let filteredNotifications = allNotifications.filter { displayModel in
            filter.matches(type: displayModel.notification.type)
        }
        
        return filteredNotifications.filter { !$0.notification.isRead }.count
    }

    func getAllNotifications() -> [NotificationDisplayModel] {
        return allNotifications
    }
    
    func markUnreadNotificationsAsRead(for filter: NotificationFilter) {
        let filteredUnreadNotifications = allNotifications.filter {
            filter.matches(type: $0.notification.type) && !$0.notification.isRead
        }
        
        for notification in filteredUnreadNotifications {
            notificationsService.markNotificationAsRead(notificationID: notification.notification.notificationID) { [weak self] result in
                DispatchQueue.main.async {
                    switch result {
                    case .success():
                        if let index = self?.allNotifications.firstIndex(where: { $0.notification.notificationID == notification.notification.notificationID }) {
                            self?.allNotifications[index].notification.isRead = true
                        }
                        
                        if let displayIndex = self?.displayNotifications.firstIndex(where: { $0.notification.notificationID == notification.notification.notificationID }) {
                            self?.displayNotifications[displayIndex].notification.isRead = true
                            self?.delegate?.notificationDidMarkAsRead(at: displayIndex)
                        }
                        
                        self?.delegate?.badgesNeedUpdate()
                        
                    case .failure(let error):
                        print("Bildirim okundu olarak işaretlenemedi: \(error.localizedDescription)")
                    }
                }
            }
        }
    }
    
    func loadNotifications() {
        guard !isLoading else { return }
        
        setLoading(true)
        
        notificationsService.fetchNotifications { [weak self] result in
            DispatchQueue.main.async {
                self?.setLoading(false)
                
                switch result {
                case .success(let notifications):
                    self?.handleNotificationsLoaded(notifications)
                case .failure(let error):
                    self?.delegate?.notificationsLoadDidFail(with: error)
                }
            }
        }
    }
    
    func refreshNotifications() {
        if let service = notificationsService as? ServiceNotifications {
            service.clearCache()
        }
        loadNotifications()
    }
    
    func filterNotifications(by filterIndex: Int) {
        guard let filter = NotificationFilter(rawValue: filterIndex) else { return }
        currentFilter = filter
        applyCurrentFilter()
    }
    
    func getDisplayModel(at index: Int) -> NotificationDisplayModel? {
        guard index >= 0 && index < displayNotifications.count else { return nil }
        return displayNotifications[index]
    }
    
    private func handleNotificationsLoaded(_ notifications: [NotificationsModel]) {
        allNotifications = notifications.map { NotificationDisplayModel(notification: $0, senderInfo: nil) }
        applyCurrentFilter()
        
        for (index, notification) in notifications.enumerated() {
            fetchAndUpdateSenderInfo(for: notification.senderID, at: index)
        }
    }
    
    private func applyCurrentFilter() {
        var filteredNotifications = allNotifications.filter { displayModel in
            currentFilter.matches(type: displayModel.notification.type)
        }
        
        if !searchQuery.isEmpty {
            let lowercasedQuery = searchQuery.lowercased()
            filteredNotifications = filteredNotifications.filter { displayModel in
                let messageMatches = displayModel.notification.message.lowercased().contains(lowercasedQuery)
                let senderNameMatches = displayModel.senderFullName.lowercased().contains(lowercasedQuery)
                let eventNameMatches = displayModel.notification.eventName?.lowercased().contains(lowercasedQuery) ?? false
                
                return messageMatches || senderNameMatches || eventNameMatches
            }
        }
        
        displayNotifications = filteredNotifications.sorted {
            $0.notification.timestamp.dateValue() > $1.notification.timestamp.dateValue()
        }
        
        delegate?.notificationsDidLoad()
    }
    
    private func fetchAndUpdateSenderInfo(for senderID: String, at index: Int) {
        notificationsService.fetchSenderInfo(senderID: senderID) { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self,
                      index < self.allNotifications.count else { return }
                
                switch result {
                case .success(let userInfo):
                    self.allNotifications[index].senderInfo = userInfo
                    
                    if let displayIndex = self.displayNotifications.firstIndex(where: {
                        $0.notification.notificationID == self.allNotifications[index].notification.notificationID
                    }) {
                        self.displayNotifications[displayIndex].senderInfo = userInfo
                        self.delegate?.senderInfoDidUpdate(at: displayIndex)
                    }
                    
                case .failure(let error):
                    print("Sender info yüklenemedi: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func setLoading(_ loading: Bool) {
        isLoading = loading
        delegate?.loadingStateDidChange(isLoading: loading)
    }
}
