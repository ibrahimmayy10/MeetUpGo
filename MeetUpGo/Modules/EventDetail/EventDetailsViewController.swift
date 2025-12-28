//
//  EventDetailsViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 16.09.2025.
//

import UIKit
import MapKit
import Firebase

class EventDetailsViewController: UIViewController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
        static let accent = UIColor.systemBlue
        static let warning = UIColor.systemRed
    }
    
    var event: EventModel!
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.backgroundColor = Colors.secondary
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var headerImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.backgroundColor = Colors.lightGray
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 16
        imageView.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        return imageView
    }()
    
    private lazy var closeButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        button.backgroundColor = Colors.white.withAlphaComponent(0.9)
        button.tintColor = Colors.primary
        button.layer.cornerRadius = 20
        button.addTarget(self, action: #selector(closeButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var categoryLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.backgroundColor = Colors.primary
        label.textColor = Colors.white
        label.textAlignment = .center
        label.layer.cornerRadius = 12
        label.clipsToBounds = true
        label.layer.masksToBounds = true
        return label
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 28, weight: .bold)
        label.textColor = Colors.primary
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var organizerLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        return label
    }()
    
    private lazy var infoContainerView: UIView = {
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
    
    private lazy var dateTimeStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
        return stackView
    }()
    
    private lazy var dateIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "calendar")
        imageView.tintColor = Colors.primary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var dateTimeLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.primary
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var locationStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
        return stackView
    }()
    
    private lazy var locationIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "location")
        imageView.tintColor = Colors.primary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var locationLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.primary
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var phoneNumberStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
        return stackView
    }()
    
    private lazy var phoneNumberIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "phone")
        imageView.tintColor = Colors.primary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var phoneNumberLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.primary
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var priceStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
        return stackView
    }()
    
    private lazy var priceIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "creditcard")
        imageView.tintColor = Colors.primary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var priceLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 18, weight: .bold)
        label.textColor = Colors.accent
        return label
    }()
    
    private lazy var participantCountStackView: UIStackView = {
            let stackView = UIStackView()
            stackView.translatesAutoresizingMaskIntoConstraints = false
            stackView.axis = .horizontal
            stackView.spacing = 12
            stackView.alignment = .center
            return stackView
        }()
        
    private lazy var participantCountIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "person.2.fill")
        imageView.tintColor = Colors.primary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
        
    private lazy var participantCountLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var descriptionTitleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("event_description_title", comment: "")
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var descriptionContainerView: UIView = {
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
    
    private lazy var descriptionLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .regular)
        label.textColor = Colors.textSecondary
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        return label
    }()
    
    private lazy var mapContainerView: UIView = {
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
    
    private lazy var mapTitleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("location_title", comment: "")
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
        return mapView
    }()
    
    private lazy var directionsButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("get_directions_button", comment: ""), for: .normal)
        button.setTitleColor(Colors.primary, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        button.backgroundColor = Colors.secondary
        button.layer.cornerRadius = 12
        button.addTarget(self, action: #selector(directionsButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var actionButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("join_event_button", comment: ""), for: .normal)
        button.setTitleColor(Colors.white, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .bold)
        button.backgroundColor = Colors.primary
        button.layer.cornerRadius = 16
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 4)
        button.layer.shadowRadius = 8
        button.layer.shadowOpacity = 0.2
        button.addTarget(self, action: #selector(actionButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private let viewModel = EventDetailsViewModel()
    private var participationStatus: ParticipationStatus = .notParticipant
    private var currentParticipantCount = 0
    private var participantLimit: Int?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupViewModel()
        setupUI()
        configureWithEvent()
        setupMap()
        checkParticipationStatus()
        
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewModel.stopListeningForEventUpdates()
    }
    
    private func setupViewModel() {
        viewModel.delegate = self
        
        if let event = event {
            viewModel.startListeningForEventUpdates(eventID: event.eventID)
        }
    }
}

extension EventDetailsViewController: EventDetailsViewModelProtocol {
    func eventJoinStatusChanged(_ result: JoinEventResult) {
        switch result {
        case .requestSent:
            participationStatus = .requestPending
            updateActionButton()
            showAlert(title: NSLocalizedString("request_sent_title", comment: ""),
                     message: NSLocalizedString("request_sent_message", comment: ""))
            
        case .requestCancelled:
            participationStatus = .notParticipant
            updateActionButton()
            showAlert(title: NSLocalizedString("request_cancelled_title", comment: ""),
                     message: NSLocalizedString("request_cancelled_message", comment: ""))
            
        case .left:
            participationStatus = .notParticipant
            currentParticipantCount -= 1
            updateActionButton()
            showAlert(title: NSLocalizedString("left_event_title", comment: ""),
                     message: NSLocalizedString("left_event_message", comment: ""))
            
        case .error(let error):
            showAlert(title: NSLocalizedString("error_title", comment: ""),
                     message: error.localizedDescription)
        }
    }
    
