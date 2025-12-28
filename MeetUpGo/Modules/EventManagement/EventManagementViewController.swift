//
//  EventManagementViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 3.10.2025.
//

import UIKit

protocol EventManagementViewControllerProtocol: AnyObject {
    func participantsDidLoad(_ participants: [ParticipantModel])
    func participantLoadDidFail(with error: ServiceEventManagementError)
    func loadingStateDidChange(isLoading: Bool)
    func participantDidRemove(_ participant: ParticipantModel)
    func participantRemovalDidFail(with error: ServiceEventManagementError)
    func eventStatisticsDidUpdate(_ statistics: EventStatistics)
    func pendingRequestsDidLoad(_ requests: [ParticipantModel])
    func pendingRequestsLoadDidFail(with error: ServiceEventManagementError)
    func participantDidApprove(_ participant: ParticipantModel)
    func participantApprovalDidFail(_ result: ParticipantApprovalResult)
    func participantDidReject(_ participant: ParticipantModel)
    func participantRejectionDidFail(with error: ServiceEventManagementError)
}

class EventManagementViewController: UIViewController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
        static let accent = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let danger = UIColor.systemRed
        static let success = UIColor(red: 146/255.0, green: 192/255.0, blue: 52/255.0, alpha: 1.0)
    }
    
    var event: EventModel!
    private var viewModel: EventManagementViewModelProtocol!
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.backgroundColor = Colors.secondary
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
    
    private lazy var eventTitleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = Colors.primary
        label.numberOfLines = 2
        return label
    }()
    
    private lazy var eventDateLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.textColor = Colors.textSecondary
        return label
    }()
    
    private lazy var statisticsContainerView: UIView = {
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
    
    private lazy var statsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.distribution = .fillEqually
        stackView.spacing = 16
        return stackView
    }()
    
    private lazy var participantsHeaderView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var participantsLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("participants_label", comment: "")
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var searchBar: UISearchBar = {
        let searchBar = UISearchBar()
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.placeholder = NSLocalizedString("search_participant_placeholder", comment: "")
        searchBar.searchBarStyle = .minimal
        searchBar.backgroundColor = .clear
        searchBar.delegate = self
        return searchBar
    }()
    
    private lazy var sortButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "arrow.up.arrow.down"), for: .normal)
        button.tintColor = Colors.primary
        button.addTarget(self, action: #selector(sortButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var participantsTableView: UITableView = {
        let tableView = UITableView()
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = false
        tableView.isScrollEnabled = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(ParticipantTableViewCell.self, forCellReuseIdentifier: "ParticipantCell")
        return tableView
    }()
    
    private lazy var noParticipantsView: UIView = {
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
    
    private lazy var noParticipantsImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "person.2.slash")
        imageView.tintColor = Colors.textSecondary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var noParticipantsLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("no_participants_yet", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        return label
    }()
    
    private lazy var loadingView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = .black.withAlphaComponent(0.3)
        view.isHidden = true
        return view
    }()
    
    private lazy var activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = Colors.primary
        return indicator
    }()
    
    private lazy var actionButtonsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.distribution = .fillEqually
        stackView.spacing = 12
        return stackView
    }()
    
    private lazy var segmentedControl: UISegmentedControl = {
        let items = [
            NSLocalizedString("participants_segment", comment: ""),
            NSLocalizedString("pending_requests_segment", comment: "")
        ]
        let control = UISegmentedControl(items: items)
        control.translatesAutoresizingMaskIntoConstraints = false
        control.selectedSegmentIndex = 0
        control.backgroundColor = Colors.lightGray
        control.selectedSegmentTintColor = Colors.primary
        control.setTitleTextAttributes([.foregroundColor: Colors.white], for: .selected)
        control.setTitleTextAttributes([.foregroundColor: Colors.textSecondary], for: .normal)
        control.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        return control
    }()
    
    private lazy var editEventButton: UIButton = {
        let button = createActionButton(
            title: NSLocalizedString("edit_button", comment: ""),
            icon: "pencil",
            backgroundColor: Colors.accent
        )
        button.addTarget(self, action: #selector(editEventTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var shareEventButton: UIButton = {
        let button = createActionButton(
            title: NSLocalizedString("share_button", comment: ""),
            icon: "square.and.arrow.up",
            backgroundColor: Colors.success
        )
        button.addTarget(self, action: #selector(shareEventTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var circularProgressView: CircularProgressView = {
        let view = CircularProgressView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private var tableViewHeightConstraint: NSLayoutConstraint!
    private var actionButtonsTopConstraint: NSLayoutConstraint!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupViewModel()
        setupUI()
        setupKeyboardHandling()
        loadData()
        
    }
    
    @objc private func segmentChanged() {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        
        if segmentedControl.selectedSegmentIndex == 0 {
            viewModel.clearSearch()
        } else {
            viewModel.clearPendingSearch()
        }
        
        updateViewForSelectedSegment()
    }
        
    private func updateViewForSelectedSegment() {
        let isParticipants = segmentedControl.selectedSegmentIndex == 0
        
        if isParticipants {
            let hasParticipants = !viewModel.filteredParticipants.isEmpty
            participantsTableView.isHidden = !hasParticipants
            noParticipantsView.isHidden = hasParticipants
            noParticipantsLabel.text = NSLocalizedString("no_participants_yet", comment: "")
            updateTableViewHeight()
        } else {
            let hasPendingRequests = !viewModel.filteredPendingRequests.isEmpty
            participantsTableView.isHidden = !hasPendingRequests
            noParticipantsView.isHidden = hasPendingRequests
            noParticipantsLabel.text = NSLocalizedString("no_pending_requests", comment: "")
            updateTableViewHeightForPending()
        }
        
        participantsTableView.reloadData()
    }
    
    @objc private func handleRefresh() {
        loadData()
    }
    
    @objc private func sortButtonTapped() {
        let alert = UIAlertController(title: NSLocalizedString("sort_title", comment: ""), message: nil, preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("sort_name_asc", comment: ""), style: .default) { [weak self] _ in
            self?.viewModel.sortParticipants(by: .nameAscending)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("sort_name_desc", comment: ""), style: .default) { [weak self] _ in
            self?.viewModel.sortParticipants(by: .nameDescending)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("sort_date_desc", comment: ""), style: .default) { [weak self] _ in
            self?.viewModel.sortParticipants(by: .joinDateDescending)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("sort_date_asc", comment: ""), style: .default) { [weak self] _ in
            self?.viewModel.sortParticipants(by: .joinDateAscending)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_button", comment: ""), style: .cancel))
        
        if let popoverController = alert.popoverPresentationController {
            popoverController.sourceView = sortButton
            popoverController.sourceRect = sortButton.bounds
        }
        
        present(alert, animated: true)
    }
    
    @objc private func editEventTapped() {
        let editVC = CreateEventViewController()
        editVC.event = event
        editVC.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(editVC, animated: true)
    }
    
    @objc private func shareEventTapped() {
        guard let event = event else { return }
        let shareText = String(format: NSLocalizedString("share_event_text", comment: ""),
                              event.eventName,
                              formatDate(event.eventDate, time: event.eventTime),
                              event.placeName,
                              event.eventDescription)
        
        let activityVC = UIActivityViewController(
            activityItems: [shareText],
            applicationActivities: nil
        )
        
        if let popoverController = activityVC.popoverPresentationController {
            popoverController.sourceView = shareEventButton
            popoverController.sourceRect = shareEventButton.bounds
        }
        
        present(activityVC, animated: true)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    private func formatDate(_ date: Date, time: Date?) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd MMM"
        dateFormatter.locale = Locale(identifier: "tr_TR")
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        return dateFormatter.string(from: date) + " " + timeFormatter.string(from: time ?? Date())
    }
    
}

extension EventManagementViewController {
    private func setupViewModel() {
        viewModel = EventManagementViewModel()
        viewModel.delegate = self
    }
    
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        title = NSLocalizedString("event_management_title", comment: "")
        
        view.addViews(scrollView, loadingView)
        loadingView.addSubview(activityIndicator)
        scrollView.addSubview(contentView)
        
        contentView.addViews(
            headerView,
            statisticsContainerView,
            participantsHeaderView,
            searchBar,
            participantsTableView,
            noParticipantsView,
            actionButtonsStackView,
            segmentedControl
        )
        
        headerView.addViews(eventTitleLabel, eventDateLabel)
        statisticsContainerView.addViews(circularProgressView)
        
        participantsHeaderView.addViews(participantsLabel, sortButton)
        
        noParticipantsView.addViews(noParticipantsLabel, noParticipantsImageView)
        
        actionButtonsStackView.addArrangedSubview(editEventButton)
        actionButtonsStackView.addArrangedSubview(shareEventButton)
        
        setupConstraints()
        configureWithEvent()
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
            paddingLeft: 16,
            paddingRight: 16,
            height: 80
        )
        
        eventTitleLabel.anchor(
            top: headerView.topAnchor,
            left: headerView.leftAnchor,
            right: headerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        eventDateLabel.anchor(
            top: eventTitleLabel.bottomAnchor,
            left: headerView.leftAnchor,
            right: headerView.rightAnchor,
            bottom: headerView.bottomAnchor,
            paddingTop: 8,
            paddingLeft: 16,
            paddingRight: 16,
            paddingBottom: 16
        )
        
        statisticsContainerView.anchor(
            top: headerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            paddingRight: 16,
            height: 200
        )
        
        circularProgressView.anchor(
            centerX: statisticsContainerView.centerXAnchor,
            centerY: statisticsContainerView.centerYAnchor,
            width: 160,
            height: 160
        )
        
        participantsHeaderView.anchor(
            top: statisticsContainerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 24,
            paddingLeft: 20,
            paddingRight: 20,
            height: 30
        )
        
        segmentedControl.anchor(
            top: statisticsContainerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 32
        )
        
        participantsHeaderView.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: 16).isActive = true
        
        participantsLabel.anchor(
            left: participantsHeaderView.leftAnchor,
            centerY: participantsHeaderView.centerYAnchor
        )
        
        sortButton.anchor(
            right: participantsHeaderView.rightAnchor,
            centerY: participantsHeaderView.centerYAnchor,
            width: 30,
            height: 30
        )
        
        searchBar.anchor(
            top: participantsHeaderView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20,
            height: 44
        )
        
        tableViewHeightConstraint = participantsTableView.heightAnchor.constraint(equalToConstant: 0)
        participantsTableView.anchor(
            top: searchBar.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20
        )
        tableViewHeightConstraint.isActive = true
        
        noParticipantsView.anchor(
            top: searchBar.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 150
        )
        
        noParticipantsImageView.anchor(
            top: noParticipantsView.topAnchor,
            centerX: noParticipantsView.centerXAnchor,
            paddingTop: 20,
            width: 50,
            height: 50
        )
        
        noParticipantsLabel.anchor(
            top: noParticipantsImageView.bottomAnchor,
            left: noParticipantsView.leftAnchor,
            right: noParticipantsView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        actionButtonsTopConstraint = actionButtonsStackView.topAnchor.constraint(equalTo: noParticipantsView.bottomAnchor, constant: 24)
        
        actionButtonsStackView.anchor(
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 40,
            height: 50
        )
        
        actionButtonsTopConstraint.isActive = true
    }
}

extension EventManagementViewController {
    private func configureWithEvent() {
        guard let event = event else { return }
        
        let currentLocale = Locale.current
        let isTurkish = currentLocale.languageCode == "tr"
        
        eventTitleLabel.text = event.eventName
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd MMM"
        dateFormatter.locale = Locale(identifier: isTurkish ? "tr_TR" : "en_US")
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        timeFormatter.locale = Locale(identifier: isTurkish ? "tr_TR" : "en_US")
        
        eventDateLabel.text = dateFormatter.string(from: event.eventDate) + ", " + timeFormatter.string(from: event.eventTime)
    }
    
    private func loadData() {
        guard let event = event else { return }
        viewModel.loadParticipants(for: event.eventID)
        viewModel.loadPendingRequests(for: self.event.eventID)
    }
}

extension EventManagementViewController {
    private func createStatView(title: String, value: String, color: UIColor) -> UIView {
        let containerView = UIView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        
        let valueLabel = UILabel()
        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        valueLabel.text = value
        valueLabel.font = .systemFont(ofSize: 24, weight: .bold)
        valueLabel.textColor = color
        valueLabel.textAlignment = .center
        
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        titleLabel.textColor = Colors.textSecondary
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 2
        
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
        
        return containerView
    }
    
    private func createActionButton(title: String, icon: String, backgroundColor: UIColor) -> UIButton {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(title, for: .normal)
        button.setImage(UIImage(systemName: icon), for: .normal)
        button.backgroundColor = backgroundColor
        button.setTitleColor(.white, for: .normal)
        button.tintColor = .white
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.layer.cornerRadius = 12
        button.imageEdgeInsets = UIEdgeInsets(top: 0, left: -8, bottom: 0, right: 0)
        return button
    }
    
    private func updateTableViewHeight() {
        let count = viewModel.filteredParticipants.count
        let cellHeight: CGFloat = 70
        tableViewHeightConstraint.constant = CGFloat(count) * cellHeight
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    private func updateParticipantsVisibility() {
        let isParticipantsSegment = segmentedControl.selectedSegmentIndex == 0
        let hasData: Bool
        
        if isParticipantsSegment {
            hasData = !viewModel.filteredParticipants.isEmpty
        } else {
            hasData = !viewModel.filteredPendingRequests.isEmpty
        }
        
        participantsTableView.isHidden = !hasData
        noParticipantsView.isHidden = hasData
        
        actionButtonsTopConstraint.isActive = false
        
        if hasData {
            actionButtonsTopConstraint = actionButtonsStackView.topAnchor.constraint(
                equalTo: participantsTableView.bottomAnchor,
                constant: 24
            )
        } else {
            actionButtonsTopConstraint = actionButtonsStackView.topAnchor.constraint(
                equalTo: noParticipantsView.bottomAnchor,
                constant: 24
            )
        }
        
        actionButtonsTopConstraint.isActive = true
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    private func updateTableViewHeightForPending() {
        let count = viewModel.filteredPendingRequests.count
        let cellHeight: CGFloat = 70
        tableViewHeightConstraint.constant = CGFloat(count) * cellHeight
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
}

extension EventManagementViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        let isParticipantsSegment = segmentedControl.selectedSegmentIndex == 0
        
        if isParticipantsSegment {
            viewModel.searchParticipants(with: searchText)
        } else {
            viewModel.searchPengingRequests(with: searchText)
        }
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        
        let isParticipantsSegment = segmentedControl.selectedSegmentIndex == 0
        
        if isParticipantsSegment {
            viewModel.clearSearch()
        } else {
            viewModel.clearPendingSearch()
        }
    }
    
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(true, animated: true)
    }
    
    func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(false, animated: true)
    }
}

