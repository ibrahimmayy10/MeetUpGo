//
//  HomeViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 3.09.2025.
//

import UIKit
import CoreLocation
import MapKit

protocol HomeViewControllerProtocol: AnyObject {
    func setUserInfo(_ user: UserModel)
    func userLoadDidFail(with error: ServiceHomeError)
    func popularEventsLoaded(_ events: [EventModel])
    func eventsLoadDidFail(with error: ServiceHomeError)
    func noPopularEventsFound()
    func eventsLoadingStarted()
    func eventsLoadingFinished()
    func eventsDidFilter(_ events: [EventModel])
    func searchResultsDidUpdate(_ events: [EventModel])
    func searchDidClear()
    func searchDidFail(with error: ServiceHomeError)
    func recommendedEventsLoaded(_ events: [EventModel])
    func noRecommendedEventsFound()
    func recommendationsLoadingStarted()
    func recommendationsLoadingFinished()
}

class HomeViewController: UIViewController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
    }
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.refreshControl = refreshControl
        scrollView.keyboardDismissMode = .onDrag
        scrollView.delegate = self
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var refreshControl: UIRefreshControl = {
        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        return refreshControl
    }()
    
    private lazy var headerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowRadius = 8
        view.layer.shadowOpacity = 0.1
        return view
    }()
    
    private lazy var meetupgoLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("meet_up_go", value: "MeetUpGo", comment: "Meet up go")
        label.font = .systemFont(ofSize: 24, weight: .bold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var profileImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.tintColor = Colors.primary
        imageView.layer.cornerRadius = 20
        imageView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFill
        return imageView
    }()
    
    private lazy var welcomeLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 18, weight: .medium)
        label.textColor = Colors.textSecondary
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
    
    private lazy var categoriesLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("categories", comment: "")
        label.font = .systemFont(ofSize: 20, weight: .semibold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var categoriesCollectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 12
        layout.minimumInteritemSpacing = 12
        
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .clear
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.contentInset = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 20)
        
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(CategoryCollectionViewCell.self, forCellWithReuseIdentifier: "CategoryCell")
        return collectionView
    }()
    
    private lazy var popularEventsLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("popular_events", comment: "")
        label.font = .systemFont(ofSize: 20, weight: .semibold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var seeAllButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("view_all", comment: ""), for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        button.setTitleColor(Colors.primary, for: .normal)
        button.addTarget(self, action: #selector(seeAllButtonTapped), for: .touchUpInside)
        return button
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
        tableView.register(PopularEventTableViewCell.self, forCellReuseIdentifier: "EventCell")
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
        imageView.image = UIImage(systemName: "calendar.badge.exclamationmark")
        imageView.tintColor = Colors.textSecondary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var noEventsLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_popular_events_label", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        return label
    }()
    
    private lazy var noEventsSubLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_popular_events_sublabel", comment: "")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var eventsLoadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = Colors.primary
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    private lazy var recommendedLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("recommended_for_you", comment: "")
        label.font = .systemFont(ofSize: 20, weight: .semibold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var recommendedSubLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("recommended_for_you_sublabel", comment: "")
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.textColor = Colors.textSecondary
        return label
    }()
    
    private lazy var recommendedTableView: UITableView = {
        let tableView = UITableView()
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = false
        tableView.isScrollEnabled = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(PopularEventTableViewCell.self, forCellReuseIdentifier: "RecommendedCell")
        return tableView
    }()
    
    private lazy var recommendedLoadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = Colors.primary
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    private lazy var noRecommendedView: UIView = {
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
    
    private lazy var noRecommendedImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "sparkles")
        imageView.tintColor = Colors.textSecondary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var noRecommendedLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_recommended_events_label", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        return label
    }()
    
    private lazy var noRecommendedSubLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_recommended_events_sublabel", comment: "")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private var recommendedTableViewHeightConstraint: NSLayoutConstraint!
    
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
    
    private lazy var searchTableView: UITableView = {
        let tableView = UITableView()
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = false
        tableView.isHidden = true
        tableView.keyboardDismissMode = .onDrag
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(PopularEventTableViewCell.self, forCellReuseIdentifier: "SearchEventCell")
        return tableView
    }()
    
    private lazy var searchLoadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = Colors.primary
        indicator.hidesWhenStopped = true
        indicator.isHidden = true
        return indicator
    }()
    
    private lazy var noSearchResultsView: UIView = {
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
    
    private lazy var noSearchResultsImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "magnifyingglass")
        imageView.tintColor = Colors.textSecondary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var noSearchResultsLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_search_result_label", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        return label
    }()
    
    private lazy var noSearchResultsSubLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_search_result_sublabel", comment: "")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var eventsMapLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("discover_events", comment: "")
        label.font = .systemFont(ofSize: 20, weight: .semibold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var mapContainerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowOpacity = 0.1
        view.layer.shadowRadius = 8
        return view
    }()
    
    private lazy var mapTitleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("event_map", comment: "")
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var mapView: MKMapView = {
        let mapView = MKMapView()
        mapView.translatesAutoresizingMaskIntoConstraints = false
        mapView.layer.cornerRadius = 12
        mapView.isScrollEnabled = false
        mapView.isZoomEnabled = false
        mapView.isUserInteractionEnabled = false
        mapView.delegate = self
        return mapView
    }()
    
    private lazy var discoverButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("discover", comment: ""), for: .normal)
        button.setTitleColor(Colors.primary, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        button.backgroundColor = Colors.secondary
        button.layer.cornerRadius = 12
        button.addTarget(self, action: #selector(discoverButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var createEventFAB: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "plus"), for: .normal)
        button.backgroundColor = Colors.primary
        button.tintColor = .white
        button.layer.cornerRadius = 28
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 4)
        button.layer.shadowRadius = 12
        button.layer.shadowOpacity = 0.3
        button.addTarget(self, action: #selector(createEventButton_Clicked), for: .touchUpInside)
        return button
    }()
    
    private let categories = [
        ("🎵", NSLocalizedString("music", comment: ""), UIColor.systemPink, "music"),
        ("🍕", NSLocalizedString("meal", comment: ""), UIColor.systemOrange, "meal"),
        ("⚽", NSLocalizedString("sports", comment: ""), UIColor.systemGreen, "sports"),
        ("🎨", NSLocalizedString("art", comment: ""), UIColor.systemPurple, "art"),
        ("💼", NSLocalizedString("job", comment: ""), Colors.primary, "job"),
        ("🌍", NSLocalizedString("travel", comment: ""), UIColor.systemBlue, "travel"),
        ("📚", NSLocalizedString("education", comment: ""), UIColor.systemTeal, "education"),
        ("🎬", NSLocalizedString("entertainment", comment: ""), UIColor.systemCyan, "entertainment"),
        ("💪", NSLocalizedString("fitness", comment: ""), UIColor.systemMint, "fitness"),
        ("🎮", NSLocalizedString("gaming", comment: ""), UIColor.systemIndigo, "gaming")
    ]
    
    private let locationManager = CLLocationManager()
    private var userLocation: CLLocation?
    private let maxDistanceKm: Double = 50.0
    
    private var viewModel: HomeViewModelProtocol!
    
    private var eventsTableViewHeightConstraint: NSLayoutConstraint!
    private var popularHeaderTopConstraint: NSLayoutConstraint!
    private var recommendedSectionHeight: CGFloat = 0
    
    private var searchTimer: Timer?
    private var isSearchMode = false
    
    private var previousScrollOffset: CGFloat = 0
    private var isFABVisible = true
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupViewModel()
        setupUI()
        setupSearchUI()
        setupLocationManager()
        loadUserData()
        setupKeyboardDismissalRecognizers()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }
    
    @objc private func discoverButtonTapped() {
        let vc = EventsViewController()
        vc.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(vc, animated: true)
    }
    
    @objc private func createEventButton_Clicked() {
        let vc = CreateEventViewController()
        vc.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(vc, animated: true)
    }
    
    @objc private func seeAllButtonTapped() {
        if viewModel.nearbyPopularEvents.isEmpty {
            let alert = UIAlertController(
                title: NSLocalizedString("events_not_found_message", comment: ""),
                message: NSLocalizedString("events_not_found_submessage", comment: ""),
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
            present(alert, animated: true)
        } else {
            let vc = PopularEventsViewController()
            vc.events = viewModel.popularEvents
            vc.userLocation = userLocation
            vc.hidesBottomBarWhenPushed = true
            navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @objc private func handleRefresh() {
        viewModel.refreshEvents()
    }
    
    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: view)
        let searchBarFrame = searchBar.convert(searchBar.bounds, to: view)
        
        if !searchBarFrame.contains(location) {
            searchBar.resignFirstResponder()
        }
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
}

extension HomeViewController {
    private func setupViewModel() {
        viewModel = HomeViewModel()
        viewModel.delegate = self
    }
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func setupUI() {
        view.backgroundColor = Colors.secondary
        
        view.addViews(
            loadingView,
            scrollView,
            createEventFAB
        )
        
        loadingView.addSubview(activityIndicator)
        scrollView.addSubview(contentView)
        
        let popularEventsHeaderView = UIView()
        popularEventsHeaderView.translatesAutoresizingMaskIntoConstraints = false
        
        let recommendedHeaderView = UIView()
        recommendedHeaderView.translatesAutoresizingMaskIntoConstraints = false
        
        contentView.addViews(
            headerView,
            searchBar,
            eventsMapLabel,
            mapContainerView,
            categoriesLabel,
            categoriesCollectionView,
            recommendedHeaderView,
            recommendedTableView,
            noRecommendedView,
            recommendedLoadingIndicator,
            popularEventsHeaderView,
            eventsTableView,
            noEventsView,
            eventsLoadingIndicator,
        )
        
        mapContainerView.addViews(
            mapTitleLabel,
            mapView,
            discoverButton
        )
        
        popularEventsHeaderView.addViews(
            popularEventsLabel,
            seeAllButton
        )
        
        recommendedHeaderView.addViews(
            recommendedLabel,
            recommendedSubLabel
        )
        
        headerView.addViews(
            meetupgoLabel,
            profileImageView,
            welcomeLabel
        )
        
        noEventsView.addViews(
            noEventsImageView,
            noEventsLabel,
            noEventsSubLabel
        )
        
        noRecommendedView.addViews(
            noRecommendedImageView,
            noRecommendedLabel,
            noRecommendedSubLabel
        )
                
        setupConstraints(
            popularEventsHeaderView: popularEventsHeaderView,
            recommendedHeaderView: recommendedHeaderView
        )
    }
    
    private func setupConstraints(popularEventsHeaderView: UIView, recommendedHeaderView: UIView) {
        loadingView.anchor(
            top: view.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.bottomAnchor
        )
        
        activityIndicator.anchor(
            centerX: loadingView.centerXAnchor,
            centerY: loadingView.centerYAnchor
        )
        
        createEventFAB.anchor(
            right: view.rightAnchor,
            bottom: view.bottomAnchor,
            paddingRight: 16,
            paddingBottom: 16,
            width: 56,
            height: 56
        )
        
        scrollView.anchor(
            top: view.topAnchor,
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
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 100
        )
        
        meetupgoLabel.anchor(
            top: headerView.topAnchor,
            left: headerView.leftAnchor,
            paddingTop: 16,
            paddingLeft: 20
        )
        
        profileImageView.anchor(
            right: headerView.rightAnchor,
            centerY: meetupgoLabel.centerYAnchor,
            paddingRight: 20,
            width: 40,
            height: 40
        )
        
        welcomeLabel.anchor(
            top: meetupgoLabel.bottomAnchor,
            left: headerView.leftAnchor,
            paddingTop: 8,
            paddingLeft: 20
        )
        
        searchBar.anchor(
            top: headerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            height: 44
        )
        
        eventsMapLabel.anchor(
            top: searchBar.bottomAnchor,
            left: contentView.leftAnchor,
            paddingTop: 24,
            paddingLeft: 20
        )
        
        mapContainerView.anchor(
            top: eventsMapLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20,
            height: 240
        )
        
        mapTitleLabel.anchor(
            top: mapContainerView.topAnchor,
            left: mapContainerView.leftAnchor,
            right: mapContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        mapView.anchor(
            top: mapTitleLabel.bottomAnchor,
            left: mapContainerView.leftAnchor,
            right: mapContainerView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 16,
            paddingRight: 16,
            height: 120
        )
        
        discoverButton.anchor(
            top: mapView.bottomAnchor,
            left: mapContainerView.leftAnchor,
            right: mapContainerView.rightAnchor,
            bottom: mapContainerView.bottomAnchor,
            paddingTop: 12,
            paddingLeft: 16,
            paddingRight: 16,
            paddingBottom: 16,
            height: 40
        )
        
        categoriesLabel.anchor(
            top: mapContainerView.bottomAnchor,
            left: contentView.leftAnchor,
            paddingTop: 24,
            paddingLeft: 20
        )
        
        categoriesCollectionView.anchor(
            top: categoriesLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 12,
            height: 80
        )
        
        recommendedHeaderView.anchor(
            top: categoriesCollectionView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 24,
            paddingLeft: 20,
            paddingRight: 20,
            height: 50
        )
        
        recommendedLabel.anchor(
            top: recommendedHeaderView.topAnchor,
            left: recommendedHeaderView.leftAnchor
        )
        
        recommendedSubLabel.anchor(
            top: recommendedLabel.bottomAnchor,
            left: recommendedHeaderView.leftAnchor,
            paddingTop: 4
        )
        
        recommendedLoadingIndicator.anchor(
            top: recommendedHeaderView.bottomAnchor,
            centerX: contentView.centerXAnchor,
            paddingTop: 50
        )
        
        recommendedTableView.anchor(
            top: recommendedHeaderView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        recommendedTableViewHeightConstraint = recommendedTableView.heightAnchor.constraint(equalToConstant: 0)
        recommendedTableViewHeightConstraint.isActive = true
        
        noRecommendedView.anchor(
            top: recommendedHeaderView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20,
            height: 180
        )
        
        noRecommendedImageView.anchor(
            top: noRecommendedView.topAnchor,
            centerX: noRecommendedView.centerXAnchor,
            paddingTop: 30,
            width: 40,
            height: 40
        )
        
        noRecommendedLabel.anchor(
            top: noRecommendedImageView.bottomAnchor,
            left: noRecommendedView.leftAnchor,
            right: noRecommendedView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        noRecommendedSubLabel.anchor(
            top: noRecommendedLabel.bottomAnchor,
            left: noRecommendedView.leftAnchor,
            right: noRecommendedView.rightAnchor,
            paddingTop: 6,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        let topConstraintFromTable = popularEventsHeaderView.topAnchor.constraint(
            equalTo: recommendedTableView.bottomAnchor,
            constant: 24
        )
        
        let topConstraintFromNoRecommended = popularEventsHeaderView.topAnchor.constraint(
            equalTo: noRecommendedView.bottomAnchor,
            constant: 24
        )
        
        popularHeaderTopConstraint = topConstraintFromTable
        popularHeaderTopConstraint.isActive = true
        
        popularEventsHeaderView.anchor(
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingLeft: 20,
            paddingRight: 20,
            height: 30
        )
        
        popularEventsLabel.anchor(
            left: popularEventsHeaderView.leftAnchor,
            centerY: popularEventsHeaderView.centerYAnchor
        )
        
        seeAllButton.anchor(
            right: popularEventsHeaderView.rightAnchor,
            centerY: popularEventsHeaderView.centerYAnchor
        )
        
        eventsLoadingIndicator.anchor(
            top: popularEventsHeaderView.bottomAnchor,
            centerX: contentView.centerXAnchor,
            paddingTop: 50
        )
        
        eventsTableView.anchor(
            top: popularEventsHeaderView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 8
        )
        
        eventsTableViewHeightConstraint = eventsTableView.heightAnchor.constraint(equalToConstant: 0)
        eventsTableViewHeightConstraint.isActive = true
        
        noEventsView.anchor(
            top: popularEventsHeaderView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 20,
            height: 180
        )
        
        noEventsImageView.anchor(
            top: noEventsView.topAnchor,
            centerX: noEventsView.centerXAnchor,
            paddingTop: 40,
            width: 50,
            height: 50
        )
        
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
    }
    
    func setupSearchUI() {
        contentView.addViews(searchTableView, searchLoadingIndicator, noSearchResultsView)
        
        noSearchResultsView.addViews(
            noSearchResultsImageView,
            noSearchResultsLabel,
            noSearchResultsSubLabel
        )
        
        searchTableView.anchor(
            top: searchBar.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 20
        )
        
        searchLoadingIndicator.anchor(
            top: searchBar.bottomAnchor,
            centerX: contentView.centerXAnchor,
            paddingTop: 50
        )
        
        noSearchResultsView.anchor(
            top: searchBar.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            height: 200
        )
        
        noSearchResultsImageView.anchor(
            top: noSearchResultsView.topAnchor,
            centerX: noSearchResultsView.centerXAnchor,
            paddingTop: 40,
            width: 50,
            height: 50
        )
        
        noSearchResultsLabel.anchor(
            top: noSearchResultsImageView.bottomAnchor,
            left: noSearchResultsView.leftAnchor,
            right: noSearchResultsView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        noSearchResultsSubLabel.anchor(
            top: noSearchResultsLabel.bottomAnchor,
            left: noSearchResultsView.leftAnchor,
            right: noSearchResultsView.rightAnchor,
            paddingTop: 8,
            paddingLeft: 20,
            paddingRight: 20
        )
    }
}

extension HomeViewController {
    private func requestLocationAndLoadEvents() {
        checkLocationAuthorizationStatus()
    }
    
    private func checkLocationAuthorizationStatus() {
        switch locationManager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            requestLocation()
        case .denied, .restricted:
            loadPopularEventsWithLocation()
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        @unknown default:
            loadPopularEventsWithLocation()
        }
    }
    
    private func requestLocation() {
        guard locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways else {
            loadPopularEventsWithLocation()
            return
        }
        
        if userLocation == nil {
            locationManager.startUpdatingLocation()
        } else {
            loadPopularEventsWithLocation()
        }
    }
    
    private func filterEventsByLocation(_ events: [EventModel]) -> [EventModel] {
        guard let userLocation = userLocation else {
            return events
        }
        
        let filteredEvents = events.filter { event in
            let eventLocation = CLLocation(latitude: event.eventLocation.latitude, longitude: event.eventLocation.longitude)
            let distanceInMeters = userLocation.distance(from: eventLocation)
            let distanceInKm = distanceInMeters / 1000.0
            
            return distanceInKm <= maxDistanceKm
        }
        
        return filteredEvents
    }
    
    private func sortEventsByPopularity(_ events: [EventModel]) -> [EventModel] {
        return events.sorted { event1, event2 in
            let participants1 = event1.participants?.count ?? 0
            let participants2 = event2.participants?.count ?? 0
            
            if participants1 == participants2 {
                return event1.eventDate < event2.eventDate
            }
            
            return participants1 > participants2
        }
    }
}

extension HomeViewController {
    private func loadPopularEventsWithLocation() {
        showLoading(true)
        viewModel.loadPopularEvents()
    }
    
    private func loadUserData() {
        showLoading(true)
        viewModel.loadUserData()
    }
    
    private func showLoading(_ show: Bool) {
        loadingView.isHidden = !show
        view.bringSubviewToFront(loadingView)
        
        if show {
            activityIndicator.startAnimating()
        } else {
            activityIndicator.stopAnimating()
            refreshControl.endRefreshing()
        }
    }
}

extension HomeViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        searchTimer?.invalidate()
        
        let trimmedText = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmedText.isEmpty {
            hideSearchMode()
            viewModel.clearSearch()
            return
        }
        
        showSearchMode()
        showSearchLoading()
        
        searchTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
            self?.performSearch(with: trimmedText)
        }
    }
    
    private func performSearch(with query: String) {
        viewModel.searchEvents(with: query)
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
        
        if let searchText = searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines),
           !searchText.isEmpty {
            showSearchMode()
            showSearchLoading()
            viewModel.searchEvents(with: searchText)
        }
    }
    
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(true, animated: true)
        
        if let text = searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines),
           !text.isEmpty {
            showSearchMode()
        }
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        searchBar.setShowsCancelButton(false, animated: true)
        hideSearchMode()
        viewModel.clearSearch()
    }
}

