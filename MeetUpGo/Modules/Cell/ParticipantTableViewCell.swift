//
//  ParticipantTableViewCell.swift - Düzeltilmiş Versiyon
//  MeetUpGo
//

import UIKit

protocol ParticipantCellDelegate: AnyObject {
    func didTapApprove(participant: ParticipantModel)
    func didTapReject(participant: ParticipantModel)
}

class ParticipantTableViewCell: UITableViewCell {
    
    weak var delegate: ParticipantCellDelegate?
    private var participant: ParticipantModel?
    private var currentImageTask: URLSessionDataTask?
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
        static let success = UIColor(red: 146/255.0, green: 192/255.0, blue: 52/255.0, alpha: 1.0)
        static let warning = UIColor.systemOrange
        static let danger = UIColor.systemRed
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
    
    private lazy var profileImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.layer.cornerRadius = 25
        imageView.clipsToBounds = true
        imageView.backgroundColor = Colors.lightGray
        imageView.contentMode = .scaleAspectFill
        imageView.image = UIImage(systemName: "person.circle.fill")
        imageView.tintColor = Colors.lightGray
        return imageView
    }()
    
    private lazy var nameLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textColor = Colors.primary
        label.numberOfLines = 1
        return label
    }()
    
    private lazy var emailLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.textColor = Colors.textSecondary
        label.numberOfLines = 1
        return label
    }()
    
    private lazy var joinDateLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = Colors.textSecondary
        label.numberOfLines = 1
        return label
    }()
    
    private lazy var statusBadge: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.layer.cornerRadius = 8
        view.isHidden = true
        return view
    }()
    
    private lazy var statusLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 10, weight: .bold)
        label.textColor = .white
        label.textAlignment = .center
        return label
    }()
    
    private lazy var actionButtonsContainer: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 8
        stackView.distribution = .fillEqually
        stackView.isHidden = true
        return stackView
    }()
    
    private lazy var approveButton: UIButton = {
        let button = UIButton()
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
        button.tintColor = Colors.success
        button.imageView?.contentMode = .scaleAspectFit
        button.addTarget(self, action: #selector(approveTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var rejectButton: UIButton = {
        let button = UIButton()
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        button.tintColor = Colors.danger
        button.imageView?.contentMode = .scaleAspectFit
        button.addTarget(self, action: #selector(rejectTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var chevronImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "chevron.right")
        imageView.tintColor = Colors.lightGray
        imageView.contentMode = .scaleAspectFit
        return imageView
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
        
        contentView.addSubview(containerView)
        
        statusBadge.addSubview(statusLabel)
        actionButtonsContainer.addArrangedSubview(approveButton)
        actionButtonsContainer.addArrangedSubview(rejectButton)
        
        containerView.addViews(
            profileImageView,
            nameLabel,
            emailLabel,
            joinDateLabel,
            statusBadge,
            actionButtonsContainer,
            chevronImageView
        )
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        containerView.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 4,
            paddingLeft: 0,
            paddingRight: 0,
            paddingBottom: 4
        )
        
        profileImageView.anchor(
            left: containerView.leftAnchor,
            centerY: containerView.centerYAnchor,
            paddingLeft: 12,
            width: 50,
            height: 50
        )
        
        nameLabel.anchor(
            top: containerView.topAnchor,
            left: profileImageView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 12
        )
        
        emailLabel.anchor(
            top: nameLabel.bottomAnchor,
            left: profileImageView.rightAnchor,
            paddingTop: 2,
            paddingLeft: 12
        )
        
        joinDateLabel.anchor(
            top: emailLabel.bottomAnchor,
            left: profileImageView.rightAnchor,
            bottom: containerView.bottomAnchor,
            paddingTop: 2,
            paddingLeft: 12,
            paddingBottom: 12
        )
        
        actionButtonsContainer.anchor(
            right: containerView.rightAnchor,
            centerY: containerView.centerYAnchor,
            paddingRight: 12,
            width: 70,
            height: 32
        )
        
        statusBadge.anchor(
            right: chevronImageView.leftAnchor,
            centerY: containerView.centerYAnchor,
            paddingRight: 8,
            width: 72,
            height: 22
        )
        
        statusLabel.anchor(
            top: statusBadge.topAnchor,
            left: statusBadge.leftAnchor,
            right: statusBadge.rightAnchor,
            bottom: statusBadge.bottomAnchor,
            paddingTop: 4,
            paddingLeft: 6,
            paddingRight: 6,
            paddingBottom: 4
        )
        
        chevronImageView.anchor(
            right: containerView.rightAnchor,
            centerY: containerView.centerYAnchor,
            paddingRight: 12,
            width: 12,
            height: 12
        )
        
        nameLabel.rightAnchor.constraint(lessThanOrEqualTo: containerView.rightAnchor, constant: -90).isActive = true
        emailLabel.rightAnchor.constraint(lessThanOrEqualTo: containerView.rightAnchor, constant: -90).isActive = true
        joinDateLabel.rightAnchor.constraint(lessThanOrEqualTo: containerView.rightAnchor, constant: -90).isActive = true
    }
    
    func configure(with participant: ParticipantModel, isPending: Bool = false) {
        currentImageTask?.cancel()
        
        self.participant = participant
        
        nameLabel.text = participant.fullName
        emailLabel.text = participant.email
        
        let isTurkish = Locale.current.languageCode == "tr"
        let selectedLocale = Locale(identifier: isTurkish ? "tr_TR" : "en_US")
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy"
        formatter.locale = selectedLocale
        
        profileImageView.image = UIImage(systemName: "person.circle.fill")
        profileImageView.tintColor = Colors.lightGray
        
        if isPending {
            let requestText = NSLocalizedString("request_prefix", comment: "Request label prefix")
            joinDateLabel.text = "\(requestText) \(formatter.string(from: participant.joinedAt))"
            
            actionButtonsContainer.isHidden = false
            statusBadge.isHidden = true
            chevronImageView.isHidden = true
            
            if actionButtonsContainer.alpha == 0 {
                actionButtonsContainer.alpha = 0
                approveButton.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
                rejectButton.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
                
                UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5) {
                    self.actionButtonsContainer.alpha = 1
                    self.approveButton.transform = .identity
                    self.rejectButton.transform = .identity
                }
            }
        } else {
            let joinedText = NSLocalizedString("joined_prefix", comment: "Joined label prefix")
            joinDateLabel.text = "\(joinedText) \(formatter.string(from: participant.joinedAt))"
            
            actionButtonsContainer.isHidden = true
            actionButtonsContainer.alpha = 0
            statusBadge.isHidden = false
            statusBadge.backgroundColor = Colors.success
            
            statusLabel.text = NSLocalizedString("approved_status", comment: "Approved label")
            chevronImageView.isHidden = false
        }
        
        if !participant.imageUrl.isEmpty, let url = URL(string: participant.imageUrl) {
            loadImage(from: url)
        }
    }
    
    @objc private func approveTapped() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        UIView.animate(withDuration: 0.1, animations: {
            self.approveButton.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
        }) { _ in
            UIView.animate(withDuration: 0.1) {
                self.approveButton.transform = .identity
            }
        }
        
        guard let participant = participant else { return }
        delegate?.didTapApprove(participant: participant)
    }
    
    @objc private func rejectTapped() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        UIView.animate(withDuration: 0.1, animations: {
            self.rejectButton.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
        }) { _ in
            UIView.animate(withDuration: 0.1) {
                self.rejectButton.transform = .identity
            }
        }
        
        guard let participant = participant else { return }
        delegate?.didTapReject(participant: participant)
    }
    
    private func loadImage(from url: URL) {
        currentImageTask = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let self = self,
                  let data = data,
                  let image = UIImage(data: data),
                  error == nil else {
                return
            }
            
            DispatchQueue.main.async {
                if self.participant?.imageUrl == url.absoluteString {
                    self.profileImageView.image = image
                    self.profileImageView.tintColor = nil
                }
            }
        }
        currentImageTask?.resume()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        
        currentImageTask?.cancel()
        currentImageTask = nil
        
        profileImageView.image = UIImage(systemName: "person.circle.fill")
        profileImageView.tintColor = Colors.lightGray
        
        nameLabel.text = nil
        emailLabel.text = nil
        joinDateLabel.text = nil
        
        statusBadge.isHidden = true
        actionButtonsContainer.isHidden = true
        actionButtonsContainer.alpha = 0
        chevronImageView.isHidden = false
        
        approveButton.transform = .identity
        rejectButton.transform = .identity
        
        participant = nil
    }
}
