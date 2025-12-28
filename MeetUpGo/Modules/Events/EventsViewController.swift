//
//  EventsViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 13.09.2025.
//

import UIKit
import MapKit
import CoreLocation

protocol EventsViewControllerProtocol: AnyObject {
    func eventsDidLoad(_ events: [EventModel])
    func eventsLoadDidFail(with error: ServiceEventsError)
    func eventDidSelect(_ event: EventModel)
    func locationPermissionChanged()
}

class EventsViewController: UIViewController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
    }
    
    private var viewModel: EventsViewModelProtocol!
    private var selectedEvent: EventModel?
    private let locationManager = CLLocationManager()
    private var hasSetInitialLocation = false
    
    private var currentMapRegion: MKCoordinateRegion?
    private var visibleAreaRadius: Double = 10000
    private let minRadius: Double = 1000
    private let maxRadius: Double = 50000
    
    private lazy var headerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowRadius = 8
        view.layer.shadowOpacity = 0.1
        view.layer.cornerRadius = 16
        return view
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("event_map", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .bold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var searchBar: UISearchBar = {
        let searchBar = UISearchBar()
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.placeholder = NSLocalizedString("search_events", comment: "")
        searchBar.searchBarStyle = .minimal
        searchBar.backgroundColor = .clear
        searchBar.delegate = self
        return searchBar
    }()
    
    private lazy var categoriesScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.backgroundColor = Colors.white
        return scrollView
    }()
    
    private lazy var categoriesStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
        return stackView
    }()
    
    private lazy var mapView: MKMapView = {
        let mapView = MKMapView()
        mapView.translatesAutoresizingMaskIntoConstraints = false
        mapView.delegate = self
        mapView.showsUserLocation = true
        mapView.userTrackingMode = .none
        mapView.mapType = .standard
        mapView.layer.cornerRadius = 16
        mapView.layer.masksToBounds = true
        return mapView
    }()
    
    private lazy var locationButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "location.fill"), for: .normal)
        button.backgroundColor = Colors.white
        button.tintColor = Colors.primary
        button.layer.cornerRadius = 25
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.layer.shadowRadius = 4
        button.layer.shadowOpacity = 0.2
        button.addTarget(self, action: #selector(locationButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var refreshButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "arrow.clockwise"), for: .normal)
        button.backgroundColor = Colors.white
        button.tintColor = Colors.primary
        button.layer.cornerRadius = 25
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.layer.shadowRadius = 4
        button.layer.shadowOpacity = 0.2
        button.addTarget(self, action: #selector(refreshButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var areaInfoLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textColor = Colors.primary
        label.backgroundColor = Colors.white.withAlphaComponent(0.9)
        label.textAlignment = .center
        label.layer.cornerRadius = 12
        label.layer.masksToBounds = true
        label.isHidden = true
        return label
    }()
    
    private lazy var eventDetailView: EventDetailCardView = {
        let view = EventDetailCardView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.isHidden = true
        view.delegate = self
        return view
    }()
    
    private lazy var loadingView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = UIColor.black.withAlphaComponent(0.3)
        view.isHidden = true
        return view
    }()
    
    private lazy var activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = Colors.primary
        return indicator
    }()
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.refreshControl = refreshControl
        scrollView.keyboardDismissMode = .onDrag
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var refreshControl: UIRefreshControl = {
        let control = UIRefreshControl()
        control.tintColor = Colors.primary
        control.addTarget(self, action: #selector(refreshData), for: .valueChanged)
        return control
    }()
    
    var categories: [(String, String, String)] {
        return [
            (NSLocalizedString("all_category", comment: ""), "🌟", "all_category"),
            (NSLocalizedString("music", comment: ""), "🎵", "music"),
            (NSLocalizedString("meal", comment: ""), "🍕", "meal"),
            (NSLocalizedString("sports", comment: ""), "⚽", "sports"),
            (NSLocalizedString("art", comment: ""), "🎨", "art"),
            (NSLocalizedString("job", comment: ""), "💼", "job"),
            (NSLocalizedString("travel", comment: ""), "🌍", "travel"),
            (NSLocalizedString("education", comment: ""), "📚", "education"),
            (NSLocalizedString("entertainment", comment: ""), "🎬", "entertainment"),
            (NSLocalizedString("fitness", comment: ""), "💪", "fitness"),
            (NSLocalizedString("gaming", comment: ""), "🎮", "gaming")
        ]
    }
    
    var selectedCategory: String?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupViewModel()
        setupUI()
        setupMapView()
        setupLocationManager()
        createCategoryButtons()
        if let category = selectedCategory {
            selectCategory(category)
        }
        requestLocationPermission()
        loadEvents()
        setupKeyboardDismissHandling()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        navigationController?.setNavigationBarHidden(false, animated: animated)
        
        setupNavigation()
        viewModel.refreshEvents()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

extension EventsViewController {
    private func setupViewModel() {
        viewModel = EventsViewModel()
        viewModel.delegate = self
    }
    
    private func setupNavigation() {
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.tintColor = Colors.primary
        navigationItem.title = NSLocalizedString("discover_events", comment: "")
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "chevron.left"),
            style: .plain,
            target: self,
            action: #selector(backButtonTapped)
        )
    }
    
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        
        view.addViews(
            scrollView,
            loadingView
        )
        
        loadingView.addSubview(activityIndicator)
        scrollView.addSubview(contentView)
        
        contentView.addViews(
            headerView,
            mapView,
            locationButton,
            refreshButton,
            areaInfoLabel,
            eventDetailView
        )
        
        headerView.addViews(
            titleLabel,
            searchBar,
            categoriesScrollView
        )
        
        categoriesScrollView.addSubview(categoriesStackView)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        loadingView.anchor(
            top: view.safeAreaLayoutGuide.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.bottomAnchor
        )
        
        activityIndicator.anchor(
            centerX: loadingView.centerXAnchor,
            centerY: loadingView.centerYAnchor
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
        contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor).isActive = true
        
        headerView.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 10,
            paddingLeft: 16,
            paddingRight: 16,
            height: 180
        )
        
        titleLabel.anchor(
            top: headerView.topAnchor,
            left: headerView.leftAnchor,
            paddingTop: 16,
            paddingLeft: 16
        )
        
        searchBar.anchor(
            top: titleLabel.bottomAnchor,
            left: headerView.leftAnchor,
            right: headerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        categoriesScrollView.anchor(
            top: searchBar.bottomAnchor,
            left: headerView.leftAnchor,
            right: headerView.rightAnchor,
            bottom: headerView.bottomAnchor,
            paddingTop: 16,
            paddingLeft: 8,
            paddingRight: 8,
            paddingBottom: 16
        )
        
        categoriesStackView.anchor(
            top: categoriesScrollView.topAnchor,
            left: categoriesScrollView.leftAnchor,
            right: categoriesScrollView.rightAnchor,
            bottom: categoriesScrollView.bottomAnchor
        )
        categoriesStackView.heightAnchor.constraint(equalTo: categoriesScrollView.heightAnchor).isActive = true
        
        let mapBottomConstraint = mapView.bottomAnchor.constraint(greaterThanOrEqualTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -180)
        mapBottomConstraint.priority = UILayoutPriority(999)
        mapBottomConstraint.isActive = true
        
        mapView.anchor(
            top: headerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 8,
            paddingLeft: 16,
            paddingRight: 16,
            paddingBottom: 16
        )
        
        let contentHeight = contentView.heightAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.heightAnchor, constant: 0)
        contentHeight.priority = UILayoutPriority(250)
        contentHeight.isActive = true
        
        locationButton.anchor(
            right: mapView.rightAnchor,
            bottom: mapView.bottomAnchor,
            paddingRight: 16,
            paddingBottom: 16,
            width: 50,
            height: 50
        )
        
        refreshButton.anchor(
            right: mapView.rightAnchor,
            bottom: locationButton.topAnchor,
            paddingRight: 16,
            paddingBottom: 12,
            width: 50,
            height: 50
        )
        
        areaInfoLabel.anchor(
            top: mapView.topAnchor,
            centerX: mapView.centerXAnchor,
            paddingTop: 16,
            width: 200,
            height: 24
        )
        
        eventDetailView.anchor(
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.safeAreaLayoutGuide.bottomAnchor,
            paddingLeft: 16,
            paddingRight: 16,
            paddingBottom: 16,
            height: 150
        )
    }
}