extension EventManagementViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        let isParticipants = segmentedControl.selectedSegmentIndex == 0
        return isParticipants ? viewModel.filteredParticipants.count : viewModel.filteredPendingRequests.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ParticipantCell", for: indexPath) as! ParticipantTableViewCell
        
        cell.delegate = self
        
        let isParticipants = segmentedControl.selectedSegmentIndex == 0
        let participant = isParticipants ?
        viewModel.filteredParticipants[indexPath.row] :
        viewModel.filteredPendingRequests[indexPath.row]
        
        cell.configure(with: participant, isPending: !isParticipants)
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 70
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let participant = viewModel.filteredParticipants[indexPath.row]
        showParticipantDetails(participant)
    }
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let isParticipants = segmentedControl.selectedSegmentIndex == 0
        
        if isParticipants {
            return createParticipantSwipeActions(at: indexPath)
        } else {
            return createPendingRequestSwipeActions(at: indexPath)
        }
    }
}

extension EventManagementViewController {
    private func createParticipantSwipeActions(at indexPath: IndexPath) -> UISwipeActionsConfiguration {
        let participant = viewModel.filteredParticipants[indexPath.row]
        
        let removeAction = UIContextualAction(style: .destructive, title: NSLocalizedString("remove_action", comment: "")) { [weak self] _, _, completion in
            self?.showRemoveConfirmation(for: participant)
            completion(true)
        }
        removeAction.backgroundColor = Colors.danger
        removeAction.image = UIImage(systemName: "person.badge.minus")
        
        let contactAction = UIContextualAction(style: .normal, title: NSLocalizedString("contact_action", comment: "")) { [weak self] _, _, completion in
            self?.contactParticipant(participant)
            completion(true)
        }
        contactAction.backgroundColor = Colors.accent
        contactAction.image = UIImage(systemName: "phone")
        
        return UISwipeActionsConfiguration(actions: [removeAction, contactAction])
    }
    
