//
//  AccountViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 22.09.2025.
//

import UIKit

protocol AccountViewControllerProtocol: AnyObject {
    func setUserInfo(_ user: UserModel)
    func userLoadDidFail(with error: ServiceAccountError)
    func eventsLoadDidFail(with error: ServiceAccountError)
    func dataLoadDidComplete()
    func eventsDidLoad()
    func eventsDidUpdate()
    func loadingStateDidChange(isLoading: Bool)
    func eventWillDelete(_ event: EventModel)
    func eventDidDelete(_ event: EventModel)
    func eventDeleteDidFail(with error: ServiceAccountError)
    func eventDidSelectForEdit(_ event: EventModel)
    func eventsDidFilter(_ events: [EventModel])
}

class AccountViewController: UIViewController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
        static let accent = UIColor.systemBlue
        static let danger = UIColor.systemRed
    }
    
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
        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        return refreshControl
    }()
        
    private lazy var profileHeaderView: UIView = {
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
    
    private lazy var profileImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.layer.cornerRadius = 30
        imageView.clipsToBounds = true
        imageView.backgroundColor = Colors.lightGray
        imageView.contentMode = .scaleAspectFill
        return imageView
    }()
    
    private lazy var nameLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .bold)
        label.textColor = Colors.primary
        label.textAlignment = .center
        return label
    }()
    
    private lazy var statsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.distribution = .fillEqually
        stackView.alignment = .center
        return stackView
    }()
    
    private lazy var totalEventsStatView = createStatView(
        title: NSLocalizedString("total_stats", value: "Toplam", comment: "Total stats"),
        value: "0"
    )
    
    private lazy var upcomingEventsStatView = createStatView(
        title: NSLocalizedString("upcoming_stats", value: "Yaklaşan", comment: "Upcoming stats"),
        value: "0"
    )

    private lazy var pastEventsStatView = createStatView(
        title: NSLocalizedString("past_stats", value: "Geçmiş", comment: "Past stats"),
        value: "0"
    )
        
    private lazy var eventsHeaderLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("my_events_title", value: "Etkinliklerim", comment: "My events title")
        label.font = .systemFont(ofSize: 20, weight: .semibold)
        label.textColor = Colors.primary
        return label
    }()

    private lazy var searchBar: UISearchBar = {
        let searchBar = UISearchBar()
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.placeholder = NSLocalizedString("search_in_events_placeholder", value: "Etkinliklerde ara...", comment: "Search in events placeholder")
        searchBar.searchBarStyle = .minimal
        searchBar.backgroundColor = .clear
        searchBar.delegate = self
        return searchBar
    }()
    
    private lazy var segmentedControl: UISegmentedControl = {
        let items = EventTimeSegment.allCases.map { $0.title }
        let control = UISegmentedControl(items: items)
        control.translatesAutoresizingMaskIntoConstraints = false
        control.selectedSegmentIndex = 0
        control.backgroundColor = Colors.lightGray
        control.selectedSegmentTintColor = Colors.primary
        control.setTitleTextAttributes([.foregroundColor: Colors.white], for: .selected)
        control.setTitleTextAttributes([.foregroundColor: Colors.primary], for: .normal)
        control.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        return control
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
        tableView.register(EventsTableViewCell.self, forCellReuseIdentifier: "AccountEventCell")
        tableView.keyboardDismissMode = .onDrag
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
        label.text = NSLocalizedString("no_events_yet_label", value: "Henüz etkinlik yok", comment: "No events yet label")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        return label
    }()

    private lazy var noEventsSubLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("create_first_event_label", value: "İlk etkinliğinizi oluşturmaya başlayın.", comment: "Create first event label")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        return label
    }()

    private lazy var createEventButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("create_event_button", value: "Etkinlik Oluştur", comment: "Create event button"), for: .normal)
        button.setImage(UIImage(systemName: "plus.circle.fill"), for: .normal)
        button.backgroundColor = Colors.primary
        button.setTitleColor(.white, for: .normal)
        button.tintColor = .white
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.layer.cornerRadius = 25
        button.imageEdgeInsets = UIEdgeInsets(top: 0, left: -8, bottom: 0, right: 0)
        button.addTarget(self, action: #selector(createEventTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var editProfileButton: UIButton = {
        let button = createActionButton(
            title: NSLocalizedString("edit_profile_button", value: "Profili Düzenle", comment: "Edit profile button"),
            icon: "person.circle",
            backgroundColor: Colors.primary,
            titleColor: .white
        )
        button.addTarget(self, action: #selector(editProfileTapped), for: .touchUpInside)
        return button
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
        
    private var viewModel: AccountViewModelProtocol!
    private var user: UserModel!
    private var eventsTableViewHeightConstraint: NSLayoutConstraint!
        
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupViewModel()
        setupUI()
        setupKeyboardDismissalRecognizers()
        loadData()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        viewModel.refreshEvents()
    }
        
}