extension EventsViewController {
    func selectCategory(_ categoryKey: String) {
        for view in categoriesStackView.arrangedSubviews {
            guard let button = view as? UIButton,
                  let buttonKey = button.accessibilityIdentifier else { continue }
                        
            if buttonKey == categoryKey {
                selectCategoryButton(button)
                
                if categoryKey == "all_category" {
                    viewModel.filterEvents(by: nil)
                } else {
                    viewModel.filterEvents(by: categoryKey)
                }
                
                let buttonFrame = button.frame
                let scrollViewBounds = categoriesScrollView.bounds
                let targetX = buttonFrame.midX - scrollViewBounds.width / 2
                
                categoriesScrollView.setContentOffset(
                    CGPoint(x: max(0, min(targetX, categoriesScrollView.contentSize.width - scrollViewBounds.width)), y: 0),
                    animated: true
                )
                
                break
            }
        }
    }
    
    private func setupMapView() {
        mapView.register(EventAnnotationView.self, forAnnotationViewWithReuseIdentifier: EventAnnotationView.identifier)
    }
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    private func createCategoryButtons() {
        categories.forEach { category in
            let button = createCategoryButton(title: category.0, emoji: category.1, key: category.2)
            categoriesStackView.addArrangedSubview(button)
        }
        
        if let firstButton = categoriesStackView.arrangedSubviews.first as? UIButton {
            selectCategoryButton(firstButton)
        }
    }
    