extension HomeViewController: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        userLocation = location
        locationManager.stopUpdatingLocation()
        
        viewModel.updateUserLocation(location)
        
        loadPopularEventsWithLocation()
    }
    
    private func updateMapWithUserLocation(_ location: CLLocation) {
        let region = MKCoordinateRegion(center: location.coordinate, latitudinalMeters: 2000, longitudinalMeters: 2000)
        mapView.setRegion(region, animated: true)
        
        mapView.removeAnnotations(mapView.annotations)
        
        let userAnnotation = UserAnnotation(
            coordinate: location.coordinate,
            profileImage: profileImageView.image
        )
        mapView.addAnnotation(userAnnotation)
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationManager.stopUpdatingLocation()
        loadPopularEventsWithLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            requestLocation()
        case .denied:
            loadPopularEventsWithLocation()
        case .restricted:
            loadPopularEventsWithLocation()
        case .notDetermined:
            break
        @unknown default:
            loadPopularEventsWithLocation()
        }
    }
}

extension HomeViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return categories.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "CategoryCell", for: indexPath) as! CategoryCollectionViewCell
        let category = categories[indexPath.item]
        cell.configure(emoji: category.0, title: category.1, color: category.2)
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let selectedCategory = categories[indexPath.item].3
        
        let eventsViewController = EventsViewController()
        eventsViewController.hidesBottomBarWhenPushed = true
        eventsViewController.selectedCategory = selectedCategory
        eventsViewController.selectCategory(selectedCategory)
        navigationController?.pushViewController(eventsViewController, animated: true)
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 80, height: 80)
    }
}

