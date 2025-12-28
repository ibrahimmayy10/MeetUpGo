//
//  LocationPickerViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 11.09.2025.
//

import UIKit
import MapKit
import CoreLocation

protocol LocationPickerDelegate: AnyObject {
    func didSelectLocation(_ location: CLLocationCoordinate2D, address: String, placeName: String?)
}

class LocationPickerViewController: UIViewController {
    
    weak var delegate: LocationPickerDelegate?
    private let locationManager = CLLocationManager()
    private var selectedCoordinate: CLLocationCoordinate2D?
    private var selectedAddress = ""
    private var selectedPlaceName: String?
    private var hasSetInitialLocation = false
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
    }
    
    private lazy var searchController: UISearchController = {
        let searchController = UISearchController(searchResultsController: nil)
        searchController.searchBar.placeholder = NSLocalizedString("search_location_placeholder", value: "Konum ara...", comment: "Search location placeholder")
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.hidesNavigationBarDuringPresentation = false
        searchController.searchBar.tintColor = Colors.primary
        return searchController
    }()
    
    private lazy var mapView: MKMapView = {
        let mapView = MKMapView()
        mapView.translatesAutoresizingMaskIntoConstraints = false
        mapView.showsUserLocation = true
        mapView.userTrackingMode = .none
        mapView.mapType = .standard
        return mapView
    }()
    
    private lazy var selectedLocationView: UIView = {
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
    
    private lazy var locationIconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "mappin.circle.fill")
        imageView.tintColor = Colors.primary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var placeNameLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textColor = Colors.primary
        label.numberOfLines = 1
        return label
    }()
    
    private lazy var addressLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = .darkGray
        label.numberOfLines = 2
        return label
    }()
    
    private lazy var selectLocationButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("select_this_location_button", value: "Bu Konumu Seç", comment: "Select this location button"), for: .normal)
        button.backgroundColor = Colors.primary
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.layer.cornerRadius = 12
        button.addTarget(self, action: #selector(selectLocationButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var currentLocationButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = Colors.white
        button.setImage(UIImage(systemName: "location.fill"), for: .normal)
        button.tintColor = Colors.primary
        button.layer.cornerRadius = 25
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.layer.shadowRadius = 4
        button.layer.shadowOpacity = 0.2
        button.addTarget(self, action: #selector(currentLocationButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var centerPinImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "mappin")
        imageView.tintColor = Colors.primary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        setupLocationManager()
        setupMapView()
        setupSearchController()
        setupGestures()
        checkLocationAuthorizationAndSetInitialLocation()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }
    
}

extension LocationPickerViewController {
    private func updateLocationInfo() {
        let center = mapView.region.center
        selectedCoordinate = center
        
        let location = CLLocation(latitude: center.latitude, longitude: center.longitude)
        reverseGeocodeLocation(location)
    }
    
