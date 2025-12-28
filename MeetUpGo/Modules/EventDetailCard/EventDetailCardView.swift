//
//  EventDetailCardView.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 15.09.2025.
//

import UIKit

protocol EventDetailCardViewDelegate: AnyObject {
    func didTapViewDetails(_ event: EventModel)
    func didTapClose()
}

class EventDetailCardView: UIView {
    
    weak var delegate: EventDetailCardViewDelegate?
    private var currentEvent: EventModel?
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
    }
    
    private lazy var containerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: -2)
        view.layer.shadowRadius = 8
        view.layer.shadowOpacity = 0.1
        return view
    }()
    
    private lazy var closeButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "xmark"), for: .normal)
        button.tintColor = Colors.textSecondary
        button.addTarget(self, action: #selector(closeButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var categoryEmojiLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 24)
        label.textAlignment = .center
        return label
    }()
    
    private lazy var eventNameLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 18, weight: .bold)
        label.textColor = Colors.primary
        label.numberOfLines = 1
        return label
    }()
    
    private lazy var dateTimeLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.textColor = Colors.textSecondary
        return label
    }()
    
    private lazy var locationLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14)
        label.textColor = Colors.textSecondary
        label.numberOfLines = 1
        return label
    }()
    
    private lazy var viewDetailsButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("view_details_button", value: "Detayları Gör", comment: "View details button"), for: .normal)
        button.backgroundColor = Colors.primary
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        button.layer.cornerRadius = 8
        button.addTarget(self, action: #selector(viewDetailsButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var timeRemainingLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textColor = UIColor.systemOrange
        label.textAlignment = .right
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        addSubview(containerView)
        
        containerView.addViews(
            closeButton,
            categoryEmojiLabel,
            eventNameLabel,
            dateTimeLabel,
            locationLabel,
            viewDetailsButton,
            timeRemainingLabel
        )
        
        setupConstraints()
        setupGestureRecognizers()
    }
    
    private func setupConstraints() {
        containerView.anchor(
            top: topAnchor,
            left: leftAnchor,
            right: rightAnchor,
            bottom: bottomAnchor
        )
        
        closeButton.anchor(
            top: containerView.topAnchor,
            right: containerView.rightAnchor,
            paddingTop: 12,
            paddingRight: 12,
            width: 24,
            height: 24
        )
        
        categoryEmojiLabel.anchor(
            top: containerView.topAnchor,
            left: containerView.leftAnchor,
            paddingTop: 16,
            paddingLeft: 16,
            width: 40,
            height: 40
        )
        
        eventNameLabel.anchor(
            top: containerView.topAnchor,
            left: categoryEmojiLabel.rightAnchor,
            right: closeButton.leftAnchor,
            paddingTop: 16,
            paddingLeft: 12,
            paddingRight: 8
        )
        
        dateTimeLabel.anchor(
            top: eventNameLabel.bottomAnchor,
            left: categoryEmojiLabel.rightAnchor,
            paddingTop: 4,
            paddingLeft: 12
        )
        
        locationLabel.anchor(
            top: dateTimeLabel.bottomAnchor,
            left: categoryEmojiLabel.rightAnchor,
            right: timeRemainingLabel.leftAnchor,
            paddingTop: 4,
            paddingLeft: 12,
            paddingRight: 8
        )
        
        timeRemainingLabel.anchor(
            right: containerView.rightAnchor,
            centerY: locationLabel.centerYAnchor,
            paddingRight: 16
        )
        
        viewDetailsButton.anchor(
            left: containerView.leftAnchor,
            right: containerView.rightAnchor,
            bottom: containerView.bottomAnchor,
            paddingLeft: 16,
            paddingRight: 16,
            paddingBottom: 16,
            height: 36
        )
    }
    
    private func setupGestureRecognizers() {
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
        addGestureRecognizer(panGesture)
    }
    
    func configure(with event: EventModel) {
        currentEvent = event
        
        categoryEmojiLabel.text = getCategoryEmoji(for: event.eventCategory)
        eventNameLabel.text = event.eventName
        
        let isTurkish = Locale.preferredLanguages.first?.hasPrefix("tr") ?? false
        let localeIdentifier = isTurkish ? "tr_TR" : "en_US"
        
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: localeIdentifier)
        dateFormatter.dateFormat = "d MMMM, EEEE"
        
        let timeFormatter = DateFormatter()
        timeFormatter.locale = Locale(identifier: localeIdentifier)
        timeFormatter.dateFormat = "HH:mm"
        
        let dateString = dateFormatter.string(from: event.eventDate)
        let timeString = timeFormatter.string(from: event.eventTime)
        dateTimeLabel.text = "\(dateString) • \(timeString)"
        
        if isTurkish {
            locationLabel.text = "📍 \(event.placeName)"
        } else {
            locationLabel.text = "📍 \(event.placeName)"
        }
        
        timeRemainingLabel.text = event.timeUntilEvent
        
        containerView.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut) {
            self.containerView.transform = .identity
        }
    }

    
    @objc private func closeButtonTapped() {
        delegate?.didTapClose()
    }
    
    @objc private func viewDetailsButtonTapped() {
        guard let event = currentEvent else { return }
        delegate?.didTapViewDetails(event)
    }
    
    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: self)
        let velocity = gesture.velocity(in: self)
        
        switch gesture.state {
        case .changed:
            if translation.y > 0 {
                transform = CGAffineTransform(translationX: 0, y: translation.y)
            }
            
        case .ended:
            let dismissThreshold: CGFloat = 50
            let velocityThreshold: CGFloat = 500
            
            if translation.y > dismissThreshold || velocity.y > velocityThreshold {
                UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseIn) {
                    self.transform = CGAffineTransform(translationX: 0, y: 200)
                } completion: { _ in
                    self.delegate?.didTapClose()
                }
            } else {
                UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0) {
                    self.transform = .identity
                }
            }
            
        default:
            break
        }
    }
    
    private func getCategoryEmoji(for category: String) -> String {
        switch category {
        case "music": return "🎵"
        case "meal": return "🍕"
        case "sports": return "⚽"
        case "art": return "🎨"
        case "job": return "💼"
        case "travel": return "🌍"
        case "education": return "📚"
        case "entertainment": return "🎬"
        case "fitness": return "💪"
        case "gaming": return "🎮"
        default: return "📍"
        }
    }
}