extension HomeViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView == searchTableView {
            return viewModel.filteredEvents.count
        } else if tableView == eventsTableView {
            return viewModel.nearbyPopularEvents.count
        } else if tableView == recommendedTableView {
            return viewModel.recommendedEvents.count
        } else {
            return 0
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if tableView == searchTableView {
            let cell = tableView.dequeueReusableCell(withIdentifier: "SearchEventCell", for: indexPath) as! PopularEventTableViewCell
            let event = viewModel.filteredEvents[indexPath.row]
            cell.configure(event: event)
            return cell
        } else if tableView == eventsTableView {
            let cell = tableView.dequeueReusableCell(withIdentifier: "EventCell", for: indexPath) as! PopularEventTableViewCell
            let event = viewModel.nearbyPopularEvents[indexPath.row]
            cell.configure(event: event)
            return cell
        } else if tableView == recommendedTableView {
            let cell = tableView.dequeueReusableCell(withIdentifier: "RecommendedCell", for: indexPath) as! PopularEventTableViewCell
            let event = viewModel.recommendedEvents[indexPath.row]
            cell.configure(event: event)
            return cell
        } else {
            return UITableViewCell()
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 96
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        let selectedEvent: EventModel
        
        if tableView == searchTableView {
            selectedEvent = viewModel.filteredEvents[indexPath.row]
        } else if tableView == recommendedTableView {
            selectedEvent = viewModel.recommendedEvents[indexPath.row]
        } else {
            selectedEvent = viewModel.nearbyPopularEvents[indexPath.row]
        }
        
        let eventDetailVC = EventDetailsViewController()
        eventDetailVC.event = selectedEvent
        eventDetailVC.modalPresentationStyle = .fullScreen
        present(eventDetailVC, animated: true)
    }
}