extension AccountViewController {
    @objc private func handleRefresh() {
        viewModel.refreshEvents()
    }
    
    @objc private func segmentChanged() {
        let segment = EventTimeSegment.allCases[segmentedControl.selectedSegmentIndex]
        viewModel.selectSegment(segment)
    }
    
    @objc private func editProfileTapped() {
        let vc = EditProfileViewController()
        vc.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(vc, animated: true)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: view)
        let searchBarFrame = searchBar.convert(searchBar.bounds, to: view)
        
        if !searchBarFrame.contains(location) {
            searchBar.resignFirstResponder()
        }
    }
    
    @objc private func createEventTapped() {
        let createEventVC = CreateEventViewController()
        createEventVC.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(createEventVC, animated: true)
    }

}

extension AccountViewController {
    private func setupViewModel() {
        viewModel = AccountViewModel()
        viewModel.delegate = self
    }
    
    private func setupNavigation() {
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.tintColor = Colors.primary
        navigationItem.title = NSLocalizedString("my_account_title", value: "Hesabım", comment: "My account title")
        
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "line.3.horizontal"),
            style: .plain,
            target: self,
            action: #selector(menuButtonTapped)
        )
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
            profileHeaderView,
            editProfileButton,
            eventsHeaderLabel,
            searchBar,
            segmentedControl,
            eventsTableView,
            noEventsView,
        )
        
        setupNavigation()
        setupProfileHeader()
        setupNoEventsView()
        setupConstraints()
    }
    
    private func setupProfileHeader() {
        profileHeaderView.addViews(
            profileImageView,
            nameLabel,
            statsStackView
        )
        
        statsStackView.addArrangedSubview(totalEventsStatView)
        statsStackView.addArrangedSubview(upcomingEventsStatView)
        statsStackView.addArrangedSubview(pastEventsStatView)
    }
    
    private func setupNoEventsView() {
        noEventsView.addViews(
            noEventsImageView,
            noEventsLabel,
            noEventsSubLabel,
            createEventButton
        )
    }
    
    private func setupKeyboardDismissalRecognizers() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
        
        let swipeGesture = UISwipeGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        swipeGesture.direction = .down
        view.addGestureRecognizer(swipeGesture)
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
        
        profileHeaderView.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 10,
            paddingLeft: 16,
            paddingRight: 16,
            height: 130
        )
        
        profileImageView.anchor(
            top: profileHeaderView.topAnchor,
            left: profileHeaderView.leftAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            width: 60,
            height: 60
        )
        
        nameLabel.anchor(
            top: profileImageView.bottomAnchor,
            left: profileHeaderView.leftAnchor,
            paddingTop: 12,
            paddingLeft: 20,
        )
        
        statsStackView.anchor(
            left: profileImageView.rightAnchor,
            right: profileHeaderView.rightAnchor,
            centerY: profileImageView.centerYAnchor,
            paddingLeft: 16,
            paddingRight: 16,
        )
        
        editProfileButton.anchor(
            top: profileHeaderView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            paddingRight: 16,
            height: 44
        )
        
        eventsHeaderLabel.anchor(
            top: editProfileButton.bottomAnchor,
            left: contentView.leftAnchor,
            paddingTop: 24,
            paddingLeft: 20
        )
        
        searchBar.anchor(
            top: eventsHeaderLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20,
            height: 44
        )
        
        segmentedControl.anchor(
            top: searchBar.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20,
            height: 32
        )
        
        eventsTableViewHeightConstraint = eventsTableView.heightAnchor.constraint(equalToConstant: 0)
        eventsTableView.anchor(
            top: segmentedControl.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 20
        )
        eventsTableViewHeightConstraint.isActive = true
        
        noEventsView.anchor(
            top: segmentedControl.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 202
        )
        
        noEventsImageView.anchor(
            top: noEventsView.topAnchor,
            centerX: noEventsView.centerXAnchor,
            paddingTop: 16,
            width: 40,
            height: 40
        )
        
        noEventsLabel.anchor(
            top: noEventsImageView.bottomAnchor,
            left: noEventsView.leftAnchor,
            right: noEventsView.rightAnchor,
            paddingTop: 8,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        noEventsSubLabel.anchor(
            top: noEventsLabel.bottomAnchor,
            left: noEventsView.leftAnchor,
            right: noEventsView.rightAnchor,
            paddingTop: 4,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        createEventButton.anchor(
            top: noEventsSubLabel.bottomAnchor,
            left: noEventsView.leftAnchor,
            right: noEventsView.rightAnchor,
            paddingTop: 32,
            paddingLeft: 40,
            paddingRight: 40,
            height: 50
        )
    }
    
    private func loadData() {
        viewModel.loadUserData()
    }
}

