import UIKit

protocol NotificationsViewControllerProtocol: AnyObject {
    func notificationsDidLoad()
    func notificationsLoadDidFail(with error: ServiceNotificationsError)
    func loadingStateDidChange(isLoading: Bool)
    func senderInfoDidUpdate(at index: Int)
    func notificationDidMarkAsRead(at index: Int)
    func badgesNeedUpdate()
}

class NotificationsViewController: UIViewController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
    }
    
    private var segmentBadgeLabels: [UILabel] = []
    
    private lazy var segmentedControl: UISegmentedControl = {
        let items = [
            NSLocalizedString("notifications_requests_segment", comment: ""),
            NSLocalizedString("notifications_approvals_segment", comment: ""),
            NSLocalizedString("notifications_other_segment", comment: "")
        ]
        let segmentedControl = UISegmentedControl(items: items)
        segmentedControl.translatesAutoresizingMaskIntoConstraints = false
        segmentedControl.selectedSegmentIndex = 0
        segmentedControl.backgroundColor = Colors.lightGray
        segmentedControl.selectedSegmentTintColor = Colors.primary
        segmentedControl.setTitleTextAttributes([.foregroundColor: Colors.white], for: .selected)
        segmentedControl.setTitleTextAttributes([.foregroundColor: Colors.primary], for: .normal)
        segmentedControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        return segmentedControl
    }()
    
    private lazy var tableView: UITableView = {
        let tableView = UITableView()
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.register(NotificationsTableViewCell.self, forCellReuseIdentifier: "NotificationsCell")
        tableView.delegate = self
        tableView.dataSource = self
        tableView.keyboardDismissMode = .onDrag
        return tableView
    }()
    
    private lazy var refreshControl: UIRefreshControl = {
        let control = UIRefreshControl()
        control.tintColor = Colors.primary
        control.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        return control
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
    
    private lazy var emptyStateView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.isHidden = true
        return view
    }()
    
    private lazy var emptyStateImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "bell.slash.fill")
        imageView.tintColor = Colors.textSecondary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_notifications_label", comment: "")
        label.font = .systemFont(ofSize: 18, weight: .semibold)
        label.textColor = Colors.primary
        label.textAlignment = .center
        return label
    }()
    
    private lazy var emptyStateSubLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_notifications_sublabel", comment: "")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var headerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOpacity = 0.1
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowRadius = 8
        return view
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("notifications_header_title", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .bold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var searchBar: UISearchBar = {
        let searchBar = UISearchBar()
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.placeholder = NSLocalizedString("search_notifications_placeholder", comment: "")
        searchBar.searchBarStyle = .minimal
        searchBar.backgroundColor = .clear
        searchBar.delegate = self
        return searchBar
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
    
    private var viewModel: NotificationsViewModel!
    private var refreshTimer: Timer?
    private var notificationsTableViewHeightConstraint: NSLayoutConstraint!
    private var selectedIndex = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupViewModel()
        setupUI()
        setupKeyboardDismissalRecognizers()
        loadData()
        readTheRequestsNotifications(index: 0)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        setupNavigation()
        viewModel.refreshNotifications()
        readTheRequestsNotifications(index: selectedIndex)
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        refreshTimer?.invalidate()
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc private func segmentChanged(_ sender: UISegmentedControl) {
        selectedIndex = sender.selectedSegmentIndex
        searchBar.text = ""
        viewModel.searchNotifications(with: "")
        viewModel.filterNotifications(by: sender.selectedSegmentIndex)
        updateSegmentBadges()
        
        if let filter = NotificationFilter(rawValue: sender.selectedSegmentIndex) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.viewModel.markUnreadNotificationsAsRead(for: filter)
                self?.updateTabBarBadge()
            }
        }
    }
    
    func readTheRequestsNotifications(index: Int) {
        if let filter = NotificationFilter(rawValue: index) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.viewModel.markUnreadNotificationsAsRead(for: filter)
                self?.updateTabBarBadge()
            }
        }
    }
    
    @objc private func handleRefresh() {
        searchBar.text = ""
        viewModel.searchNotifications(with: "")
        viewModel.refreshNotifications()
    }
    
    private func loadData() {
        showLoading(true)
        viewModel.loadNotifications()
        startRefreshTimer()
    }
    
    private func startRefreshTimer() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.tableView.reloadData()
            }
        }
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
    
    deinit {
        refreshTimer?.invalidate()
    }
}

extension NotificationsViewController {
    private func setupViewModel() {
        viewModel = NotificationsViewModel()
        viewModel.delegate = self
    }
    
