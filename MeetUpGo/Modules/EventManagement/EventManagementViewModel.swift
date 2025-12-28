//
//  EventManagementViewModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 3.10.2025.
//

import Foundation

enum ParticipantSortOption {
    case nameAscending
    case nameDescending
    case joinDateAscending
    case joinDateDescending
}

enum ParticipantApprovalResult {
    case success
    case capacityFull
    case participantNotFound
    case error(ServiceEventManagementError)
}

protocol EventManagementViewModelProtocol: AnyObject {
    var delegate: EventManagementViewControllerProtocol? { get set }
    var participants: [ParticipantModel] { get }
    var filteredParticipants: [ParticipantModel] { get }
    var pendingRequests: [ParticipantModel] { get }
    var filteredPendingRequests: [ParticipantModel] { get }
    var isLoading: Bool { get }
    
    func loadParticipants(for eventID: String)
    func loadPendingRequests(for eventID: String)
    func searchParticipants(with query: String)
    func searchPengingRequests(with query: String)
    func clearSearch()
    func clearPendingSearch()
    func sortParticipants(by option: ParticipantSortOption)
    func removeParticipant(_ participant: ParticipantModel, from eventID: String)
    func approveParticipant(_ participant: ParticipantModel, for eventID: String, senderID: String, eventName: String, eventImageUrl: String)
    func rejectParticipant(_ participant: ParticipantModel, for eventID: String, senderID: String, eventName: String, eventImageUrl: String)
}

final class EventManagementViewModel: EventManagementViewModelProtocol {
    
    weak var delegate: EventManagementViewControllerProtocol?
    
    private(set) var participants: [ParticipantModel] = []
    private(set) var filteredParticipants: [ParticipantModel] = []
    private(set) var pendingRequests: [ParticipantModel] = []
    private(set) var filteredPendingRequests: [ParticipantModel] = []
    private(set) var isLoading: Bool = false
    private(set) var isSearching: Bool = false
    
    private var currentSearchQuery: String = ""
    private var currentSortOption: ParticipantSortOption = .joinDateDescending
    private let service: ServiceEventManagementProtocol
    
    private var eventStatistics: EventStatistics?
    
    private var activeLoadingTasks: Int = 0
    
    init(service: ServiceEventManagementProtocol = ServiceEventManagement()) {
        self.service = service
    }
    
    func loadParticipants(for eventID: String) {
        incrementLoadingTasks()
        
        service.fetchParticipants(for: eventID) { [weak self] result in
            DispatchQueue.main.async {
                self?.decrementLoadingTasks()
                
                switch result {
                case .success(let participants):
                    self?.handleParticipantsLoaded(participants, eventID: eventID)
                case .failure(let error):
                    self?.delegate?.participantLoadDidFail(with: error)
                }
            }
        }
    }
    
    func loadPendingRequests(for eventID: String) {
        incrementLoadingTasks()
        
        service.fetchPendingRequests(for: eventID) { [weak self] result in
            DispatchQueue.main.async {
                self?.decrementLoadingTasks()
                
                switch result {
                case .success(let requests):
                    self?.handlePendingRequestsLoaded(requests)
                case .failure(let error):
                    print(error)
                    self?.delegate?.pendingRequestsLoadDidFail(with: error)
                }
            }
        }
    }
    
    func searchParticipants(with query: String) {
        currentSearchQuery = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        isSearching = !currentSearchQuery.isEmpty
        updateFilteredParticipants()
        delegate?.participantsDidLoad(filteredParticipants)
    }
    
    func searchPengingRequests(with query: String) {
        currentSearchQuery = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        isSearching = !currentSearchQuery.isEmpty
        updateFilteredPendingRequests()
        delegate?.pendingRequestsDidLoad(filteredPendingRequests)
    }
    
    func clearSearch() {
        currentSearchQuery = ""
        isSearching = false
        updateFilteredParticipants()
        delegate?.participantsDidLoad(filteredParticipants)
    }
    
    func clearPendingSearch() {
        currentSearchQuery = ""
        isSearching = false
        updateFilteredPendingRequests()
        delegate?.pendingRequestsDidLoad(filteredPendingRequests)
    }
    
    func sortParticipants(by option: ParticipantSortOption) {
        currentSortOption = option
        updateFilteredParticipants()
        updateFilteredPendingRequests()
        delegate?.participantsDidLoad(filteredParticipants)
        delegate?.pendingRequestsDidLoad(filteredPendingRequests)
    }
    
    func removeParticipant(_ participant: ParticipantModel, from eventID: String) {
        guard !isLoading else { return }
        
        setLoading(true)
        
        service.removeParticipant(userID: participant.userID, from: eventID) { [weak self] result in
            DispatchQueue.main.async {
                self?.setLoading(false)
                
                switch result {
                case .success:
                    self?.handleParticipantRemoved(participant)
                case .failure(let error):
                    self?.delegate?.participantRemovalDidFail(with: error)
                }
            }
        }
    }
    
    func approveParticipant(_ participant: ParticipantModel, for eventID: String, senderID: String, eventName: String, eventImageUrl: String) {
        guard !isLoading else { return }
        
        setLoading(true)
        
        service.approveParticipant(senderID: senderID, receiverID: participant.userID, for: eventID, eventName: eventName, eventImageUrl: eventImageUrl) { [weak self] result in
            DispatchQueue.main.async {
                self?.setLoading(false)
                
                switch result {
                case .success:
                    self?.handleParticipantApproved(participant)
                case .failure(let error):
                    if error.localizedDescription.contains(NSLocalizedString("capacity", comment: "")) || error.localizedDescription.contains(NSLocalizedString("full", comment: "")) {
                        self?.delegate?.participantApprovalDidFail(.capacityFull)
                    } else {
                        self?.delegate?.participantApprovalDidFail(.error(error))
                    }
                }
            }
        }
    }
    
