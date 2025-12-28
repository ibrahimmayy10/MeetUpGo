//
//  NotificationsTableViewCell.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 8.10.2025.
//

import UIKit

class NotificationsTableViewCell: UITableViewCell {

    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
    }
    
    private lazy var containerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.cornerRadius = 12
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 1)
        view.layer.shadowRadius = 4
        view.layer.shadowOpacity = 0.1
        return view
    }()
    
    private let profileImageView: UIImageView = {
        let iv = UIImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = 25
        iv.backgroundColor = .systemGray5
        return iv
    }()
    
    private let messageLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14)
        label.textColor = Colors.textSecondary
        label.numberOfLines = 0
        return label
    }()
    
    private let timeLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 12)
        label.textColor = .tertiaryLabel
        return label
    }()
    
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
        
        contentView.addViews(containerView)
        containerView.addViews(profileImageView, messageLabel, timeLabel)
        
        containerView.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 4,
            paddingBottom: 4
        )
        
        profileImageView.anchor(
            left: containerView.leftAnchor,
            centerY: containerView.centerYAnchor,
            paddingLeft: 16,
            width: 50,
            height: 50
        )
        
        messageLabel.anchor(
            left: profileImageView.rightAnchor,
            right: containerView.rightAnchor,
            centerY: containerView.centerYAnchor,
            paddingLeft: 12,
            paddingRight: 16
        )
        
        timeLabel.anchor(
            top: containerView.topAnchor,
            right: containerView.rightAnchor,
            paddingTop: 8,
            paddingRight: 16
        )
    }
    
    func configure(with displayModel: NotificationDisplayModel) {
        switch displayModel.notification.type {
        case "approved":
            messageLabel.text = String(format: NSLocalizedString("notification_approved_message", comment: ""), displayModel.senderFullName, displayModel.notification.eventName ?? "")
        case "requests":
            messageLabel.text = String(format: NSLocalizedString("notification_request_message", comment: ""), displayModel.senderFullName, displayModel.notification.eventName ?? "")
        case "other":
            if displayModel.notification.message.contains("notification_left_event") {
                messageLabel.text = String(format: NSLocalizedString("notification_left_message", comment: ""), displayModel.senderFullName, displayModel.notification.eventName ?? "")
            } else if displayModel.notification.message.contains("notification_request_rejected") {
                messageLabel.text = String(format: NSLocalizedString("notification_reject_message", comment: ""), displayModel.senderFullName, displayModel.notification.eventName ?? "")
            }
        default:
            print("")
        }
        
        if !displayModel.senderImageUrl.isEmpty {
            loadImage(from: displayModel.senderImageUrl)
        } else {
            profileImageView.image = UIImage(systemName: "person.circle.fill")
        }
        
        timeLabel.text = formatDate(displayModel.notification.timestamp.dateValue())
        
        if displayModel.notification.isRead {
            containerView.backgroundColor = Colors.white
        } else {
            containerView.backgroundColor = UIColor(red: 240/255, green: 247/255, blue: 252/255, alpha: 1)
        }
    }
    
    private func loadImage(from urlString: String) {
        guard let url = URL(string: urlString) else { return }
        
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data = data, let image = UIImage(data: data) else { return }
            
            DispatchQueue.main.async {
                self?.profileImageView.image = image
            }
        }.resume()
    }
    
    private func formatDate(_ date: Date) -> String {
        let currentLocale = Locale.current
        let isTurkish = currentLocale.languageCode == "tr"
        
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.locale = Locale(identifier: isTurkish ? "tr_TR" : "en_US")
        return formatter.localizedString(for: date, relativeTo: Date())
    }

}
