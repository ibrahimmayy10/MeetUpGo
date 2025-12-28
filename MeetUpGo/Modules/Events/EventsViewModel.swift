//
//  EventsViewModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 14.09.2025.
//

import Foundation
import CoreLocation
import MapKit

protocol EventsViewModelProtocol {
    var delegate: EventsViewControllerProtocol? { get set }
    var events: [EventModel] { get }
    var filteredEvents: [EventModel] { get }
    var selectedCategory: String? { get }
    var isLoading: Bool { get }
    
    func loadEvents()
    func filterEvents(by category: String?)
    func searchEvents(with query: String)
    func selectEvent(_ event: EventModel)
    func refreshEvents()
    func requestLocationPermission()
    func getUserLocation() -> CLLocation?
}

final class EventsViewModel: NSObject, EventsViewModelProtocol {
    weak var delegate: EventsViewControllerProtocol?
    
    private(set) var events: [EventModel] = []
    private(set) var filteredEvents: [EventModel] = []
    private(set) var selectedCategory: String?
    private(set) var isLoading: Bool = false
    
    private let eventService: ServiceEventsProtocol
    private let locationManager: CLLocationManager
    private var searchQuery: String = ""
    
    private enum Constants {
        static var categories: [String] {
            return [
                NSLocalizedString("music", comment: ""),
                NSLocalizedString("meal", comment: ""),
                NSLocalizedString("sports", comment: ""),
                NSLocalizedString("art", comment: ""),
                NSLocalizedString("job", comment: ""),
                NSLocalizedString("travel", comment: ""),
                NSLocalizedString("education", comment: ""),
                NSLocalizedString("entertainment", comment: ""),
                NSLocalizedString("fitness", comment: ""),
                NSLocalizedString("gaming", comment: "")
            ]
        }
        static let maxEventsToShow = 100
        static let searchDelay: TimeInterval = 0.5
    }
    
    init(eventService: ServiceEventsProtocol = ServiceEvents()) {
        self.eventService = eventService
        self.locationManager = CLLocationManager()
        super.init()
        setupLocationManager()
    }
    
    func loadEvents() {
        guard !isLoading else { return }
        
        isLoading = true
        
        eventService.fetchUpcomingEvents { [weak self] result in
            DispatchQueue.main.async {
                self?.isLoading = false
                
                switch result {
                case .success(let events):
                    self?.handleEventsLoaded(events)
                case .failure(let error):
                    self?.delegate?.eventsLoadDidFail(with: error)
                }
            }
        }
    }
    
    func filterEvents(by category: String?) {
        selectedCategory = category
        applyFilters()
    }
    
    func searchEvents(with query: String) {
        searchQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(performSearch), object: nil)
        perform(#selector(performSearch), with: nil, afterDelay: Constants.searchDelay)
    }
    
    func selectEvent(_ event: EventModel) {
        delegate?.eventDidSelect(event)
    }
    
    func refreshEvents() {
        loadEvents()
    }
    
    func requestLocationPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func getUserLocation() -> CLLocation? {
        guard locationManager.authorizationStatus == .authorizedWhenInUse ||
                locationManager.authorizationStatus == .authorizedAlways else {
            return nil
        }
        
        return locationManager.location
    }
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    private func handleEventsLoaded(_ events: [EventModel]) {
        self.events = events
        applyFilters()
        delegate?.eventsDidLoad(filteredEvents)
    }
    
    @objc private func performSearch() {
        applyFilters()
    }
    
    private func applyFilters() {
        var filtered = events
        
        if let category = selectedCategory {
            filtered = filtered.filter { $0.eventCategory == category }
        }
        
        if !searchQuery.isEmpty {
            let query = searchQuery.lowercased()
            filtered = filtered.filter { event in
                event.eventName.lowercased().contains(query) ||
                event.eventDescription.lowercased().contains(query) ||
                event.placeName.lowercased().contains(query) ||
                event.address.lowercased().contains(query)
            }
        }
        
        filtered.sort { $0.startDateTime < $1.startDateTime }
        
        if filtered.count > Constants.maxEventsToShow {
            filtered = Array(filtered.prefix(Constants.maxEventsToShow))
        }
        
        self.filteredEvents = filtered
        delegate?.eventsDidLoad(filteredEvents)
    }
}

extension EventsViewModel: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        delegate?.locationPermissionChanged()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print(String(format: NSLocalizedString("location_error_format", comment: ""), error.localizedDescription))
    }
}