    private func setupKeyboardDismissalRecognizers() {
        let swipeGesture = UISwipeGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        swipeGesture.direction = .down
        view.addGestureRecognizer(swipeGesture)
    }
    
    private func setupNavigation() {
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.tintColor = Colors.primary
        navigationItem.title = NSLocalizedString("notifications_title", comment: "")
    }
    
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        
        view.addViews(scrollView, loadingView)
        scrollView.addSubview(contentView)
        contentView.addViews(
            headerView,
            tableView,
            emptyStateView
        )
        
        headerView.addViews(
            segmentedControl,
            titleLabel,
            searchBar
        )
        
        loadingView.addSubview(activityIndicator)
        
        emptyStateView.addViews(
            emptyStateLabel,
            emptyStateSubLabel,
            emptyStateImageView
        )
        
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
        
        setupSegmentBadges()
        
        notificationsTableViewHeightConstraint = tableView.heightAnchor.constraint(equalToConstant: 0)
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
        notificationsTableViewHeightConstraint.isActive = true
        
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
        
        emptyStateLabel.anchor(
            top: emptyStateImageView.bottomAnchor,
            left: emptyStateView.leftAnchor,
            right: emptyStateView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 40,
            paddingRight: 40
        )
        
        emptyStateSubLabel.anchor(
            top: emptyStateLabel.bottomAnchor,
            left: emptyStateView.leftAnchor,
            right: emptyStateView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 40,
            paddingRight: 40
        )
    }
    
    private func setupSegmentBadges() {
        for index in 0..<3 {
            let badge = UILabel()
            badge.translatesAutoresizingMaskIntoConstraints = false
            badge.backgroundColor = .systemRed
            badge.textColor = .white
            badge.font = .systemFont(ofSize: 10, weight: .bold)
            badge.textAlignment = .center
            badge.layer.cornerRadius = 8
            badge.clipsToBounds = true
            badge.isHidden = true
            
            headerView.addSubview(badge)
            segmentBadgeLabels.append(badge)
            
            let segmentWidth = (UIScreen.main.bounds.width - 64) / 3
            let xOffset = 16 + (segmentWidth * CGFloat(index)) + (segmentWidth * 0.75)
            
            badge.anchor(
                top: segmentedControl.topAnchor,
                paddingTop: -6,
                width: 16,
                height: 16
            )
            badge.leftAnchor.constraint(equalTo: headerView.leftAnchor, constant: xOffset).isActive = true
        }
    }

    private func updateSegmentBadges() {
        let unreadCounts = getUnreadCountsByFilter()
        
        for (index, count) in unreadCounts.enumerated() {
            if count > 0 {
                segmentBadgeLabels[index].text = count > 9 ? "9+" : "\(count)"
                segmentBadgeLabels[index].isHidden = false
            } else {
                segmentBadgeLabels[index].isHidden = true
            }
        }
    }
    
    private func getUnreadCountsByFilter() -> [Int] {
        var counts = [0, 0, 0]
        
        counts[0] = viewModel.getUnreadCount(for: .requests)
        counts[1] = viewModel.getUnreadCount(for: .approved)
        counts[2] = viewModel.getUnreadCount(for: .other)
        
        return counts
    }
    
    private func updateNotificationsTableViewHeight() {
        let eventCount = viewModel.displayNotifications.count
        let cellHeight: CGFloat = 90
        let newHeight = CGFloat(eventCount) * cellHeight
        notificationsTableViewHeightConstraint.constant = newHeight
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    private func updateEmptyState() {
        let hasNotifications = !viewModel.displayNotifications.isEmpty
        
        tableView.isHidden = !hasNotifications
        emptyStateView.isHidden = hasNotifications
        
        if !hasNotifications {
            if let searchText = searchBar.text, !searchText.isEmpty {
                emptyStateImageView.image = UIImage(systemName: "magnifyingglass")
                emptyStateLabel.text = NSLocalizedString("no_search_results_label", comment: "")
                emptyStateSubLabel.text = NSLocalizedString("no_search_results_sublabel", comment: "")
            } else {
                emptyStateImageView.image = UIImage(systemName: "bell.slash.fill")
                emptyStateLabel.text = NSLocalizedString("no_notifications_label", comment: "")
                emptyStateSubLabel.text = NSLocalizedString("no_notifications_sublabel", comment: "")
            }
            
            UIView.animate(withDuration: 0.3) {
                self.emptyStateView.alpha = 1
            }
        }
        
        updateNotificationsTableViewHeight()
        tableView.reloadData()
    }
}