    private func reverseGeocodeLocation(_ location: CLLocation) {
        let geocoder = CLGeocoder()
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                if let error = error {
                    print("Reverse geocoding error: \(error.localizedDescription)")
                    self.showGenericLocationInfo(for: location.coordinate)
                    return
                }
                
                guard let placemark = placemarks?.first else {
                    self.showGenericLocationInfo(for: location.coordinate)
                    return
                }
                
                self.updateLocationDisplay(with: placemark)
            }
        }
    }
    
    private func updateLocationDisplay(with placemark: CLPlacemark) {
        selectedPlaceName = placemark.name ?? placemark.thoroughfare ?? NSLocalizedString("selected_location_default", value: "Seçilen Konum", comment: "Selected location default")
        
        var addressComponents: [String] = []
        
        if let thoroughfare = placemark.thoroughfare {
            addressComponents.append(thoroughfare)
        }
        if let subLocality = placemark.subLocality {
            addressComponents.append(subLocality)
        }
        if let locality = placemark.locality {
            addressComponents.append(locality)
        }
        if let administrativeArea = placemark.administrativeArea {
            addressComponents.append(administrativeArea)
        }
        
        selectedAddress = addressComponents.joined(separator: ", ")
        
        placeNameLabel.text = selectedPlaceName
        addressLabel.text = selectedAddress
        
        showSelectedLocationView()
    }
    
    private func showGenericLocationInfo(for coordinate: CLLocationCoordinate2D) {
        selectedPlaceName = NSLocalizedString("selected_location_default", value: "Seçilen Konum", comment: "Selected location default")
        selectedAddress = String(format: "%.4f, %.4f", coordinate.latitude, coordinate.longitude)
        
        placeNameLabel.text = selectedPlaceName
        addressLabel.text = selectedAddress
        
        showSelectedLocationView()
    }
    
    private func showSelectedLocationView() {
        selectedLocationView.isHidden = false
        UIView.animate(withDuration: 0.3) {
            self.selectedLocationView.alpha = 1.0
        }
    }
    
    private func showLocationServicesAlert() {
        let alert = UIAlertController(
            title: NSLocalizedString("location_services_disabled_title", value: "Konum Servisleri Kapalı", comment: "Location services disabled title"),
            message: NSLocalizedString("location_services_disabled_message", value: "Mevcut konumunuzu kullanmak için lütfen konum servislerini açın.", comment: "Location services disabled message"),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("settings_button", value: "Ayarlar", comment: "Settings button"),
            style: .default
        ) { _ in
            if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsUrl)
            }
        })
        
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("cancel_button", value: "İptal", comment: "Cancel button"),
            style: .cancel
        ))
        
        present(alert, animated: true)
    }
    
    private func searchForLocation(query: String) {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.region = mapView.region
        
        let search = MKLocalSearch(request: request)
        search.start { [weak self] response, error in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                if let error = error {
                    print("Search error: \(error.localizedDescription)")
                    return
                }
                
                guard let response = response, let firstItem = response.mapItems.first else {
                    print("No search results found")
                    return
                }
                
                let coordinate = firstItem.placemark.coordinate
                let region = MKCoordinateRegion(center: coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000)
                self.mapView.setRegion(region, animated: true)
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.updateLocationInfo()
                }
            }
        }
    }
}

extension LocationPickerViewController {
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        title = NSLocalizedString("select_location_title", value: "Konum Seç", comment: "Select location title")
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "xmark"),
            style: .plain,
            target: self,
            action: #selector(dismissViewController)
        )
        
        navigationItem.leftBarButtonItem?.tintColor = Colors.primary
        
        view.addViews(mapView, centerPinImageView, currentLocationButton, selectedLocationView)
        
        selectedLocationView.addViews(locationIconImageView, placeNameLabel, addressLabel, selectLocationButton)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        mapView.anchor(
            top: view.safeAreaLayoutGuide.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.bottomAnchor
        )
        
        centerPinImageView.anchor(
            centerX: mapView.centerXAnchor,
            centerY: mapView.centerYAnchor,
            width: 30,
            height: 30
        )
        centerPinImageView.transform = CGAffineTransform(translationX: 0, y: -15)
        
        currentLocationButton.anchor(
            right: view.rightAnchor,
            bottom: selectedLocationView.topAnchor,
            paddingRight: 20,
            paddingBottom: 20,
            width: 50,
            height: 50
        )
        
        selectedLocationView.anchor(
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.safeAreaLayoutGuide.bottomAnchor,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 20,
            height: 140
        )
        
        locationIconImageView.anchor(
            top: selectedLocationView.topAnchor,
            left: selectedLocationView.leftAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            width: 24,
            height: 24
        )
        
        placeNameLabel.anchor(
            top: selectedLocationView.topAnchor,
            left: locationIconImageView.rightAnchor,
            right: selectedLocationView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 12,
            paddingRight: 16
        )
        
        addressLabel.anchor(
            top: placeNameLabel.bottomAnchor,
            left: locationIconImageView.rightAnchor,
            right: selectedLocationView.rightAnchor,
            paddingTop: 4,
            paddingLeft: 12,
            paddingRight: 16
        )
        
        selectLocationButton.anchor(
            top: addressLabel.bottomAnchor,
            left: selectedLocationView.leftAnchor,
            right: selectedLocationView.rightAnchor,
            bottom: selectedLocationView.bottomAnchor,
            paddingTop: 12,
            paddingLeft: 16,
            paddingRight: 16,
            paddingBottom: 16,
            height: 44
        )
    }
}