extension AccountViewController {
    private func createStatView(title: String, value: String) -> UIView {
        let containerView = UIView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        
        let valueLabel = UILabel()
        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        valueLabel.text = value
        valueLabel.font = .systemFont(ofSize: 20, weight: .bold)
        valueLabel.textColor = Colors.primary
        valueLabel.textAlignment = .center
        
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 14, weight: .medium)
        titleLabel.textColor = Colors.textSecondary
        titleLabel.textAlignment = .center
        
        containerView.addViews(valueLabel, titleLabel)
        
        valueLabel.anchor(
            top: containerView.topAnchor,
            left: containerView.leftAnchor,
            right: containerView.rightAnchor
        )
        
        titleLabel.anchor(
            top: valueLabel.bottomAnchor,
            left: containerView.leftAnchor,
            right: containerView.rightAnchor,
            bottom: containerView.bottomAnchor,
            paddingTop: 4
        )
        
        if title == NSLocalizedString("total_stats", value: "Toplam", comment: "Total stats") {
            containerView.tag = 100
        } else if title == NSLocalizedString("upcoming_stats", value: "Yaklaşan", comment: "Upcoming stats") {
            containerView.tag = 101
        } else if title == NSLocalizedString("past_stats", value: "Geçmiş", comment: "Past stats") {
            containerView.tag = 102
        }
        
        return containerView
    }
    
    private func createActionButton(title: String, icon: String, backgroundColor: UIColor, titleColor: UIColor) -> UIButton {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(title, for: .normal)
        button.setImage(UIImage(systemName: icon), for: .normal)
        button.backgroundColor = backgroundColor
        button.setTitleColor(titleColor, for: .normal)
        button.tintColor = titleColor
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.layer.cornerRadius = 12
        button.imageEdgeInsets = UIEdgeInsets(top: 0, left: -8, bottom: 0, right: 0)
        return button
    }
    
    private func updateStatsViews() {
        if let totalStatView = view.viewWithTag(100),
           let valueLabel = totalStatView.subviews.first(where: { $0 is UILabel }) as? UILabel {
            valueLabel.text = "\(viewModel.allEvents.count)"
        }
        
        if let upcomingStatView = view.viewWithTag(101),
           let valueLabel = upcomingStatView.subviews.first(where: { $0 is UILabel }) as? UILabel {
            valueLabel.text = "\(viewModel.upcomingEvents.count)"
        }
        
        if let pastStatView = view.viewWithTag(102),
           let valueLabel = pastStatView.subviews.first(where: { $0 is UILabel }) as? UILabel {
            valueLabel.text = "\(viewModel.pastEvents.count)"
        }
    }
    
    private func updateEventsTableViewHeight() {
        let eventCount = viewModel.filteredEvents.count
        let cellHeight: CGFloat = 100
        let newHeight = CGFloat(eventCount) * cellHeight
        eventsTableViewHeightConstraint.constant = newHeight
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    private func updateEventsVisibility() {
        let hasEvents = !viewModel.filteredEvents.isEmpty
        eventsTableView.isHidden = !hasEvents
        noEventsView.isHidden = hasEvents
    }
    
    @objc private func menuButtonTapped() {
        let actionSheet = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        
        actionSheet.addAction(UIAlertAction(
            title: NSLocalizedString("edit_profile_button", value: "Profili Düzenle", comment: "Edit profile button"),
            style: .default,
            handler: { [weak self] _ in
                self?.editProfileTapped()
            }
        ))
        
        actionSheet.addAction(UIAlertAction(
            title: NSLocalizedString("sign_out_button", value: "Çıkış Yap", comment: "Sign out button"),
            style: .destructive,
            handler: { [weak self] _ in
                self?.handleLogout()
            }
        ))
        
        actionSheet.addAction(UIAlertAction(
            title: NSLocalizedString("cancel_button", value: "İptal", comment: "Cancel button"),
            style: .cancel
        ))
        
        present(actionSheet, animated: true)
    }
    
    private func handleLogout() {
        let alert = UIAlertController(
            title: NSLocalizedString("sign_out_button", value: "Çıkış Yap", comment: "Sign out button"),
            message: NSLocalizedString("sign_out_confirmation_message", value: "Hesabınızdan çıkmak istediğinizden emin misiniz?", comment: "Sign out confirmation message"),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("cancel_button", value: "İptal", comment: "Cancel button"),
            style: .cancel
        ))
        
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("sign_out_button", value: "Çıkış Yap", comment: "Sign out button"),
            style: .destructive
        ) { [weak self] _ in
            self?.performSignOut()
        })
        
        present(alert, animated: true)
    }
    
    private func performSignOut() {
        SceneDelegate.shared?.switchToLogin()
    }
    
    private func loadImage(from url: URL, into imageView: UIImageView) {
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let data = data, let image = UIImage(data: data) else { return }
            
            DispatchQueue.main.async {
                imageView.image = image
            }
        }.resume()
    }
    
    private func formatMemberSinceDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        formatter.locale = Locale(identifier: "tr_TR")
        return "Üye olma: \(formatter.string(from: date))"
    }
}

