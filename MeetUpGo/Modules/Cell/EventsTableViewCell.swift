//
//  AccountEventTableViewCell.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 23.09.2025.
//

import UIKit

class EventsTableViewCell: UITableViewCell {

    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
    }
    
    private lazy var containerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.cornerRadius = 12
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 1)
        view.layer.shadowRadius = 3
        view.layer.shadowOpacity = 0.1
        return view
    }()
    
    private lazy var eventImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.layer.cornerRadius = 8
        imageView.clipsToBounds = true
        imageView.backgroundColor = Colors.lightGray
        imageView.contentMode = .scaleAspectFill
        return imageView
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textColor = Colors.primary
        label.numberOfLines = 1
        return label
    }()
    
    private lazy var dateLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.textColor = Colors.textSecondary
        return label
    }()
    
    private lazy var locationLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = Colors.textSecondary
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }()
    
    private lazy var participantsLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textColor = Colors.primary
        label.textAlignment = .center
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        label.setContentHuggingPriority(.required, for: .horizontal)
        return label
    }()
    
    private lazy var participantsIcon: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "person.2.fill"))
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.tintColor = Colors.primary
        imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
        imageView.setContentHuggingPriority(.required, for: .horizontal)
        return imageView
    }()
    
    private lazy var participantsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 5
        stackView.alignment = .center
        stackView.setContentCompressionResistancePriority(.required, for: .horizontal)
        stackView.setContentHuggingPriority(.required, for: .horizontal)
        return stackView
    }()
    
    private lazy var statusIndicator: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.layer.cornerRadius = 4
        return view
    }()
    
    private var currentImageTask: URLSessionDataTask?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        backgroundColor = .clear
        selectionStyle = .none
        
        contentView.addSubview(containerView)
        
        containerView.addViews(
            eventImageView,
            titleLabel,
            dateLabel,
            locationLabel,
            participantsStackView,
            statusIndicator
        )
        
        participantsStackView.addArrangedSubview(participantsIcon)
        participantsStackView.addArrangedSubview(participantsLabel)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        containerView.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 4,
            paddingBottom: 4
        )
        
        eventImageView.anchor(
            left: containerView.leftAnchor,
            centerY: containerView.centerYAnchor,
            paddingLeft: 12,
            width: 60,
            height: 60
        )
        
        statusIndicator.anchor(
            top: containerView.topAnchor,
            right: containerView.rightAnchor,
            paddingTop: 12,
            paddingRight: 12,
            width: 8,
            height: 8
        )
        
        titleLabel.anchor(
            top: containerView.topAnchor,
            left: eventImageView.rightAnchor,
            right: statusIndicator.leftAnchor,
            paddingTop: 12,
            paddingLeft: 12,
            paddingRight: 8
        )
        
        dateLabel.anchor(
            top: titleLabel.bottomAnchor,
            left: eventImageView.rightAnchor,
            paddingTop: 4,
            paddingLeft: 12
        )
        
        participantsStackView.anchor(
            right: containerView.rightAnchor,
            bottom: containerView.bottomAnchor,
            paddingRight: 12,
            paddingBottom: 12
        )
        
        locationLabel.anchor(
            top: dateLabel.bottomAnchor,
            left: eventImageView.rightAnchor,
            paddingTop: 4,
            paddingLeft: 12
        )
        
        locationLabel.rightAnchor.constraint(lessThanOrEqualTo: participantsStackView.leftAnchor, constant: -8).isActive = true
        
        participantsStackView.bottomAnchor.constraint(equalTo: locationLabel.bottomAnchor).isActive = true
    }
    
    func configure(with event: EventModel) {
        currentImageTask?.cancel()
        
        titleLabel.text = event.eventName
        locationLabel.text = event.placeName
        participantsLabel.text = "\(event.participants?.count ?? 0)"
        
        let isTurkish = Locale.current.languageCode == "tr"
        let selectedLocale = Locale(identifier: isTurkish ? "tr_TR" : "en_US")
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd MMM"
        dateFormatter.locale = selectedLocale
        
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        timeFormatter.locale = selectedLocale
        
        dateLabel.text = "\(dateFormatter.string(from: event.eventDate)), \(timeFormatter.string(from: event.eventTime))"
        
        let now = Date()
        if event.eventDate > now {
            statusIndicator.backgroundColor = .systemGreen
        } else {
            statusIndicator.backgroundColor = .systemGray
        }
        
        if let url = URL(string: event.imageUrl) {
            loadImage(from: url)
        } else {
            eventImageView.image = UIImage(systemName: "calendar")
        }
    }
    
    private func loadImage(from url: URL) {
        currentImageTask = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let data = data, let image = UIImage(data: data) else { return }
            
            DispatchQueue.main.async {
                self?.eventImageView.image = image
            }
        }
        currentImageTask?.resume()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        
        currentImageTask?.cancel()
        currentImageTask = nil
        
        eventImageView.image = UIImage(systemName: "person.circle.fill")
        eventImageView.tintColor = Colors.lightGray
        
        titleLabel.text = nil
        dateLabel.text = nil
        locationLabel.text = nil
        participantsLabel.text = nil
    }
}
