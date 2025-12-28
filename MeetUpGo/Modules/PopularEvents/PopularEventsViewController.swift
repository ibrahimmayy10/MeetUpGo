//
//  PopularEventsViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 29.09.2025.
//

import UIKit
import CoreLocation

class PopularEventsViewController: UIViewController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
    }
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var filterSegmentedControl: UISegmentedControl = {
        let items = [
            NSLocalizedString("nearby_events_filter", comment: ""),
            NSLocalizedString("all_events_filter", comment: "")
        ]
        let segmented = UISegmentedControl(items: items)
        segmented.translatesAutoresizingMaskIntoConstraints = false
        segmented.selectedSegmentIndex = 1
        segmented.backgroundColor = .systemGray5
        segmented.selectedSegmentTintColor = Colors.primary
        segmented.setTitleTextAttributes([.foregroundColor: Colors.white], for: .selected)
        segmented.setTitleTextAttributes([.foregroundColor: Colors.textSecondary], for: .normal)
        segmented.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        return segmented
    }()
    
    private lazy var eventsTableView: UITableView = {
        let tableView = UITableView()
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = false
        tableView.isScrollEnabled = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(PopularEventTableViewCell.self, forCellReuseIdentifier: "PopularEventCell")
        return tableView
    }()
    
    private lazy var noEventsView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowRadius = 8
        view.layer.shadowOpacity = 0.1
        view.isHidden = true
        return view
    }()
    
    private lazy var noEventsImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "location.slash")
        imageView.tintColor = Colors.textSecondary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var noEventsLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_nearby_events_label", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var noEventsSubLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_nearby_events_sublabel", comment: "")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var eventsTableViewHeightConstraint: NSLayoutConstraint = {
        eventsTableView.heightAnchor.constraint(equalToConstant: 0)
    }()
    
    var events: [EventModel] = []
    var userLocation: CLLocation?
    
    private var displayedEvents: [EventModel] = []
    private let maxDistanceKm: Double = 50.0

    override func viewDidLoad() {
        super.viewDidLoad()
        
        displayedEvents = events
        
        setupNavigation()
        setupUI()
        updateTableViewHeight()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: true)
    }
    
    @objc private func dismissButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func segmentChanged() {
        switch filterSegmentedControl.selectedSegmentIndex {
        case 0:
            showNearbyEvents()
        case 1:
            showAllEvents()
        default:
            break
        }
    }
    
    private func showNearbyEvents() {
        guard userLocation != nil else {
            showLocationPermissionAlert()
            filterSegmentedControl.selectedSegmentIndex = 1
            return
        }
        
        displayedEvents = filterEventsByLocation(events)
        
        if displayedEvents.isEmpty {
            eventsTableView.isHidden = true
            noEventsView.isHidden = false
        } else {
            eventsTableView.isHidden = false
            noEventsView.isHidden = true
        }
        
        updateTableViewHeight()
        eventsTableView.reloadData()
    }
    
    private func showAllEvents() {
        displayedEvents = events
        eventsTableView.isHidden = false
        noEventsView.isHidden = true
        updateTableViewHeight()
        eventsTableView.reloadData()
    }
    
    private func filterEventsByLocation(_ events: [EventModel]) -> [EventModel] {
        guard let userLocation = userLocation else {
            return events
        }
        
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
    
    private func showLocationPermissionAlert() {
        let alert = UIAlertController(
            title: NSLocalizedString("location_permission_required_title", comment: ""),
            message: NSLocalizedString("location_permission_required_message", comment: ""),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: NSLocalizedString("go_to_settings", comment: ""), style: .default) { _ in
            if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsUrl)
            }
        })
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .cancel))
        present(alert, animated: true)
    }
    
    private func updateTableViewHeight() {
        let tableViewHeight = CGFloat(displayedEvents.count * 96)
        eventsTableViewHeightConstraint.constant = tableViewHeight
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
}

extension PopularEventsViewController {
    private func setupNavigation() {
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.tintColor = Colors.primary
        navigationItem.title = NSLocalizedString("popular_events", comment: "")
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "chevron.left"),
            style: .plain,
            target: self,
            action: #selector(dismissButtonTapped)
        )
    }
    
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        contentView.addViews(
            filterSegmentedControl,
            eventsTableView,
            noEventsView
        )
        
        noEventsView.addViews(
            noEventsImageView,
            noEventsLabel,
            noEventsSubLabel
        )
        
        scrollView.anchor(
            top: view.safeAreaLayoutGuide.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.bottomAnchor
        )
        
        contentView.anchor(
            top: scrollView.topAnchor,
            left: scrollView.leftAnchor,
            right: scrollView.rightAnchor,
            bottom: scrollView.bottomAnchor
        )
        
        NSLayoutConstraint.activate([
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])
        
        filterSegmentedControl.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 32
        )
        
        eventsTableView.anchor(
            top: filterSegmentedControl.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        eventsTableViewHeightConstraint.isActive = true
        
        noEventsView.anchor(
            top: filterSegmentedControl.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 40,
            paddingLeft: 20,
            paddingRight: 20,
            height: 200
        )
        
        noEventsImageView.anchor(
            top: noEventsView.topAnchor,
            paddingTop: 20,
            width: 60,
            height: 60
        )
        
        NSLayoutConstraint.activate([
            noEventsImageView.centerXAnchor.constraint(equalTo: noEventsView.centerXAnchor)
        ])
        
        noEventsLabel.anchor(
            top: noEventsImageView.bottomAnchor,
            left: noEventsView.leftAnchor,
            right: noEventsView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        noEventsSubLabel.anchor(
            top: noEventsLabel.bottomAnchor,
            left: noEventsView.leftAnchor,
            right: noEventsView.rightAnchor,
            paddingTop: 8,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        let bottomSpacer = UIView()
        bottomSpacer.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(bottomSpacer)
        
        bottomSpacer.anchor(
            top: eventsTableView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 20,
            height: 20
        )
    }
}

extension PopularEventsViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return displayedEvents.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "PopularEventCell", for: indexPath) as! PopularEventTableViewCell
        let event = displayedEvents[indexPath.row]
        
        cell.configure(event: event)
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 96
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        let event = displayedEvents[indexPath.row]
        
        let eventDetailVC = EventDetailsViewController()
        eventDetailVC.event = event
        eventDetailVC.modalPresentationStyle = .fullScreen
        present(eventDetailVC, animated: true)
    }
}