    func rejectParticipant(_ participant: ParticipantModel, for eventID: String, senderID: String, eventName: String, eventImageUrl: String) {
        guard !isLoading else { return }
        
        setLoading(true)
        
        service.rejectParticipant(senderID: senderID, receiverID: participant.userID, for: eventID, eventName: eventName, eventImageUrl: eventImageUrl) { [weak self] result in
            DispatchQueue.main.async {
                self?.setLoading(false)
                
                switch result {
                case .success:
                    self?.handleParticipantRejected(participant)
                case .failure(let error):
                    self?.delegate?.participantRejectionDidFail(with: error)
                }
            }
        }
    }
    
    private func handleParticipantsLoaded(_ participants: [ParticipantModel], eventID: String) {
        self.participants = participants
        updateFilteredParticipants()
        loadEventStatistics(eventID: eventID)
        delegate?.participantsDidLoad(filteredParticipants)
    }
    
    private func handlePendingRequestsLoaded(_ requests: [ParticipantModel]) {
        self.pendingRequests = requests
        updateFilteredPendingRequests()
        delegate?.pendingRequestsDidLoad(filteredPendingRequests)
    }
    
    private func handleParticipantRemoved(_ participant: ParticipantModel) {
        participants.removeAll { $0.userID == participant.userID }
        filteredParticipants.removeAll { $0.userID == participant.userID }
        updateEventStatistics(delta: -1)
        delegate?.participantDidRemove(participant)
    }
    
    private func handleParticipantApproved(_ participant: ParticipantModel) {
        pendingRequests.removeAll { $0.userID == participant.userID }
        filteredPendingRequests.removeAll { $0.userID == participant.userID }
        
        var approvedParticipant = participant
        approvedParticipant.joinedAt = Date()
        
        participants.append(approvedParticipant)
        updateFilteredParticipants()
        updateFilteredPendingRequests()
        updateEventStatistics(delta: 1)
        
        delegate?.participantDidApprove(approvedParticipant)
        delegate?.participantsDidLoad(filteredParticipants)
        delegate?.pendingRequestsDidLoad(filteredPendingRequests)
    }
    
    private func handleParticipantRejected(_ participant: ParticipantModel) {
        pendingRequests.removeAll { $0.userID == participant.userID }
        filteredPendingRequests.removeAll { $0.userID == participant.userID }
        
        delegate?.participantDidReject(participant)
        delegate?.pendingRequestsDidLoad(filteredPendingRequests)
    }
    
    private func updateFilteredParticipants() {
        var result = participants
        
        if isSearching && !currentSearchQuery.isEmpty {
            result = result.filter { participant in
                participant.fullName.lowercased().contains(currentSearchQuery) ||
                participant.email.lowercased().contains(currentSearchQuery)
            }
        }
        
        result = sortParticipants(result, by: currentSortOption)
        filteredParticipants = result
    }
    
    private func updateFilteredPendingRequests() {
        var result = pendingRequests
        
        if isSearching && !currentSearchQuery.isEmpty {
            result = result.filter { participant in
                participant.fullName.lowercased().contains(currentSearchQuery) ||
                participant.email.lowercased().contains(currentSearchQuery)
            }
        }
        
        result = sortParticipants(result, by: currentSortOption)
        filteredPendingRequests = result
    }
    
    private func sortParticipants(_ participants: [ParticipantModel], by option: ParticipantSortOption) -> [ParticipantModel] {
        switch option {
        case .nameAscending:
            return participants.sorted { $0.fullName.lowercased() < $1.fullName.lowercased() }
        case .nameDescending:
            return participants.sorted { $0.fullName.lowercased() > $1.fullName.lowercased() }
        case .joinDateAscending:
            return participants.sorted { $0.joinedAt < $1.joinedAt }
        case .joinDateDescending:
            return participants.sorted { $0.joinedAt > $1.joinedAt }
        }
    }
    
    private func updateEventStatistics(delta: Int) {
        guard let stats = eventStatistics else { return }
        
        let newTotal = stats.totalParticipants + delta
        let newAvailable: Int?
        
        if let limit = stats.participantLimit {
            newAvailable = limit - newTotal
        } else {
            newAvailable = nil
        }
        
        eventStatistics = EventStatistics(
            totalParticipants: newTotal,
            participantLimit: stats.participantLimit,
            availableSlots: newAvailable,
            joinRate: stats.joinRate
        )
        
        if let updatedStats = eventStatistics {
            delegate?.eventStatisticsDidUpdate(updatedStats)
        }
    }
        
    private func loadEventStatistics(eventID: String) {
        service.fetchEventStatictics(for: eventID) { [weak self] result in
            DispatchQueue.main.async {
                if case .success(let statistics) = result {
                    self?.eventStatistics = statistics
                    self?.delegate?.eventStatisticsDidUpdate(statistics)
                }
            }
        }
    }
        
    private func incrementLoadingTasks() {
        activeLoadingTasks += 1
        if activeLoadingTasks == 1 {
            setLoading(true)
        }
    }
    
    private func decrementLoadingTasks() {
        activeLoadingTasks -= 1
        if activeLoadingTasks <= 0 {
            activeLoadingTasks = 0
            setLoading(false)
        }
    }
    
    private func setLoading(_ loading: Bool) {
        isLoading = loading
        delegate?.loadingStateDidChange(isLoading: loading)
    }
}