    private func createPendingRequestSwipeActions(at indexPath: IndexPath) -> UISwipeActionsConfiguration {
        let participant = viewModel.filteredPendingRequests[indexPath.row]
        
        let approveAction = UIContextualAction(style: .normal, title: NSLocalizedString("approve_action", comment: "")) { [weak self] _, _, completion in
            self?.showApprovalConfirmation(for: participant)
            completion(true)
        }
        approveAction.backgroundColor = Colors.success
        approveAction.image = UIImage(systemName: "checkmark.circle.fill")
        
        let rejectAction = UIContextualAction(style: .destructive, title: NSLocalizedString("reject_action", comment: "")) { [weak self] _, _, completion in
            self?.showRejectionConfirmation(for: participant)
            completion(true)
        }
        rejectAction.backgroundColor = Colors.danger
        rejectAction.image = UIImage(systemName: "xmark.circle.fill")
        
        return UISwipeActionsConfiguration(actions: [rejectAction, approveAction])
    }
    
    private func showApprovalConfirmation(for participant: ParticipantModel) {
        let alert = UIAlertController(
            title: NSLocalizedString("approve_request_title", comment: ""),
            message: String(format: NSLocalizedString("approve_request_message", comment: ""), participant.fullName),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_button", comment: ""), style: .cancel))
        alert.addAction(UIAlertAction(title: NSLocalizedString("approve_button", comment: ""), style: .default) { [weak self] _ in
            guard let self = self, let event = self.event else { return }
            self.viewModel.approveParticipant(participant, for: event.eventID, senderID: event.userID, eventName: event.eventName, eventImageUrl: event.imageUrl)
        })
        
        present(alert, animated: true)
    }
    
    private func showRejectionConfirmation(for participant: ParticipantModel) {
        let alert = UIAlertController(
            title: NSLocalizedString("reject_request_title", comment: ""),
            message: String(format: NSLocalizedString("reject_request_message", comment: ""), participant.fullName),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_button", comment: ""), style: .cancel))
        alert.addAction(UIAlertAction(title: NSLocalizedString("reject_button", comment: ""), style: .destructive) { [weak self] _ in
            guard let self = self, let event = self.event else { return }
            self.viewModel.rejectParticipant(participant, for: event.eventID, senderID: event.userID, eventName: event.eventName, eventImageUrl: event.imageUrl)
        })
        
        present(alert, animated: true)
    }
    
    private func showPendingRequestDetails(_ participant: ParticipantModel) {
        let alert = UIAlertController(
            title: participant.fullName,
            message: String(format: NSLocalizedString("pending_request_details_message", comment: ""),
                          participant.email,
                          participant.phoneNumber),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("approve_button", comment: ""), style: .default) { [weak self] _ in
            self?.showApprovalConfirmation(for: participant)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("reject_button", comment: ""), style: .destructive) { [weak self] _ in
            self?.showRejectionConfirmation(for: participant)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("close_button", comment: ""), style: .cancel))
        
        present(alert, animated: true)
    }
}

extension EventManagementViewController {
    private func showParticipantDetails(_ participant: ParticipantModel) {
        let alert = UIAlertController(
            title: participant.fullName,
            message: String(format: NSLocalizedString("participant_details_message", comment: ""),
                          participant.email,
                          participant.phoneNumber,
                          formatDate(participant.joinedAt, time: nil)),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("contact_action", comment: ""), style: .default) { [weak self] _ in
            self?.contactParticipant(participant)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("close_button", comment: ""), style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func contactParticipant(_ participant: ParticipantModel) {
        let alert = UIAlertController(title: NSLocalizedString("contact_title", comment: ""), message: NSLocalizedString("contact_message", comment: ""), preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("phone_option", comment: ""), style: .default) { _ in
            if let url = URL(string: "tel://\(participant.phoneNumber)") {
                UIApplication.shared.open(url)
            }
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("email_option", comment: ""), style: .default) { _ in
            if let url = URL(string: "mailto:\(participant.email)") {
                UIApplication.shared.open(url)
            }
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_button", comment: ""), style: .cancel))
        
        if let popoverController = alert.popoverPresentationController {
            popoverController.sourceView = view
            popoverController.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 0, height: 0)
            popoverController.permittedArrowDirections = []
        }
        
        present(alert, animated: true)
    }
    
    private func showRemoveConfirmation(for participant: ParticipantModel) {
        let alert = UIAlertController(
            title: NSLocalizedString("remove_participant_title", comment: ""),
            message: String(format: NSLocalizedString("remove_participant_message", comment: ""), participant.fullName),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_button", comment: ""), style: .cancel))
        alert.addAction(UIAlertAction(title: NSLocalizedString("remove_button", comment: ""), style: .destructive) { [weak self] _ in
            guard let self = self, let event = self.event else { return }
            self.viewModel.removeParticipant(participant, from: event.eventID)
        })
        
        present(alert, animated: true)
    }
}

extension EventManagementViewController: EventManagementViewControllerProtocol {
    func pendingRequestsDidLoad(_ requests: [ParticipantModel]) {
        if segmentedControl.selectedSegmentIndex == 1 {
            updateTableViewHeightForPending()
            updateParticipantsVisibility()
            participantsTableView.reloadData()
        }
    }
    
    func pendingRequestsLoadDidFail(with error: ServiceEventManagementError) {
        showAlert(title: NSLocalizedString("error_title", comment: ""), message: String(format: NSLocalizedString("pending_requests_load_error", comment: ""), error.localizedDescription))
    }
    
    func participantDidApprove(_ participant: ParticipantModel) {
        let message = String(format: NSLocalizedString("participant_approved_message", comment: ""), participant.fullName)
        showSuccessAlert(message: message)
        
        if segmentedControl.selectedSegmentIndex == 0 {
            updateTableViewHeight()
        } else {
            updateTableViewHeightForPending()
        }
        
        updateParticipantsVisibility()
        participantsTableView.reloadData()
    }
    
    func participantApprovalDidFail(_ result: ParticipantApprovalResult) {
        var message = ""
        
        switch result {
        case .success:
            return
        case .capacityFull:
            message = NSLocalizedString("approval_capacity_full_error", comment: "")
        case .participantNotFound:
            message = NSLocalizedString("approval_participant_not_found_error", comment: "")
        case .error(let error):
            message = String(format: NSLocalizedString("approval_failed_error", comment: ""), error.localizedDescription)
        }
        
        showAlert(title: NSLocalizedString("error_title", comment: ""), message: message)
    }
    
    func participantDidReject(_ participant: ParticipantModel) {
        let message = String(format: NSLocalizedString("participant_rejected_message", comment: ""), participant.fullName)
        showSuccessAlert(message: message)
        
        updateTableViewHeightForPending()
        updateParticipantsVisibility()
        participantsTableView.reloadData()
    }
    
    func participantRejectionDidFail(with error: ServiceEventManagementError) {
        showAlert(title: NSLocalizedString("error_title", comment: ""), message: String(format: NSLocalizedString("rejection_failed_error", comment: ""), error.localizedDescription))
    }
    
    func participantsDidLoad(_ participants: [ParticipantModel]) {
        updateTableViewHeight()
        updateParticipantsVisibility()
        participantsTableView.reloadData()
    }
    
    func participantLoadDidFail(with error: ServiceEventManagementError) {
        showAlert(title: NSLocalizedString("error_title", comment: ""), message: error.localizedDescription)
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
    
    func participantDidRemove(_ participant: ParticipantModel) {
        showSuccessAlert(message: String(format: NSLocalizedString("participant_removed_message", comment: ""), participant.fullName))
        updateTableViewHeight()
        updateParticipantsVisibility()
        participantsTableView.reloadData()
    }
    
    func participantRemovalDidFail(with error: ServiceEventManagementError) {
        showAlert(title: NSLocalizedString("error_title", comment: ""), message: error.localizedDescription)
    }
    
    func eventStatisticsDidUpdate(_ statistics: EventStatistics) {
        let color: UIColor
        
        if let limit = statistics.participantLimit {
            let percentage = Double(statistics.totalParticipants) / Double(limit)
            if percentage >= 0.8 {
                color = UIColor.systemRed
            } else if percentage >= 0.5 {
                color = UIColor.systemOrange
            } else {
                color = Colors.success
            }
        } else {
            color = Colors.primary
        }
        
        circularProgressView.configure(
            current: statistics.totalParticipants,
            total: statistics.participantLimit,
            title: NSLocalizedString("participant_stats_title", comment: ""),
            color: color
        )
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        present(alert, animated: true)
    }
    
    private func showSuccessAlert(message: String) {
        let alert = UIAlertController(title: NSLocalizedString("success_title", comment: ""), message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        present(alert, animated: true)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            alert.dismiss(animated: true)
        }
    }
}

extension EventManagementViewController: ParticipantCellDelegate {
    func didTapApprove(participant: ParticipantModel) {
        showApprovalConfirmation(for: participant)
    }
    
    func didTapReject(participant: ParticipantModel) {
        showRejectionConfirmation(for: participant)
    }
}

extension EventManagementViewController {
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
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        
        let keyboardHeight = keyboardFrame.height
        let contentInsets = UIEdgeInsets(top: 0, left: 0, bottom: keyboardHeight, right: 0)
        
        scrollView.contentInset = contentInsets
        scrollView.scrollIndicatorInsets = contentInsets
    }
    
    @objc private func keyboardWillHide(notification: NSNotification) {
        UIView.animate(withDuration: 0.25) {
            self.scrollView.contentInset = .zero
            self.scrollView.scrollIndicatorInsets = .zero
        }
    }
}
