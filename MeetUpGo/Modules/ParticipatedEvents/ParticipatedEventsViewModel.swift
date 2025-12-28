//
//  CreatedEventsViewModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 20.09.2025.
//

import Foundation

protocol ParticipatedEventsViewModelProtocol: AnyObject {
    var delegate: ParticipatedEventsViewControllerProtocol? { get set }
    var allEvents: [EventModel] { get }
    var upcomingEvents: [EventModel] { get }
    var pastEvents: [EventModel] { get }
    var filteredEvents: [EventModel] { get }
    var isSearching: Bool { get }
    var selectedSegment: EventTimeSegment { get }
    
    func loadEvents()
    func refreshEvents()
    func searchEvents(with query: String)
    func clearSearch()
    func selectSegment(_ segment: EventTimeSegment)
    func getEmptyStateMessage() -> (title: String, message: String)
    func isUpcomingEvent(_ event: EventModel) -> Bool
    func getTimeStatusText(for event: EventModel) -> String
}

enum EventTimeSegment: Int, CaseIterable {
    case all = 0
    case upcoming = 1
    case past = 2
    
    var title: String {
        switch self {
        case .all:
            return NSLocalizedString("all_events", comment: "")
        case .upcoming:
            return NSLocalizedString("upcoming_events", comment: "")
        case .past:
            return NSLocalizedString("past_events", comment: "")
        }
    }
}

final class ParticipatedEventsViewModel: ParticipatedEventsViewModelProtocol {
    weak var delegate: ParticipatedEventsViewControllerProtocol?
    
    private let service: ServiceParticipatedEventsProtocol
    private var searchQuery: String = ""
    
    private(set) var allEvents: [EventModel] = []
    private(set) var upcomingEvents: [EventModel] = []
    private(set) var pastEvents: [EventModel] = []
    private(set) var filteredEvents: [EventModel] = []
    private(set) var isSearching: Bool = false
    private(set) var selectedSegment: EventTimeSegment = .all
    
    init(service: ServiceParticipatedEventsProtocol = ServiceParticipatedEvents()) {
        self.service = service
    }
    
    func loadEvents() {
        service.fetchJoinedEvents { [weak self] result in
            DispatchQueue.main.async {
                self?.handleEventsResult(result)
            }
        }
    }
    
    func refreshEvents() {
        if let service = service as? ServiceParticipatedEvents {
            service.clearCache()
        }
        loadEvents()
    }
    
    func searchEvents(with query: String) {
        searchQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        isSearching = !searchQuery.isEmpty
        
        if isSearching {
            service.searchEvents(query: searchQuery) { [weak self] result in
                DispatchQueue.main.async {
                    self?.handleSearchResult(result)
                }
            }
        } else {
            updateFilteredEvents()
        }
    }
    
    func clearSearch() {
        searchQuery = ""
        isSearching = false
        updateFilteredEvents()
        delegate?.searchDidClear()
    }
    
    func selectSegment(_ segment: EventTimeSegment) {
        selectedSegment = segment
        updateFilteredEvents()
        delegate?.segmentDidChange(segment)
    }
    
    private func handleEventsResult(_ result: Result<[EventModel], ServiceCreatedEventsError>) {
        switch result {
        case .success(let events):
            allEvents = events
            categorizeEvents()
            updateFilteredEvents()
            delegate?.eventsDidLoad(events)
            
        case .failure(let error):
            delegate?.eventsLoadDidFail(with: error)
        }
    }
    
    private func handleSearchResult(_ result: Result<[EventModel], ServiceCreatedEventsError>) {
        switch result {
        case .success(let events):
            let searchResults = filterEventsByTimeSegment(events)
            filteredEvents = searchResults
            delegate?.searchResultsDidUpdate(searchResults)
            
        case .failure(let error):
            delegate?.searchDidFail(with: error)
        }
    }
    
    private func categorizeEvents() {
        let now = Date()
        
        upcomingEvents = allEvents.filter { $0.eventDate >= now }
            .sorted { $0.eventDate < $1.eventDate }
        
        pastEvents = allEvents.filter { $0.eventDate < now }
            .sorted { $0.eventDate > $1.eventDate }
    }
    
    private func updateFilteredEvents() {
        let eventsToFilter = isSearching ? allEvents : allEvents
        filteredEvents = filterEventsByTimeSegment(eventsToFilter)
        
        if !isSearching {
            delegate?.eventsDidFilter(filteredEvents)
        }
    }
    
    private func filterEventsByTimeSegment(_ events: [EventModel]) -> [EventModel] {
        switch selectedSegment {
        case .all:
            return events.sorted { event1, event2 in
                let now = Date()
                let isEvent1Upcoming = event1.eventDate >= now
                let isEvent2Upcoming = event2.eventDate >= now
                
                if isEvent1Upcoming && !isEvent2Upcoming {
                    return true
                } else if !isEvent1Upcoming && isEvent2Upcoming {
                    return false
                } else if isEvent1Upcoming && isEvent2Upcoming {
                    return event1.eventDate < event2.eventDate
                } else {
                    return event1.eventDate > event2.eventDate
                }
            }
        case .upcoming:
            return events.filter { $0.eventDate >= Date() }
                .sorted { $0.eventDate < $1.eventDate }
        case .past:
            return events.filter { $0.eventDate < Date() }
                .sorted { $0.eventDate > $1.eventDate }
        }
    }
    
    func getEmptyStateMessage() -> (title: String, message: String) {
        if isSearching {
            return (
                title: NSLocalizedString("no_search_result_label", comment: ""),
                message: String(format: NSLocalizedString("search_no_results_message", comment: ""), searchQuery)
            )
        }
        
        switch selectedSegment {
        case .all:
            return (
                title: NSLocalizedString("no_participated_events_all_label", comment: ""),
                message: NSLocalizedString("no_participated_events_all_message", comment: "")
            )
        case .upcoming:
            return (
                title: NSLocalizedString("no_participated_events_upcoming_label", comment: ""),
                message: NSLocalizedString("no_participated_events_upcoming_message", comment: "")
            )
        case .past:
            return (
                title: NSLocalizedString("no_participated_events_past_label", comment: ""),
                message: NSLocalizedString("no_participated_events_past_message", comment: "")
            )
        }
    }
    
    func isUpcomingEvent(_ event: EventModel) -> Bool {
        return event.eventDate >= Date()
    }
    
    func getTimeStatusText(for event: EventModel) -> String {
        let now = Date()
        
        if event.eventDate >= now {
            let timeInterval = event.eventDate.timeIntervalSince(now)
            let days = Int(timeInterval / (24 * 60 * 60))
            let hours = Int((timeInterval.truncatingRemainder(dividingBy: 24 * 60 * 60)) / (60 * 60))
            
            if days > 0 {
                return String(format: NSLocalizedString("days_later", comment: ""), days)
            } else if hours > 0 {
                return String(format: NSLocalizedString("hours_later", comment: ""), hours)
            } else {
                return NSLocalizedString("very_soon", comment: "")
            }
        } else {
            let timeInterval = now.timeIntervalSince(event.eventDate)
            let days = Int(timeInterval / (24 * 60 * 60))
            
            if days > 0 {
                return String(format: NSLocalizedString("days_ago", comment: ""), days)
            } else {
                return NSLocalizedString("today", comment: "")
            }
        }
    }
}