    func eventDataUpdated() {
        checkParticipationStatus()
    }
    
    func participationStatusChanged(_ status: ParticipationStatus) {
        participationStatus = status
        updateActionButton()
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        present(alert, animated: true)
    }
}

extension EventDetailsViewController {
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        contentView.addViews(
            headerImageView,
            closeButton,
            categoryLabel,
            titleLabel,
            organizerLabel,
            infoContainerView,
            descriptionTitleLabel,
            descriptionContainerView,
            mapContainerView,
            actionButton
        )
        
        infoContainerView.addViews(
            dateTimeStackView,
            locationStackView,
            phoneNumberStackView,
            priceStackView,
        )
        
        dateTimeStackView.addArrangedSubview(dateIcon)
        dateTimeStackView.addArrangedSubview(dateTimeLabel)
        
        locationStackView.addArrangedSubview(locationIcon)
        locationStackView.addArrangedSubview(locationLabel)
        
        phoneNumberStackView.addArrangedSubview(phoneNumberIcon)
        phoneNumberStackView.addArrangedSubview(phoneNumberLabel)
        
        priceStackView.addArrangedSubview(priceIcon)
        priceStackView.addArrangedSubview(priceLabel)
        
        participantCountStackView.addArrangedSubview(participantCountIcon)
        participantCountStackView.addArrangedSubview(participantCountLabel)
        
        descriptionContainerView.addSubview(descriptionLabel)
        
        mapContainerView.addViews(
            mapTitleLabel,
            mapView,
            directionsButton
        )
        