extension AccountViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        viewModel.searchEvents(with: searchText)
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        viewModel.clearSearch()
    }
    
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(true, animated: true)
    }
    
    func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(false, animated: true)
    }
}

extension AccountViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.filteredEvents.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "AccountEventCell", for: indexPath) as! EventsTableViewCell
        let event = viewModel.filteredEvents[indexPath.row]
        cell.configure(with: event)
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 100
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        view.endEditing(true)
        let event = viewModel.filteredEvents[indexPath.row]
        showEventDetails(event)
    }
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let event = viewModel.filteredEvents[indexPath.row]
        var actions: [UIContextualAction] = []
        
        if viewModel.isUpcomingEvent(event) {
            let deleteAction = UIContextualAction(
                style: .destructive,
                title: NSLocalizedString("delete_button", value: "Sil", comment: "Delete button")
            ) { [weak self] _, _, completion in
                self?.showDeleteConfirmation(for: event, at: indexPath)
                completion(true)
            }
            deleteAction.backgroundColor = Colors.danger
            deleteAction.image = UIImage(systemName: "trash")
            actions.append(deleteAction)
        }
        
        if viewModel.isUpcomingEvent(event) {
            let editAction = UIContextualAction(
                style: .normal,
                title: NSLocalizedString("view_participants_button", value: "Katılımcıları Gör", comment: "View participants button")
            ) { [weak self] _, _, completion in
                tableView.deselectRow(at: indexPath, animated: true)
                self?.view.endEditing(true)
                let event = self?.viewModel.filteredEvents[indexPath.row]
                self?.showEventDetails(event!)
                completion(true)
            }
            editAction.backgroundColor = Colors.primary
            editAction.image = UIImage(systemName: "person.3.fill")
            actions.append(editAction)
        }
        
        return UISwipeActionsConfiguration(actions: actions)
    }
    
    func tableView(_ tableView: UITableView, contextMenuConfigurationForRowAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
        let event = viewModel.filteredEvents[indexPath.row]
        
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in
            var actions: [UIAction] = []
            
            let detailAction = UIAction(
                title: NSLocalizedString("view_details_button", value: "Detayları Gör", comment: "View details button"),
                image: UIImage(systemName: "info.circle")
            ) { [weak self] _ in
                self?.showEventDetails(event)
            }
            actions.append(detailAction)
            
            if self.viewModel.isUpcomingEvent(event) {
                let editAction = UIAction(
                    title: NSLocalizedString("view_participants_button", value: "Katılımcıları Gör", comment: "View participants button"),
                    image: UIImage(systemName: "pencil")
                ) { [weak self] _ in
                    tableView.deselectRow(at: indexPath, animated: true)
                    self?.view.endEditing(true)
                    let event = self?.viewModel.filteredEvents[indexPath.row]
                    self?.showEventDetails(event!)
                }
                actions.append(editAction)
                
                let deleteAction = UIAction(
                    title: NSLocalizedString("delete_button", value: "Sil", comment: "Delete button"),
                    image: UIImage(systemName: "trash"),
                    attributes: .destructive
                ) { [weak self] _ in
                    self?.viewModel.deleteEvent(event)
                }
                actions.append(deleteAction)
            }
            
            return UIMenu(title: event.eventName, children: actions)
        }
    }
}

extension AccountViewController: AccountViewControllerProtocol {
    func setUserInfo(_ user: UserModel) {
        self.user = user
        nameLabel.text = "\(user.name) \(user.surname)"
        
        if let url = URL(string: user.imageUrl) {
            loadImage(from: url, into: profileImageView)
        } else {
            profileImageView.image = UIImage(systemName: "person.circle.fill")
        }
    }
    
