//
//  AccountViewModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 22.09.2025.
//

import Foundation

protocol AccountViewModelProtocol {
    var delegate: AccountViewControllerProtocol? { get set }
    var isLoading: Bool { get }
    var allEvents: [EventModel] { get }
    var upcomingEvents: [EventModel] { get }
    var pastEvents: [EventModel] { get }
    var filteredEvents: [EventModel] { get }
    var selectedSegment: EventTimeSegment { get }
    
    func loadUserData()
    func loadEvents()
    func refreshEvents()
    func searchEvents(with query: String)
    func selectSegment(_ segment: EventTimeSegment)
    func clearSearch()
    func deleteEvent(_ event: EventModel)
    func editEvent(_ event: EventModel)
    func isUpcomingEvent(_ event: EventModel) -> Bool
    func refreshFilteredEvents()
}

final class AccountViewModel: AccountViewModelProtocol {
    weak var delegate: AccountViewControllerProtocol?
    
    private(set) var isLoading: Bool = false
    private let accountService: ServiceAccountProtocol
    private(set) var allEvents: [EventModel] = []
    private(set) var upcomingEvents: [EventModel] = []
    private(set) var pastEvents: [EventModel] = []
    private(set) var filteredEvents: [EventModel] = []
    private(set) var isSearching: Bool = false
    private(set) var selectedSegment: EventTimeSegment = .all
    
    private var currentSearchQuery: String = ""
    
    init(accountService: ServiceAccountProtocol = ServiceAccount()) {
        self.accountService = accountService
    }
    
    func loadUserData() {
        guard !isLoading else { return }
        
        setLoading(true)
        
        let group = DispatchGroup()
        var userError: ServiceAccountError?
        var eventsError: ServiceAccountError?
        
        group.enter()
        accountService.fetchUserInfo { [weak self] result in
            defer { group.leave() }
            
            switch result {
            case .success(let user):
                DispatchQueue.main.async {
                    self?.delegate?.setUserInfo(user)
                }
            case .failure(let error):
                userError = error
            }
        }
        
        group.enter()
        accountService.fetchCreatedEvents { [weak self] result in
            defer { group.leave() }
            
            switch result {
            case .success(let events):
                self?.processEvents(events)
            case .failure(let error):
                eventsError = error
            }
        }
        
        group.notify(queue: .main) { [weak self] in
            self?.setLoading(false)
            
            if let error = userError {
                self?.delegate?.userLoadDidFail(with: error)
            } else if let error = eventsError {
                self?.delegate?.eventsLoadDidFail(with: error)
            } else {
                self?.delegate?.dataLoadDidComplete()
            }
        }
    }
    
    func loadEvents() {
        guard !isLoading else { return }
        
        setLoading(true)
        
        accountService.fetchCreatedEvents { [weak self] result in
            DispatchQueue.main.async {
                self?.setLoading(false)
                
                switch result {
                case .success(let events):
                    self?.processEvents(events)
                    self?.delegate?.eventsDidLoad()
                case .failure(let error):
                    self?.delegate?.eventsLoadDidFail(with: error)
                }
            }
        }
    }
    
    func refreshFilteredEvents() {
        let currentSegment = selectedSegment
        let currentSearchText = currentSearchQuery
        selectSegment(currentSegment)
        
        if !currentSearchText.isEmpty {
            searchEvents(with: currentSearchText)
        }
    }
    
    func refreshEvents() {
        if let service = accountService as? ServiceAccount {
            service.clearCache()
        }
        loadEvents()
    }
    
    func searchEvents(with query: String) {
        currentSearchQuery = query.lowercased()
        isSearching = !query.isEmpty
        updateFilteredEvents()
        delegate?.eventsDidUpdate()
    }
    
    func selectSegment(_ segment: EventTimeSegment) {
        selectedSegment = segment
        updateFilteredEvents()
        delegate?.eventsDidUpdate()
    }
    
    func deleteEvent(_ event: EventModel) {
        delegate?.eventWillDelete(event)
        
        accountService.deleteEvent(event.eventID) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    self?.handleEventDeleted(event)
                case .failure(let error):
                    self?.delegate?.eventDeleteDidFail(with: error)
                }
            }
        }
    }
    
    private func handleEventDeleted(_ deletedEvent: EventModel) {
        allEvents.removeAll { $0.eventID == deletedEvent.eventID }
        upcomingEvents.removeAll { $0.eventID == deletedEvent.eventID }
        pastEvents.removeAll { $0.eventID == deletedEvent.eventID }
        filteredEvents.removeAll { $0.eventID == deletedEvent.eventID }
        
        delegate?.eventDidDelete(deletedEvent)
        
        if allEvents.isEmpty {
            delegate?.eventsLoadDidFail(with: .noEventsFound)
        } else {
            delegate?.eventsDidFilter(filteredEvents)
        }
    }
    
    func editEvent(_ event: EventModel) {
        delegate?.eventDidSelectForEdit(event)
    }
    
    func isUpcomingEvent(_ event: EventModel) -> Bool {
        return event.eventDate >= Date()
    }
    
    func clearSearch() {
        currentSearchQuery = ""
        isSearching = false
        updateFilteredEvents()
        delegate?.eventsDidUpdate()
    }
        
    private func setLoading(_ loading: Bool) {
        isLoading = loading
        delegate?.loadingStateDidChange(isLoading: loading)
    }
    
    private func processEvents(_ events: [EventModel]) {
        allEvents = events.sorted { $0.eventDate < $1.eventDate }
        categorizeEvents()
        updateFilteredEvents()
    }
    
    private func categorizeEvents() {
        let now = Date()
        
        upcomingEvents = allEvents.filter { $0.eventDate >= now }
        pastEvents = allEvents.filter { $0.eventDate < now }
    }
    
    private func updateFilteredEvents() {
        var eventsToFilter: [EventModel]
        
        switch selectedSegment {
        case .all:
            eventsToFilter = allEvents
        case .upcoming:
            eventsToFilter = upcomingEvents
        case .past:
            eventsToFilter = pastEvents
        }
        
        if isSearching && !currentSearchQuery.isEmpty {
            filteredEvents = eventsToFilter.filter { event in
                event.eventName.lowercased().contains(currentSearchQuery) ||
                event.eventDescription.lowercased().contains(currentSearchQuery) ||
                event.eventCategory.lowercased().contains(currentSearchQuery) ||
                event.organizerName.lowercased().contains(currentSearchQuery) ||
                event.placeName.lowercased().contains(currentSearchQuery)
            }
        } else {
            filteredEvents = eventsToFilter
        }
    }
}