extension HomeViewController: HomeViewControllerProtocol {
    func setUserInfo(_ user: UserModel) {
        showLoading(false)
        welcomeLabel.text = String(format: NSLocalizedString("welcome_name_surname", comment: ""), "\(user.name) \(user.surname)")
        
        if let url = URL(string: user.imageUrl) {
            loadImage(from: url)
        } else {
            profileImageView.image = UIImage(systemName: "person.circle.fill")
        }
        
        requestLocationAndLoadEvents()
    }
    
    func userLoadDidFail(with error: ServiceHomeError) {
        showLoading(false)
        let alert = UIAlertController(title: NSLocalizedString("error_title", comment: ""), message: error.localizedDescription, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        alert.addAction(UIAlertAction(title: NSLocalizedString("try_again", comment: ""), style: .default) { _ in
            self.loadUserData()
        })
        present(alert, animated: true)
        
        requestLocationAndLoadEvents()
    }
    
    func popularEventsLoaded(_ events: [EventModel]) {
        showLoading(false)
        
        eventsTableView.isHidden = false
        noEventsView.isHidden = true
        
        let tableViewHeight = CGFloat(events.count * 96)
        eventsTableViewHeightConstraint.constant = tableViewHeight
        
        eventsTableView.reloadData()
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    func eventsLoadDidFail(with error: ServiceHomeError) {
        showLoading(false)
        
        eventsTableView.isHidden = true
        noEventsView.isHidden = false
        
        noEventsImageView.image = UIImage(systemName: "exclamationmark.triangle")
        noEventsLabel.text = NSLocalizedString("events_not_found_message", comment: "")
        noEventsSubLabel.text = NSLocalizedString("events_not_found_submessage", comment: "")
        
        let alert = UIAlertController(title: NSLocalizedString("error_title", comment: ""), message: error.localizedDescription, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        alert.addAction(UIAlertAction(title: NSLocalizedString("try_again", comment: ""), style: .default) { _ in
            self.requestLocationAndLoadEvents()
        })
        present(alert, animated: true)
    }
    
    func noPopularEventsFound() {
        showLoading(false)
        
        eventsTableView.isHidden = true
        noEventsView.isHidden = false
        
        noEventsImageView.image = UIImage(systemName: "calendar.badge.exclamationmark")
        noEventsLabel.text = NSLocalizedString("events_not_found_message", comment: "")
        noEventsSubLabel.text = NSLocalizedString("events_not_found_submessage", comment: "")
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    func eventsLoadingStarted() {
        eventsLoadingIndicator.startAnimating()
        eventsTableView.isHidden = true
        noEventsView.isHidden = true
    }
    
    func eventsLoadingFinished() {
        eventsLoadingIndicator.stopAnimating()
    }
    
    func searchResultsDidUpdate(_ events: [EventModel]) {
        searchLoadingIndicator.stopAnimating()
        
        if events.isEmpty {
            searchTableView.isHidden = true
            noSearchResultsView.isHidden = false
        } else {
            searchTableView.isHidden = false
            noSearchResultsView.isHidden = true
            searchTableView.reloadData()
        }
    }
    
    func searchDidClear() {
        searchTimer?.invalidate()
        hideSearchMode()
    }
    
    func searchDidFail(with error: ServiceHomeError) {
        searchLoadingIndicator.stopAnimating()
        showError(error)
    }
    
    func eventsDidFilter(_ events: [EventModel]) {
        if !isSearchMode {
            eventsTableView.reloadData()
            updateTableViewHeight()
        }
    }
    
    private func updateTableViewHeight() {
        let tableViewHeight = CGFloat(viewModel.nearbyPopularEvents.count * 96)
        eventsTableViewHeightConstraint.constant = tableViewHeight
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    private func updateRecommendedSectionConstraints(hasRecommendations: Bool) {
        popularHeaderTopConstraint.isActive = false
        
        if hasRecommendations {
            if let popularHeader = contentView.subviews.first(where: {
                $0.subviews.contains(where: { $0 === popularEventsLabel })
            }) {
                popularHeaderTopConstraint = popularHeader.topAnchor.constraint(
                    equalTo: recommendedTableView.bottomAnchor,
                    constant: 24
                )
            }
        } else {
            if let popularHeader = contentView.subviews.first(where: {
                $0.subviews.contains(where: { $0 === popularEventsLabel })
            }) {
                popularHeaderTopConstraint = popularHeader.topAnchor.constraint(
                    equalTo: noRecommendedView.bottomAnchor,
                    constant: 24
                )
            }
        }
        
        popularHeaderTopConstraint.isActive = true
    }
    
    private func loadImage(from url: URL) {
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let data = data, let image = UIImage(data: data) else { return }
            
            DispatchQueue.main.async {
                self?.profileImageView.image = image
                
                if let location = self?.userLocation {
                    self?.updateMapWithUserLocation(location)
                }
            }
        }.resume()
    }
    
    func recommendedEventsLoaded(_ events: [EventModel]) {
        recommendedTableView.isHidden = false
        noRecommendedView.isHidden = true
        recommendedLoadingIndicator.isHidden = true
        
        let tableViewHeight = CGFloat(events.count * 96)
        recommendedTableViewHeightConstraint.constant = tableViewHeight
        recommendedSectionHeight = tableViewHeight
        
        updateRecommendedSectionConstraints(hasRecommendations: true)
        
        recommendedTableView.reloadData()
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    func noRecommendedEventsFound() {
        recommendedTableView.isHidden = true
        noRecommendedView.isHidden = false
        recommendedLoadingIndicator.isHidden = true
        
        recommendedTableViewHeightConstraint.constant = 0
        recommendedSectionHeight = 180
        
        updateRecommendedSectionConstraints(hasRecommendations: false)
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    func recommendationsLoadingStarted() {
        recommendedLoadingIndicator.startAnimating()
        recommendedLoadingIndicator.isHidden = false
        recommendedTableView.isHidden = true
        noRecommendedView.isHidden = true
        
        recommendedTableViewHeightConstraint.constant = 0
        recommendedSectionHeight = 0
    }

    func recommendationsLoadingFinished() {
        recommendedLoadingIndicator.stopAnimating()
        recommendedLoadingIndicator.isHidden = true
    }
}

extension HomeViewController {
    private func showError(_ error: ServiceHomeError) {
        let alert = UIAlertController(
            title: NSLocalizedString("error_title", comment: ""),
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        
        if case .networkError = error {
            alert.addAction(UIAlertAction(title: NSLocalizedString("try_again", comment: ""), style: .default) { [weak self] _ in
                self?.viewModel.refreshEvents()
            })
        }
        
        present(alert, animated: true)
    }
    
    private func setupKeyboardDismissalRecognizers() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
        
        let swipeGesture = UISwipeGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        swipeGesture.direction = .down
        view.addGestureRecognizer(swipeGesture)
    }
}

extension HomeViewController {
    private func showSearchMode() {
        isSearchMode = true
        
        eventsMapLabel.isHidden = true
        mapContainerView.isHidden = true
        categoriesLabel.isHidden = true
        categoriesCollectionView.isHidden = true
        eventsTableView.isHidden = true
        noEventsView.isHidden = true
        eventsLoadingIndicator.isHidden = true
        recommendedTableView.isHidden = true
        noRecommendedView.isHidden = true
        recommendedLoadingIndicator.isHidden = true
        
        if let popularEventsHeaderView = contentView.subviews.first(where: {
            $0.subviews.contains(where: { $0 === popularEventsLabel })
        }) {
            popularEventsHeaderView.isHidden = true
        }
        
        if let recommendedHeaderView = contentView.subviews.first(where: {
            $0.subviews.contains(where: { $0 === recommendedLabel })
        }) {
            recommendedHeaderView.isHidden = true
        }
        
        searchTableView.isHidden = false
        searchLoadingIndicator.isHidden = true
        noSearchResultsView.isHidden = true
        
        view.layoutIfNeeded()
    }
    
    private func hideSearchMode() {
        isSearchMode = false
        
        searchTableView.isHidden = true
        searchLoadingIndicator.isHidden = true
        noSearchResultsView.isHidden = true
        
        eventsMapLabel.isHidden = false
        mapContainerView.isHidden = false
        categoriesLabel.isHidden = false
        categoriesCollectionView.isHidden = false
        eventsTableView.isHidden = viewModel.popularEvents.isEmpty
        
        if let popularEventsHeaderView = contentView.subviews.first(where: {
            $0.subviews.contains(where: { $0 === popularEventsLabel })
        }) {
            popularEventsHeaderView.isHidden = false
        }
        
        if let recommendedHeaderView = contentView.subviews.first(where: {
            $0.subviews.contains(where: { $0 === recommendedLabel })
        }) {
            recommendedHeaderView.isHidden = false
        }
        
        if viewModel.recommendedEvents.isEmpty {
            noRecommendedView.isHidden = false
            recommendedTableView.isHidden = true
        } else {
            noRecommendedView.isHidden = true
            recommendedTableView.isHidden = false
        }
        
        if viewModel.nearbyPopularEvents.isEmpty {
            noEventsView.isHidden = false
            eventsTableView.isHidden = true
        } else {
            noEventsView.isHidden = true
        }
        
        view.layoutIfNeeded()
    }
    
    private func showSearchLoading() {
        searchTableView.isHidden = true
        noSearchResultsView.isHidden = true
        searchLoadingIndicator.isHidden = false
        searchLoadingIndicator.startAnimating()
    }
}

extension HomeViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        guard let userAnnotation = annotation as? UserAnnotation else {
            return nil
        }
        
        let identifier = "UserLocation"
        var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
        
        if annotationView == nil {
            annotationView = MKAnnotationView(annotation: annotation, reuseIdentifier: identifier)
            annotationView?.canShowCallout = false
        } else {
            annotationView?.annotation = annotation
        }
        
        if let profileImage = userAnnotation.profileImage {
            let size = CGSize(width: 40, height: 40)
            UIGraphicsBeginImageContextWithOptions(size, false, 0.0)
            
            let rect = CGRect(origin: .zero, size: size)
            UIBezierPath(roundedRect: rect, cornerRadius: size.width / 2).addClip()
            
            let imageSize = profileImage.size
            let widthRatio = size.width / imageSize.width
            let heightRatio = size.height / imageSize.height
            let scale = max(widthRatio, heightRatio)
            
            let scaledWidth = imageSize.width * scale
            let scaledHeight = imageSize.height * scale
            let offsetX = (size.width - scaledWidth) / 2
            let offsetY = (size.height - scaledHeight) / 2
            
            let drawRect = CGRect(x: offsetX, y: offsetY, width: scaledWidth, height: scaledHeight)
            profileImage.draw(in: drawRect)
            
            let borderPath = UIBezierPath(roundedRect: rect, cornerRadius: size.width / 2)
            UIColor.white.setStroke()
            borderPath.lineWidth = 3
            borderPath.stroke()
            
            let circularImage = UIGraphicsGetImageFromCurrentImageContext()
            UIGraphicsEndImageContext()
            
            annotationView?.image = circularImage
        } else {
            let defaultIcon = UIImage(systemName: "person.circle.fill")
            annotationView?.image = defaultIcon
            annotationView?.tintColor = Colors.primary
        }
        
        annotationView?.layer.shadowColor = UIColor.black.cgColor
        annotationView?.layer.shadowOffset = CGSize(width: 0, height: 2)
        annotationView?.layer.shadowRadius = 4
        annotationView?.layer.shadowOpacity = 0.3
        
        return annotationView
    }
}

class UserAnnotation: NSObject, MKAnnotation {
    var coordinate: CLLocationCoordinate2D
    var profileImage: UIImage?
    
    init(coordinate: CLLocationCoordinate2D, profileImage: UIImage?) {
        self.coordinate = coordinate
        self.profileImage = profileImage
        super.init()
    }
}
