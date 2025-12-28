//
//  EventTableViewCell.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 8.09.2025.
//

import UIKit

class PopularEventTableViewCell: UITableViewCell {

    private lazy var containerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = .white
        view.layer.cornerRadius = 12
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 1)
        view.layer.shadowRadius = 4
        view.layer.shadowOpacity = 0.1
        return view
    }()
    
    private lazy var emojiLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 20)
        return label
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textColor = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        return label
    }()
    
    private lazy var dateLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14)
        label.textColor = .systemGray
        return label
    }()
    
    private lazy var locationLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14)
        label.textColor = .systemGray2
        return label
    }()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupCell()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupCell() {
        backgroundColor = .clear
        selectionStyle = .none
        
        contentView.addSubview(containerView)
        containerView.addViews(emojiLabel, titleLabel, dateLabel, locationLabel)
        
        containerView.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 4,
            paddingBottom: 4
        )
        
        emojiLabel.anchor(
            left: containerView.leftAnchor,
            centerY: containerView.centerYAnchor,
            paddingLeft: 16
        )
        
        titleLabel.anchor(
            top: containerView.topAnchor,
            left: emojiLabel.rightAnchor,
            paddingTop: 16,
            paddingLeft: 12
        )
        
        titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: containerView.trailingAnchor, constant: -16).isActive = true
        
        dateLabel.anchor(
            top: titleLabel.bottomAnchor,
            left: titleLabel.leftAnchor,
            paddingTop: 4
        )
        
        locationLabel.anchor(
            top: dateLabel.bottomAnchor,
            left: titleLabel.leftAnchor,
            paddingTop: 2
        )
    }
    
    func configure(event: EventModel) {
        let currentLocale = Locale.current
        let isTurkish = currentLocale.languageCode == "tr"
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd MMM"
        dateFormatter.locale = Locale(identifier: isTurkish ? "tr_TR" : "en_US")
        let formattedDate = dateFormatter.string(from: event.eventDate)
        
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        timeFormatter.locale = Locale(identifier: isTurkish ? "tr_TR" : "en_US")
        let formattedTime = timeFormatter.string(from: event.eventTime)
        
        let dateTimeString = "\(formattedDate), \(formattedTime)"
        let categoryEmoji = getCategoryEmoji(for: event.eventCategory)
        
        titleLabel.text = event.eventName
        dateLabel.text = dateTimeString
        locationLabel.text = "📍 \(event.placeName)"
        emojiLabel.text = categoryEmoji
    }
    
    private func getCategoryEmoji(for category: String) -> String {
        let categoryMap: [String: String] = [
            "music": "🎵",
            "meal": "🍕",
            "sports": "⚽",
            "art": "🎨",
            "job": "💼",
            "travel": "🌍",
            "education": "📚",
            "entertainment": "🎬",
            "fitness": "💪",
            "gaming": "🎮"
        ]
        return categoryMap[category] ?? "📅"
    }

}
