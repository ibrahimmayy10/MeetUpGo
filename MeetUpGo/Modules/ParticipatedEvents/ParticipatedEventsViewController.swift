//
//  CreatedEventsViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 20.09.2025.
//

import UIKit

protocol ParticipatedEventsViewControllerProtocol: AnyObject {
    func eventsDidLoad(_ events: [EventModel])
    func eventsLoadDidFail(with error: ServiceCreatedEventsError)
    func eventsDidFilter(_ events: [EventModel])
    func searchResultsDidUpdate(_ events: [EventModel])
    func searchDidClear()
    func searchDidFail(with error: ServiceCreatedEventsError)
    func segmentDidChange(_ segment: EventTimeSegment)
}

class ParticipatedEventsViewController: UIViewController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
        static let success = UIColor.systemGreen
        static let warning = UIColor.systemOrange
        static let danger = UIColor.systemRed
    }
    
    private var viewModel: ParticipatedEventsViewModelProtocol!
    private var refreshTimer: Timer?
    private var eventsTableViewHeightConstraint: NSLayoutConstraint!
    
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
        label.text = NSLocalizedString("participated_events_header", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .bold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var searchBar: UISearchBar = {
        let searchBar = UISearchBar()
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.placeholder = NSLocalizedString("search_participated_events_placeholder", comment: "")
        searchBar.searchBarStyle = .minimal
        searchBar.backgroundColor = .clear
        searchBar.delegate = self
        return searchBar
    }()
    
    private lazy var segmentedControl: UISegmentedControl = {
        let segments = EventTimeSegment.allCases.map { $0.title }
        let control = UISegmentedControl(items: segments)
        control.translatesAutoresizingMaskIntoConstraints = false
        control.selectedSegmentIndex = 0
        control.backgroundColor = Colors.lightGray
        control.selectedSegmentTintColor = Colors.primary
        control.setTitleTextAttributes([.foregroundColor: Colors.white], for: .selected)
        control.setTitleTextAttributes([.foregroundColor: Colors.textSecondary], for: .normal)
        control.addTarget(self, action: #selector(segmentChanged(_:)), for: .valueChanged)
        return control
    }()
    
    private lazy var tableView: UITableView = {
        let tableView = UITableView()
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 20, right: 0)
        tableView.keyboardDismissMode = .onDrag
        tableView.register(EventsTableViewCell.self, forCellReuseIdentifier: "CreatedEventCell")
        return tableView
    }()
    
    private lazy var refreshControl: UIRefreshControl = {
        let control = UIRefreshControl()
        control.tintColor = Colors.primary
        control.addTarget(self, action: #selector(refreshData), for: .valueChanged)
        return control
    }()
    
    private lazy var emptyStateView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.isHidden = true
        return view
    }()
    
    private lazy var emptyStateImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = Colors.textSecondary.withAlphaComponent(0.6)
        imageView.image = UIImage(systemName: "calendar.badge.plus")
        return imageView
    }()
    
    private lazy var emptyStateTitleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 20, weight: .semibold)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.text = NSLocalizedString("no_participated_events_label", comment: "")
        return label
    }()
    
    private lazy var emptyStateMessageLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .regular)
        label.textColor = Colors.textSecondary.withAlphaComponent(0.8)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.text = NSLocalizedString("no_participated_events_sublabel", comment: "")
        return label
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
        
    override func viewDidLoad() {
        super.viewDidLoad()
        setupViewModel()
        setupUI()
        setupTableView()
        setupKeyboardHandling()
        loadData()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        setupNavigation()
        viewModel.refreshEvents()
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        refreshTimer?.invalidate()
    }
    
    deinit {
        refreshTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }
    
    private func setupTableView() {
        tableView.estimatedRowHeight = 120
        tableView.rowHeight = UITableView.automaticDimension
    }
        
}

extension ParticipatedEventsViewController {
    private func setupViewModel() {
        viewModel = ParticipatedEventsViewModel()
        viewModel.delegate = self
    }
    
    private func setupNavigation() {
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.tintColor = Colors.primary
        navigationItem.title = NSLocalizedString("participated_events_title", comment: "")
    }
    
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        
        view.addViews(
            loadingView,
            scrollView
        )
        
        loadingView.addSubview(activityIndicator)
        scrollView.addSubview(contentView)
        
        contentView.addViews(
            headerView,
            tableView,
            emptyStateView
        )
        
        headerView.addViews(
            titleLabel,
            searchBar,
            segmentedControl
        )
        
        emptyStateView.addViews(
            emptyStateImageView,
            emptyStateTitleLabel,
            emptyStateMessageLabel,
        )
        