extension NotificationsViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        viewModel.searchNotifications(with: searchText)
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        viewModel.searchNotifications(with: "")
    }
    
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(true, animated: true)
    }
    
    func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(false, animated: true)
    }
}

extension NotificationsViewController: NotificationsViewControllerProtocol {
    func notificationsDidLoad() {
        showLoading(false)
        tableView.reloadData()
        updateEmptyState()
        updateSegmentBadges()
        updateTabBarBadge()
    }
    
    func notificationsLoadDidFail(with error: ServiceNotificationsError) {
        showLoading(false)
        updateEmptyState()
        showAlert(title: NSLocalizedString("error_title", comment: ""), message: error.localizedDescription)
    }
    
    func loadingStateDidChange(isLoading: Bool) {
        if isLoading {
            activityIndicator.startAnimating()
        } else {
            activityIndicator.stopAnimating()
        }
    }
    
    func senderInfoDidUpdate(at index: Int) {
        let indexPath = IndexPath(row: index, section: 0)
        tableView.reloadRows(at: [indexPath], with: .none)
    }
    
    func badgesNeedUpdate() {
        updateSegmentBadges()
        updateTabBarBadge()
    }
    
    func notificationDidMarkAsRead(at index: Int) {
        let indexPath = IndexPath(row: index, section: 0)
        
        UIView.animate(withDuration: 0.3) {
            self.tableView.reloadRows(at: [indexPath], with: .fade)
        }
        
        badgesNeedUpdate()
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        present(alert, animated: true)
    }
}

extension NotificationsViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.displayNotifications.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "NotificationsCell", for: indexPath) as? NotificationsTableViewCell,
              let displayModel = viewModel.getDisplayModel(at: indexPath.row) else {
            return UITableViewCell()
        }
        
        cell.configure(with: displayModel)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let displayModel = viewModel.getDisplayModel(at: indexPath.row) else { return }
        
        searchBar.resignFirstResponder()
        
        switch displayModel.notification.type {
        case "approved":
            self.navigateToEventDetails(eventID: displayModel.notification.eventID)
        case "requests":
            self.navigateToEventManagement(eventID: displayModel.notification.eventID)
        case "other":
            if displayModel.notification.message.contains("notification_left_event") {
                self.navigateToEventManagement(eventID: displayModel.notification.eventID)
            } else if displayModel.notification.message.contains("notification_request_rejected") {
                self.navigateToEventDetails(eventID: displayModel.notification.eventID)
            }
        default: break
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 90
    }
}

extension NotificationsViewController {
    private func getTotalUnreadCount() -> Int {
        let requestsCount = viewModel.getUnreadCount(for: .requests)
        let approvedCount = viewModel.getUnreadCount(for: .approved)
        let otherCount = viewModel.getUnreadCount(for: .other)
        
        return requestsCount + approvedCount + otherCount
    }
    
    private func updateTabBarBadge() {
        let unreadCount = getTotalUnreadCount()
        
        NotificationBadgeManager.shared.updateBadge(count: unreadCount)
        
        NotificationBadgeManager.shared.fetchUnreadCount { count in
            DispatchQueue.main.async {
                NotificationBadgeManager.shared.updateBadge(count: count)
            }
        }
    }
}

extension NotificationsViewController {
    private func navigateToEventManagement(eventID: String) {
        showLoading(true)
        
        viewModel.fetchEvents(eventID: eventID) { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.showLoading(false)
                
                switch result {
                case .success(let event):
                    let eventManagementVC = EventManagementViewController()
                    eventManagementVC.hidesBottomBarWhenPushed = true
                    eventManagementVC.event = event
                    self.navigationController?.pushViewController(eventManagementVC, animated: true)
                case .failure(let error):
                    self.showAlert(title: NSLocalizedString("notification_error_title", comment: ""), message: String(format: NSLocalizedString("event_load_failed_message", comment: ""), error.localizedDescription))
                }
            }
        }
    }
    
    private func navigateToEventDetails(eventID: String) {
        showLoading(true)
        
        viewModel.fetchEvents(eventID: eventID) { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.showLoading(false)
                
                switch result {
                case .success(let event):
                    let eventDetailsVC = EventDetailsViewController()
                    eventDetailsVC.event = event
                    eventDetailsVC.modalPresentationStyle = .fullScreen
                    self.present(eventDetailsVC, animated: true)
                case .failure(let error):
                    self.showAlert(title: NSLocalizedString("notification_error_title", comment: ""), message: String(format: NSLocalizedString("event_load_failed_message", comment: ""), error.localizedDescription))
                }
            }
        }
    }
}