        setupConstraints()
    }
    
    private func setupConstraints() {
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
        
        headerImageView.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            height: 250
        )
        
        closeButton.anchor(
            top: headerImageView.topAnchor,
            right: headerImageView.rightAnchor,
            paddingTop: 20,
            paddingRight: 20,
            width: 40,
            height: 40
        )
        
        categoryLabel.anchor(
            top: headerImageView.bottomAnchor,
            left: contentView.leftAnchor,
            paddingTop: -25,
            paddingLeft: 20,
            height: 32
        )
        categoryLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 112).isActive = true
        
        titleLabel.anchor(
            top: categoryLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        organizerLabel.anchor(
            top: titleLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 8,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        infoContainerView.anchor(
            top: organizerLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            height: 160
        )
        
        dateTimeStackView.anchor(
            top: infoContainerView.topAnchor,
            left: infoContainerView.leftAnchor,
            right: infoContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        dateIcon.anchor(width: 20, height: 20)
        
        locationStackView.anchor(
            top: dateTimeStackView.bottomAnchor,
            left: infoContainerView.leftAnchor,
            right: infoContainerView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        locationIcon.anchor(width: 20, height: 20)
        
        phoneNumberStackView.anchor(
            top: locationStackView.bottomAnchor,
            left: infoContainerView.leftAnchor,
            right: infoContainerView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        priceStackView.anchor(
            top: phoneNumberStackView.bottomAnchor,
            left: infoContainerView.leftAnchor,
            right: infoContainerView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        priceIcon.anchor(width: 20, height: 20)
        
        descriptionTitleLabel.anchor(
            top: infoContainerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 24,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        descriptionContainerView.anchor(
            top: descriptionTitleLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        descriptionLabel.anchor(
            top: descriptionContainerView.topAnchor,
            left: descriptionContainerView.leftAnchor,
            right: descriptionContainerView.rightAnchor,
            bottom: descriptionContainerView.bottomAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            paddingRight: 16,
            paddingBottom: 16
        )
        
        mapContainerView.anchor(
            top: descriptionContainerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 24,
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
        
        directionsButton.anchor(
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
        
        actionButton.anchor(
            top: mapContainerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 24,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 40,
            height: 56
        )
    }
    
    private func updateInfoContainerConstraints() {
        infoContainerView.constraints.first { $0.firstAttribute == .height }?.constant = 200
        
        participantCountStackView.anchor(
            top: priceStackView.bottomAnchor,
            left: infoContainerView.leftAnchor,
            right: infoContainerView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 16,
            paddingRight: 16
        )
        
        participantCountIcon.anchor(width: 20, height: 20)
    }
}

extension EventDetailsViewController {
    private func configureWithEvent() {
        guard let event = event else { return }
        
        titleLabel.text = event.title
        organizerLabel.text = String(format: NSLocalizedString("organizer_label", comment: ""), event.organizerName)
        categoryLabel.text = NSLocalizedString(event.eventCategory, comment: "")
        descriptionLabel.text = event.eventDescription
        locationLabel.text = event.placeName
        phoneNumberLabel.text = event.phoneNumber
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMMM yyyy, HH:mm"
        formatter.locale = Locale(identifier: "tr_TR")
        dateTimeLabel.text = formatter.string(from: event.eventDate)
        
        if event.isPaid {
            priceLabel.text = String(format: NSLocalizedString("price_format", comment: ""), event.price)
        } else {
            priceLabel.text = NSLocalizedString("free_event", comment: "")
        }
        
        if let url = URL(string: event.imageUrl) {
            loadImage(from: url)
        } else {
            headerImageView.backgroundColor = Colors.primary.withAlphaComponent(0.3)
        }
    }
    
    private func loadImage(from url: URL) {
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let data = data, let image = UIImage(data: data) else { return }
            
            DispatchQueue.main.async {
                self?.headerImageView.image = image
            }
        }.resume()
    }
    
    private func setupMap() {
        guard let event = event else { return }
        
        let annotation = MKPointAnnotation()
        annotation.coordinate = event.coordinate
        annotation.title = event.title
        
        mapView.addAnnotation(annotation)
        
        let region = MKCoordinateRegion(
            center: event.coordinate,
            latitudinalMeters: 1000,
            longitudinalMeters: 1000
        )
        mapView.setRegion(region, animated: false)
    }
}

extension EventDetailsViewController {
    @objc private func closeButtonTapped() {
        dismiss(animated: true)
    }
    
    @objc private func directionsButtonTapped() {
        guard let event = event else { return }
        
        let placemark = MKPlacemark(coordinate: event.coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = event.title
        
        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
    
    @objc private func actionButtonTapped() {
        guard let event = event else { return }
        
        if event.isPaid {
            openWhatsapp(with: event.phoneNumber, eventTitle: event.eventName)
        } else {
            switch participationStatus {
            case .notParticipant:
                showJoinEventConfirmation()
            case .requestPending:
                showCancelRequestConfirmation()
            case .approved:
                showLeaveEventConfirmation()
            }
        }
    }
    
    private func updateActionButton() {
        guard let event = event else { return }
        
        if Auth.auth().currentUser?.uid == event.userID {
            actionButton.setTitle(NSLocalizedString("your_event_label", comment: ""), for: .normal)
            actionButton.backgroundColor = .systemGray
            actionButton.isEnabled = false
        } else {
            if event.isPaid {
                actionButton.setTitle(NSLocalizedString("contact_whatsapp_button", comment: ""), for: .normal)
                actionButton.backgroundColor = UIColor(red: 37/255, green: 211/255, blue: 102/255, alpha: 1)
                actionButton.isEnabled = true
            } else {
                switch participationStatus {
                case .notParticipant:
                    if let limit = participantLimit, limit > 0, currentParticipantCount >= limit {
                        actionButton.setTitle(NSLocalizedString("capacity_full_label", comment: ""), for: .normal)
                        actionButton.backgroundColor = UIColor.systemGray
                        actionButton.isEnabled = false
                    } else {
                        actionButton.setTitle(NSLocalizedString("send_join_request_button", comment: ""), for: .normal)
                        actionButton.backgroundColor = Colors.primary
                        actionButton.isEnabled = true
                    }
                    
                case .requestPending:
                    actionButton.setTitle(NSLocalizedString("cancel_request_button", comment: ""), for: .normal)
                    actionButton.backgroundColor = Colors.warning
                    actionButton.isEnabled = true
                    
                case .approved:
                    actionButton.setTitle(NSLocalizedString("leave_event_button", comment: ""), for: .normal)
                    actionButton.backgroundColor = UIColor.systemRed
                    actionButton.isEnabled = true
                }
            }
        }
        
        updateParticipantCountLabel()
    }
}

extension EventDetailsViewController {
    private func openWhatsapp(with phoneNumber: String, eventTitle: String) {
        let cleanedPhoneNumber = phoneNumber.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)
        let formattedNumber = formatTurkishPhoneNumber(cleanedPhoneNumber)
        let message = String(format: NSLocalizedString("whatsapp_message_format", comment: ""), eventTitle)
        
        guard let encodedMessage = message.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            showWhatsAppError()
            return
        }
        
        let whatsappUrl = "https://wa.me/\(formattedNumber)?text=\(encodedMessage)"
        
        guard let url = URL(string: whatsappUrl) else {
            showWhatsAppError()
            return
        }
        
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url) { success in
                if !success {
                    DispatchQueue.main.async {
                        self.showWhatsAppError()
                    }
                }
            }
        } else {
            showWhatsAppNotInstalledAlert()
        }
    }
    
    private func formatTurkishPhoneNumber(_ phoneNumber: String) -> String {
        var number = phoneNumber
        
        if number.hasPrefix("+") {
            return number
        }
        
        if number.hasPrefix("0") {
            number = String(number.dropFirst())
            return "+90\(number)"
        } else if number.hasPrefix("90") {
            return "+\(number)"
        } else if number.count == 10 {
            return "+90\(number)"
        }
        
        return number
    }
    
    private func showWhatsAppError() {
        let message = String(format: NSLocalizedString("whatsapp_error_message", comment: ""), event?.phoneNumber ?? "")
        let alert = UIAlertController(
            title: NSLocalizedString("error_title", comment: ""),
            message: message,
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default))
        present(alert, animated: true)
    }
    
    private func showWhatsAppNotInstalledAlert() {
        let alert = UIAlertController(
            title: NSLocalizedString("whatsapp_not_found_title", comment: ""),
            message: NSLocalizedString("whatsapp_not_found_message", comment: ""),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("go_to_app_store_button", comment: ""), style: .default) { _ in
            if let url = URL(string: "https://apps.apple.com/app/whatsapp-messenger/id310633997") {
                UIApplication.shared.open(url)
            }
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_button", comment: ""), style: .cancel))
        
        present(alert, animated: true)
    }
}

extension EventDetailsViewController {
    private func updateParticipantCountLabel() {
        if participantCountLabel.superview == nil {
            infoContainerView.addSubview(participantCountLabel)
            participantCountStackView.addArrangedSubview(participantCountIcon)
            participantCountStackView.addArrangedSubview(participantCountLabel)
            infoContainerView.addSubview(participantCountStackView)
            
            updateInfoContainerConstraints()
        }
        
        if let limit = participantLimit, limit > 0 {
            participantCountLabel.text = String(format: NSLocalizedString("participant_count_with_limit", comment: ""), currentParticipantCount, limit)
        } else {
            participantCountLabel.text = String(format: NSLocalizedString("participant_count_unlimited", comment: ""), currentParticipantCount)
        }
    }
    
    private func showJoinEventConfirmation() {
        guard let event = event else { return }
        
        let message: String
        if let limit = participantLimit {
            message = String(format: NSLocalizedString("join_event_confirmation_with_limit", comment: ""), currentParticipantCount, limit)
        } else {
            message = String(format: NSLocalizedString("join_event_confirmation_unlimited", comment: ""), currentParticipantCount)
        }
        
        let alert = UIAlertController(
            title: NSLocalizedString("join_request_title", comment: ""),
            message: message,
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("send_button", comment: ""), style: .default) { [weak self] _ in
            self?.viewModel.sendJoinRequest(eventID: event.eventID, receiverID: event.userID, eventName: event.eventName, eventImageUrl: event.imageUrl)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_button", comment: ""), style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func showCancelRequestConfirmation() {
        guard let event = event else { return }
        
        let alert = UIAlertController(
            title: NSLocalizedString("cancel_request_title", comment: ""),
            message: NSLocalizedString("cancel_request_confirmation_message", comment: ""),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_request_action", comment: ""), style: .destructive) { [weak self] _ in
            self?.viewModel.sendJoinRequest(eventID: event.eventID, receiverID: event.userID, eventName: event.eventName, eventImageUrl: event.imageUrl)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("dismiss_button", comment: ""), style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func showLeaveEventConfirmation() {
        guard let event = event else { return }
        
        let alert = UIAlertController(
            title: NSLocalizedString("leave_event_title", comment: ""),
            message: NSLocalizedString("leave_event_confirmation_message", comment: ""),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("leave_button", comment: ""), style: .destructive) { [weak self] _ in
            self?.viewModel.sendJoinRequest(eventID: event.eventID, receiverID: event.userID, eventName: event.eventName, eventImageUrl: event.imageUrl)
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel_button", comment: ""), style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func checkParticipationStatus() {
        guard let event = event else { return }
        
        viewModel.checkUserParticipationStatus(eventID: event.eventID) { [weak self] (status, participantCount, limit) in
            self?.participationStatus = status
            self?.currentParticipantCount = participantCount
            self?.participantLimit = limit
            self?.updateActionButton()
        }
    }
}