    func userLoadDidFail(with error: ServiceAccountError) {
        showAlert(
            title: NSLocalizedString("user_error_title", value: "Kullanıcı Hatası", comment: "User error title"),
            message: error.localizedDescription
        )
    }

    func eventsLoadDidFail(with error: ServiceAccountError) {
        showAlert(
            title: NSLocalizedString("event_error_title", value: "Etkinlik Hatası", comment: "Event error title"),
            message: error.localizedDescription
        )
    }
    
    func dataLoadDidComplete() {
        updateStatsViews()
        updateEventsTableViewHeight()
        updateEventsVisibility()
        eventsTableView.reloadData()
    }
    
    func eventsDidLoad() {
        updateStatsViews()
        updateEventsTableViewHeight()
        updateEventsVisibility()
        eventsTableView.reloadData()
    }
    
    func eventsDidUpdate() {
        updateEventsTableViewHeight()
        updateEventsVisibility()
        eventsTableView.reloadData()
    }
    
    func loadingStateDidChange(isLoading: Bool) {
        loadingView.isHidden = !isLoading
        view.bringSubviewToFront(loadingView)
        
        if isLoading {
            activityIndicator.startAnimating()
        } else {
            activityIndicator.stopAnimating()
            refreshControl.endRefreshing()
        }
    }
    
    func eventWillDelete(_ event: EventModel) {
        loadingStateDidChange(isLoading: true)
    }
    
    func eventDidDelete(_ event: EventModel) {
        loadingStateDidChange(isLoading: false)
        viewModel.refreshFilteredEvents()
        
        eventsTableView.performBatchUpdates({
            self.updateEventsTableViewHeight()
            self.eventsTableView.reloadData()
        }, completion: { _ in
            self.updateEventsVisibility()
            self.updateStatsViews()
        })
        
        showSuccessMessage(NSLocalizedString("event_deleted_success_message", value: "Etkinlik başarıyla silindi.", comment: "Event deleted success message"))
    }
    
    func eventDeleteDidFail(with error: ServiceAccountError) {
        loadingStateDidChange(isLoading: false)
        showError(error)
    }
    
    func eventDidSelectForEdit(_ event: EventModel) {
        let editVC = CreateEventViewController()
        editVC.event = event
        editVC.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(editVC, animated: true)
    }
    
    func eventsDidFilter(_ events: [EventModel]) {
        updateEventsTableViewHeight()
    }
    
}

extension AccountViewController {
    private func showDeleteConfirmation(for event: EventModel, at indexPath: IndexPath) {
        let alert = UIAlertController(
            title: NSLocalizedString("delete_event_title", value: "Etkinliği Sil", comment: "Delete event title"),
            message: String(format: NSLocalizedString("delete_event_confirmation_message", value: "'%@' etkinliğini silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.", comment: "Delete event confirmation message"), event.eventName),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("cancel_button", value: "İptal", comment: "Cancel button"),
            style: .cancel
        ))
        
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("delete_button", value: "Sil", comment: "Delete button"),
            style: .destructive
        ) { [weak self] _ in
            self?.viewModel.deleteEvent(event)
        })
        
        present(alert, animated: true)
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("ok_button", value: "Tamam", comment: "OK button"),
            style: .default
        ) { _ in
            self.updateEventsVisibility()
        })
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("try_again", value: "Tekrar Dene", comment: "Try again"),
            style: .default
        ) { _ in
            self.viewModel.loadUserData()
        })
        present(alert, animated: true)
    }

    private func showSuccessMessage(_ message: String) {
        let alert = UIAlertController(
            title: NSLocalizedString("success_title", value: "Başarılı", comment: "Success title"),
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("ok_button", value: "Tamam", comment: "OK button"),
            style: .default
        ))
        present(alert, animated: true)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            alert.dismiss(animated: true)
        }
    }

    private func showError(_ error: ServiceAccountError) {
        let alert = UIAlertController(
            title: NSLocalizedString("error_title", value: "Hata", comment: "Error title"),
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("ok_button", value: "Tamam", comment: "OK button"),
            style: .default
        ))
        
        if case .networkError = error {
            alert.addAction(UIAlertAction(
                title: NSLocalizedString("try_again", value: "Tekrar Dene", comment: "Try again"),
                style: .default
            ) { [weak self] _ in
                self?.viewModel.refreshEvents()
            })
        }
        
        present(alert, animated: true)
    }
    
    private func showEventDetails(_ event: EventModel) {
        let detailVC = EventManagementViewController()
        detailVC.event = event
        detailVC.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(detailVC, animated: true)
    }
}