extension LocationPickerViewController {
    private func checkLocationAuthorizationAndSetInitialLocation() {
        switch CLLocationManager.authorizationStatus() {
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.requestLocation()
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            setDefaultLocation()
        @unknown default:
            setDefaultLocation()
        }
    }
    
    private func setDefaultLocation() {
        let defaultLocation = CLLocationCoordinate2D(latitude: 41.0082, longitude: 28.9784)
        setMapLocation(defaultLocation)
    }
    
    private func setMapLocation(_ coordinate: CLLocationCoordinate2D) {
        let region = MKCoordinateRegion(center: coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000)
        mapView.setRegion(region, animated: false)
        hasSetInitialLocation = true
        
        updateLocationInfo()
    }
        
    private func setupMapView() {
        mapView.delegate = self
    }
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
    }
    
    private func setupSearchController() {
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        searchController.searchResultsUpdater = self
        definesPresentationContext = true
    }
    
    private func setupGestures() {
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(mapPanned))
        mapView.addGestureRecognizer(panGesture)
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(mapTapped))
        mapView.addGestureRecognizer(tapGesture)
    }
}

extension LocationPickerViewController {
    @objc private func dismissViewController() {
        dismiss(animated: true)
    }
    
    @objc private func selectLocationButtonTapped() {
        guard let coordinate = selectedCoordinate else { return }
        delegate?.didSelectLocation(coordinate, address: selectedAddress, placeName: selectedPlaceName)
        dismiss(animated: true)
    }
    
    @objc private func currentLocationButtonTapped() {
        guard CLLocationManager.locationServicesEnabled() else {
            showLocationServicesAlert()
            return
        }
        
        switch CLLocationManager.authorizationStatus() {
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.requestLocation()
        case .denied, .restricted:
            showLocationServicesAlert()
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        @unknown default:
            showLocationServicesAlert()
        }
    }
    
    @objc private func mapPanned(_ gesture: UIPanGestureRecognizer) {
        if gesture.state == .ended {
            updateLocationInfo()
        }
    }
    
    @objc private func mapTapped(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: mapView)
        let coordinate = mapView.convert(point, toCoordinateFrom: mapView)
        
        let region = MKCoordinateRegion(center: coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000)
        mapView.setRegion(region, animated: true)
    }
}

extension LocationPickerViewController: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            if !self.hasSetInitialLocation {
                self.setMapLocation(location.coordinate)
            } else {
                let region = MKCoordinateRegion(center: location.coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000)
                self.mapView.setRegion(region, animated: true)
            }
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            if !self.hasSetInitialLocation {
                self.setDefaultLocation()
            }
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            if !hasSetInitialLocation {
                locationManager.requestLocation()
            }
        case .denied:
            if !hasSetInitialLocation {
                setDefaultLocation()
            }
        case .restricted:
            if !hasSetInitialLocation {
                setDefaultLocation()
            }
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        @unknown default:
            if !hasSetInitialLocation {
                setDefaultLocation()
            }
        }
    }
}

extension LocationPickerViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        updateLocationInfo()
    }
}

extension LocationPickerViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        guard let searchText = searchController.searchBar.text,
              !searchText.trimmingCharacters(in: .whitespaces).isEmpty else {
            return
        }
        
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(performSearch), object: nil)
        perform(#selector(performSearch), with: searchText, afterDelay: 0.5)
    }
    
    @objc private func performSearch(_ searchText: String) {
        searchForLocation(query: searchText)
    }
}
