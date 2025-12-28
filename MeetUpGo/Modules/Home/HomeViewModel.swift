//
//  HomeViewModel.swift
//  MeetUpGo
//

import Foundation
import CoreLocation

protocol HomeViewModelProtocol {
    var delegate: HomeViewControllerProtocol? { get set }
    var popularEvents: [EventModel] { get }
    var nearbyPopularEvents: [EventModel] { get }
    var filteredEvents: [EventModel] { get }
    var recommendedEvents: [EventModel] { get }
    
    func loadUserData()
    func loadPopularEvents()
    func updateUserLocation(_ location: CLLocation)
    func filterEventsByCategory(_ category: String)
    func searchEvents(with query: String)
    func clearSearch()
    func refreshEvents()
}

final class HomeViewModel: HomeViewModelProtocol {
    weak var delegate: HomeViewControllerProtocol?
    
    private let service: ServiceHomeProtocol
    private let maxDistanceKm: Double = 50.0
    private var userLocation: CLLocation?
    
    private(set) var popularEvents: [EventModel] = []
    private(set) var nearbyPopularEvents: [EventModel] = []
    private(set) var filteredEvents: [EventModel] = []
    private(set) var recommendedEvents: [EventModel] = []
    
    private var userParticipatedEvents: [EventModel] = []
    private var allEvents: [EventModel] = []
    
    init(service: ServiceHomeProtocol = ServiceHome()) {
        self.service = service
    }
    
    func loadUserData() {
        service.fetchUserInfo { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let user):
                    self?.delegate?.setUserInfo(user)
                    self?.loadRecommendedEvents()
                case .failure(let error):
                    self?.delegate?.userLoadDidFail(with: error)
                }
            }
        }
    }
    
    func loadPopularEvents() {
        delegate?.eventsLoadingStarted()
        
        service.fetchPopularEvents { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.delegate?.eventsLoadingFinished()
                
                switch result {
                case .success(let events):
                    self.allEvents = events
                    self.popularEvents = events
                    self.updateNearbyEvents()
                case .failure(let error):
                    if case .noEventsFound = error {
                        self.delegate?.noPopularEventsFound()
                    } else {
                        self.delegate?.eventsLoadDidFail(with: error)
                    }
                }
            }
        }
    }
    
    func loadRecommendedEvents() {
        delegate?.recommendationsLoadingStarted()
        
        service.fetchUserParticipatedEvents { [weak self] result in
            guard let self = self else { return }
            
            switch result {
            case .success(let participatedEvents):
                self.userParticipatedEvents = participatedEvents
                
                self.service.fetchEvents { [weak self] eventsResult in
                    guard let self = self else { return }
                    
                    DispatchQueue.main.async {
                        self.delegate?.recommendationsLoadingFinished()
                        
                        switch eventsResult {
                        case .success(let allEvents):
                            self.allEvents = allEvents
                            self.generateRecommendations()
                        case .failure:
                            self.delegate?.noRecommendedEventsFound()
                        }
                    }
                }
                
            case .failure:
                DispatchQueue.main.async {
                    self.delegate?.recommendationsLoadingFinished()
                    self.delegate?.noRecommendedEventsFound()
                }
            }
        }
    }
    
    private func generateRecommendations() {
        guard !userParticipatedEvents.isEmpty else {
            delegate?.noRecommendedEventsFound()
            return
        }
        
        var categoryFrequency: [String: Int] = [:]
        for event in userParticipatedEvents {
            categoryFrequency[event.eventCategory, default: 0] += 1
        }
        
        let sortedCategories = categoryFrequency.sorted { $0.value > $1.value }
        
        let participatedEventIDs = Set(userParticipatedEvents.map { $0.eventID })
        
        var recommended: [EventModel] = []
        
        for (category, _) in sortedCategories {
            let categoryEvents = allEvents.filter { event in
                event.eventCategory == category &&
                !participatedEventIDs.contains(event.eventID) &&
                event.eventDate > Date()
            }
            
            recommended.append(contentsOf: categoryEvents)
            
            if recommended.count >= 15 {
                break
            }
        }
        
        if let userLocation = userLocation {
            recommended = filterEventsByLocation(recommended, userLocation: userLocation)
        }
        
        recommended = Array(recommended.prefix(10)).sorted { $0.eventDate < $1.eventDate }
        
        self.recommendedEvents = recommended
        
        if recommended.isEmpty {
            delegate?.noRecommendedEventsFound()
        } else {
            delegate?.recommendedEventsLoaded(recommended)
        }
    }
    
    func updateUserLocation(_ location: CLLocation) {
        self.userLocation = location
        updateNearbyEvents()
        
        if !userParticipatedEvents.isEmpty && !allEvents.isEmpty {
            generateRecommendations()
        }
    }
    
    private func updateNearbyEvents() {
        guard let userLocation = userLocation else {
            nearbyPopularEvents = popularEvents
            if popularEvents.isEmpty {
                delegate?.noPopularEventsFound()
            } else {
                delegate?.popularEventsLoaded(popularEvents)
            }
            return
        }
        
        let filtered = filterEventsByLocation(popularEvents, userLocation: userLocation)
        nearbyPopularEvents = filtered
        
        if filtered.isEmpty {
            delegate?.noPopularEventsFound()
        } else {
            delegate?.popularEventsLoaded(filtered)
        }
    }
    
    private func filterEventsByLocation(_ events: [EventModel], userLocation: CLLocation) -> [EventModel] {
        return events.filter { event in
            let eventLocation = CLLocation(
                latitude: event.eventLocation.latitude,
                longitude: event.eventLocation.longitude
            )
            let distanceInMeters = userLocation.distance(from: eventLocation)
            let distanceInKm = distanceInMeters / 1000.0
            
            return distanceInKm <= maxDistanceKm
        }
    }
    
    func filterEventsByCategory(_ category: String) {
        let filtered = popularEvents.filter { $0.eventCategory == category }
        nearbyPopularEvents = filtered
        delegate?.eventsDidFilter(filtered)
    }
    
    func searchEvents(with query: String) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedQuery.isEmpty else {
            clearSearch()
            return
        }
        
        service.searchEvents(query: trimmedQuery) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let events):
                    self?.filteredEvents = events
                    self?.delegate?.searchResultsDidUpdate(events)
                case .failure(let error):
                    self?.delegate?.searchDidFail(with: error)
                }
            }
        }
    }
    
    func clearSearch() {
        filteredEvents = []
        delegate?.searchDidClear()
    }
    
    func refreshEvents() {
        loadUserData()
        loadPopularEvents()
        loadRecommendedEvents()
    }
}