    private func requestLocationPermission() {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            showLocationPermissionAlert()
        case .authorizedWhenInUse, .authorizedAlways:
            startLocationUpdates()
        @unknown default:
            break
        }
    }
    
    private func startLocationUpdates() {
        guard locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways else {
            return
        }
        
        locationManager.startUpdatingLocation()
    }
    
    private func showLocationPermissionAlert() {
        let alert = UIAlertController(
            title: NSLocalizedString("location_permission_required_title", comment: ""),
            message: NSLocalizedString("location_permission_required_message", comment: ""),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("settings_button", comment: ""), style: .default) { _ in
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_button", comment: ""), style: .cancel) { _ in
            self.setDefaultLocation()
        })
        
        present(alert, animated: true)
    }
    
    private func setDefaultLocation() {
        let defaultLocation = CLLocationCoordinate2D(latitude: 36.7879, longitude: 31.4274)
        let region = MKCoordinateRegion(center: defaultLocation, latitudinalMeters: visibleAreaRadius * 2, longitudinalMeters: visibleAreaRadius * 2)
        mapView.setRegion(region, animated: true)
        currentMapRegion = region
        hasSetInitialLocation = true
        updateAreaInfo()
    }
    
    private func loadEvents() {
        showLoading(true)
        viewModel.loadEvents()
    }
    
    private func showLoading(_ show: Bool) {
        loadingView.isHidden = !show
        view.bringSubviewToFront(loadingView)
        
        if show {
            activityIndicator.startAnimating()
        } else {
            activityIndicator.stopAnimating()
        }
    }
    
    private func updateMapAnnotations() {
        mapView.removeAnnotations(mapView.annotations.filter { !($0 is MKUserLocation) })
        
        let visibleEvents = getEventsInVisibleArea()
        let annotations = visibleEvents.map { $0 as MKAnnotation }
        mapView.addAnnotations(annotations)
        
        updateAreaInfo()
    }
    
    private func getEventsInVisibleArea() -> [EventModel] {
        guard let currentRegion = currentMapRegion else {
            return viewModel.filteredEvents
        }
        
        let centerLocation = CLLocation(latitude: currentRegion.center.latitude, longitude: currentRegion.center.longitude)
        let currentRadius = max(currentRegion.span.latitudeDelta, currentRegion.span.longitudeDelta) * 111000
        
        return viewModel.filteredEvents.filter { event in
            let eventLocation = CLLocation(latitude: event.coordinate.latitude, longitude: event.coordinate.longitude)
            let distance = centerLocation.distance(from: eventLocation)
            return distance <= currentRadius
        }
    }
    
    private func updateAreaInfo() {
        guard let currentRegion = currentMapRegion else { return }
        
        let visibleEvents = getEventsInVisibleArea()
        let eventCount = visibleEvents.count
        let radiusKm = Int(max(currentRegion.span.latitudeDelta, currentRegion.span.longitudeDelta) * 111)
        
        areaInfoLabel.text = String(format: NSLocalizedString("area_info_format", comment: ""), eventCount, radiusKm)
        areaInfoLabel.isHidden = false
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            UIView.animate(withDuration: 0.3) {
                self.areaInfoLabel.alpha = 0.7
            }
        }
        
        areaInfoLabel.alpha = 1.0
    }
    
    private func filterEventsForCurrentArea() {
        updateMapAnnotations()
    }
}