        setupConstraints()
    }
    
    private func setupConstraints() {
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
            height: 160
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
        
        segmentedControl.anchor(
            top: searchBar.bottomAnchor,
            left: headerView.leftAnchor,
            right: headerView.rightAnchor,
            bottom: headerView.bottomAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            paddingRight: 16,
            paddingBottom: 20,
            height: 32
        )
        
        eventsTableViewHeightConstraint = tableView.heightAnchor.constraint(equalToConstant: 0)
        tableView.anchor(
            top: headerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 20
        )
        eventsTableViewHeightConstraint.isActive = true
        
        emptyStateView.anchor(
            top: headerView.bottomAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.bottomAnchor
        )
        
        emptyStateImageView.anchor(
            centerX: emptyStateView.centerXAnchor,
            centerY: emptyStateView.centerYAnchor,
            width: 80,
            height: 80
        )
        emptyStateImageView.transform = CGAffineTransform(translationX: 0, y: -60)
        
        emptyStateTitleLabel.anchor(
            top: emptyStateImageView.bottomAnchor,
            left: emptyStateView.leftAnchor,
            right: emptyStateView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 40,
            paddingRight: 40
        )
        
        emptyStateMessageLabel.anchor(
            top: emptyStateTitleLabel.bottomAnchor,
            left: emptyStateView.leftAnchor,
            right: emptyStateView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 40,
            paddingRight: 40
        )
    }
    
    private func updateEventsTableViewHeight() {
        let eventCount = viewModel.filteredEvents.count
        let cellHeight: CGFloat = 150
        let newHeight = CGFloat(eventCount) * cellHeight
        eventsTableViewHeightConstraint.constant = newHeight
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
}

extension ParticipatedEventsViewController: ParticipatedEventsViewControllerProtocol {
    func eventsDidLoad(_ events: [EventModel]) {
        showLoading(false)
        updateUI()
    }
    
    func eventsLoadDidFail(with error: ServiceCreatedEventsError) {
        showLoading(false)
        updateUI()
        
        if case .noEventsFound = error {
            return
        }
        
        showError(error)
    }
    
    func eventsDidFilter(_ events: [EventModel]) {
        updateUI()
    }
    
    func searchResultsDidUpdate(_ events: [EventModel]) {
        updateUI()
    }
    
    func searchDidClear() {
        updateUI()
    }
    
    func searchDidFail(with error: ServiceCreatedEventsError) {
        showError(error)
    }
    
    func segmentDidChange(_ segment: EventTimeSegment) {
        updateUI()
    }
}

extension ParticipatedEventsViewController: UISearchBarDelegate {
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
        viewModel.clearSearch()
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}

extension ParticipatedEventsViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.filteredEvents.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "CreatedEventCell", for: indexPath) as! EventsTableViewCell
        let event = viewModel.filteredEvents[indexPath.row]
        
        cell.configure(with: event)
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let event = viewModel.filteredEvents[indexPath.row]
        showEventDetails(event)
    }
    
}

extension ParticipatedEventsViewController {
    private func setupKeyboardHandling() {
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
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }
        
    @objc private func segmentChanged(_ sender: UISegmentedControl) {
        dismissKeyboard()
        let segment = EventTimeSegment(rawValue: sender.selectedSegmentIndex) ?? .all
        viewModel.selectSegment(segment)
    }
    
    @objc private func refreshData() {
        viewModel.refreshEvents()
    }
    
    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardSize = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
        
        let contentInsets = UIEdgeInsets(top: 0, left: 0, bottom: keyboardSize.height, right: 0)
        tableView.contentInset = contentInsets
        tableView.scrollIndicatorInsets = contentInsets
    }
    
    @objc private func keyboardWillHide(notification: NSNotification) {
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 20, right: 0)
        tableView.scrollIndicatorInsets = .zero
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

}

extension ParticipatedEventsViewController {
    private func loadData() {
        showLoading(true)
        viewModel.loadEvents()
        startRefreshTimer()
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
    
    private func updateUI() {
        let hasEvents = !viewModel.filteredEvents.isEmpty
        
        tableView.isHidden = !hasEvents
        emptyStateView.isHidden = hasEvents
                
        if !hasEvents {
            let emptyState = viewModel.getEmptyStateMessage()
            emptyStateTitleLabel.text = emptyState.title
            emptyStateMessageLabel.text = emptyState.message
                        
            if viewModel.isSearching {
                emptyStateImageView.image = UIImage(systemName: "magnifyingglass")
            } else {
                switch viewModel.selectedSegment {
                case .all:
                    emptyStateImageView.image = UIImage(systemName: "calendar.badge.plus")
                case .upcoming:
                    emptyStateImageView.image = UIImage(systemName: "clock.badge.checkmark")
                case .past:
                    emptyStateImageView.image = UIImage(systemName: "clock.badge.xmark")
                }
            }
        }
        
        updateEventsTableViewHeight()
        tableView.reloadData()
    }
    
    private func startRefreshTimer() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.tableView.reloadData()
            }
        }
    }
    
    private func showEventDetails(_ event: EventModel) {
        let detailVC = EventDetailsViewController()
        detailVC.event = event
        detailVC.modalPresentationStyle = .fullScreen
        present(detailVC, animated: true)
    }
    
    private func showError(_ error: ServiceCreatedEventsError) {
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
    
    private func showSuccessMessage(_ message: String) {
        let alert = UIAlertController(title: NSLocalizedString("success_title", comment: ""), message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        present(alert, animated: true)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            alert.dismiss(animated: true)
        }
    }
}