extension EventsViewController {
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func refreshData() {
        viewModel.refreshEvents()
    }
    
    private func createCategoryButton(title: String, emoji: String, key: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle("\(emoji) \(title)", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        button.backgroundColor = Colors.lightGray
        button.setTitleColor(Colors.textSecondary, for: .normal)
        button.layer.cornerRadius = 16
        button.contentEdgeInsets = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
        button.addTarget(self, action: #selector(categoryButtonTapped(_:)), for: .touchUpInside)
        
        button.accessibilityIdentifier = key
        
        return button
    }
    
    @objc private func categoryButtonTapped(_ sender: UIButton) {
        dismissKeyboard()
        
        selectCategoryButton(sender)
        
        guard let categoryKey = sender.accessibilityIdentifier else { return }
        
        if categoryKey == "all_category" {
            viewModel.filterEvents(by: nil)
        } else {
            viewModel.filterEvents(by: categoryKey)
        }
    }
    
    @objc private func locationButtonTapped() {
        dismissKeyboard()
        
        if let userLocation = locationManager.location {
            let region = MKCoordinateRegion(center: userLocation.coordinate, latitudinalMeters: visibleAreaRadius * 2, longitudinalMeters: visibleAreaRadius * 2)
            mapView.setRegion(region, animated: true)
            currentMapRegion = region
        } else {
            requestLocationPermission()
        }
    }
    
    @objc private func refreshButtonTapped() {
        dismissKeyboard()
        viewModel.refreshEvents()
    }
    
    private func selectCategoryButton(_ selectedButton: UIButton) {
        categoriesStackView.arrangedSubviews.forEach { view in
            guard let button = view as? UIButton else { return }
            
            if button == selectedButton {
                button.backgroundColor = Colors.primary
                button.setTitleColor(.white, for: .normal)
            } else {
                button.backgroundColor = Colors.lightGray
                button.setTitleColor(Colors.textSecondary, for: .normal)
            }
        }
    }
    
    private func showEventDetail(_ event: EventModel) {
        selectedEvent = event
        eventDetailView.configure(with: event)
        
        eventDetailView.isHidden = false
        eventDetailView.transform = CGAffineTransform(translationX: 0, y: 200)
        
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut) {
            self.eventDetailView.transform = .identity
        }
    }
    
    private func hideEventDetail() {
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseIn) {
            self.eventDetailView.transform = CGAffineTransform(translationX: 0, y: 200)
        } completion: { _ in
            self.eventDetailView.isHidden = true
            self.selectedEvent = nil
        }
    }
}

extension EventsViewController: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last, !hasSetInitialLocation else { return }
        
        let region = MKCoordinateRegion(center: location.coordinate, latitudinalMeters: visibleAreaRadius * 2, longitudinalMeters: visibleAreaRadius * 2)
        mapView.setRegion(region, animated: true)
        currentMapRegion = region
        hasSetInitialLocation = true
        
        locationManager.stopUpdatingLocation()
        updateAreaInfo()
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print(String(format: NSLocalizedString("location_error_format", comment: ""), error.localizedDescription))
        if !hasSetInitialLocation {
            setDefaultLocation()
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            startLocationUpdates()
        case .denied, .restricted:
            if !hasSetInitialLocation {
                setDefaultLocation()
            }
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }
}

extension EventsViewController: EventsViewControllerProtocol {
    func eventsDidLoad(_ events: [EventModel]) {
        showLoading(false)
        filterEventsForCurrentArea()
        refreshControl.endRefreshing()
    }
    
    func eventsLoadDidFail(with error: ServiceEventsError) {
        showLoading(false)
        refreshControl.endRefreshing()
        
        let alert = UIAlertController(
            title: NSLocalizedString("error_title", comment: ""),
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        alert.addAction(UIAlertAction(title: NSLocalizedString("try_again", comment: ""), style: .default) { _ in
            self.loadEvents()
        })
        present(alert, animated: true)
    }
    
    func eventDidSelect(_ event: EventModel) {
        showEventDetail(event)
    }
    
    func locationPermissionChanged() {
    }
}

extension EventsViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        viewModel.searchEvents(with: searchText)
    }
    
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(true, animated: true)
    }
    
    func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(false, animated: true)
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        viewModel.searchEvents(with: "")
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}

extension EventsViewController: UIScrollViewDelegate {
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        if scrollView == categoriesScrollView {
            dismissKeyboardOnScroll()
        }
    }
}

extension EventsViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        guard let eventAnnotation = annotation as? EventModel else {
            return nil
        }
        
        let annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: EventAnnotationView.identifier, for: annotation) as! EventAnnotationView
        annotationView.configure(with: eventAnnotation)
        
        return annotationView
    }
    
    func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
        guard let eventAnnotation = view.annotation as? EventModel else { return }
        dismissKeyboard()
        viewModel.selectEvent(eventAnnotation)
    }
    
    func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
        dismissKeyboard()
    }
    
    func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        currentMapRegion = mapView.region
        
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(delayedUpdateEvents), object: nil)
        perform(#selector(delayedUpdateEvents), with: nil, afterDelay: 0.5)
    }
    
    @objc private func delayedUpdateEvents() {
        filterEventsForCurrentArea()
    }
}

extension EventsViewController: EventDetailCardViewDelegate {
    func didTapViewDetails(_ event: EventModel) {
        let detailVC = EventDetailsViewController()
        detailVC.event = event
        detailVC.modalPresentationStyle = .fullScreen
        present(detailVC, animated: true)
    }
    
    func didTapClose() {
        mapView.deselectAnnotation(selectedEvent, animated: true)
        hideEventDetail()
    }
}

extension EventsViewController {
    private func setupKeyboardNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }
    
    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardSize = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else {
            return
        }
        
        UIView.animate(withDuration: 0.3) {
        }
    }
    
    @objc private func keyboardWillHide(notification: NSNotification) {
        UIView.animate(withDuration: 0.3) {
        }
    }
    
    private func setupKeyboardDismissHandling() {
        setupTapGestureForKeyboardDismiss()
        
        categoriesScrollView.delegate = self
        
        searchBar.enablesReturnKeyAutomatically = true
        searchBar.returnKeyType = .search
    }
    
    private func setupTapGestureForKeyboardDismiss() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    private func dismissKeyboardOnScroll() {
        if searchBar.isFirstResponder {
            searchBar.resignFirstResponder()
        }
    }
}
