//
//  EmailVerificationViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 7.11.2025.
//

import UIKit

class EmailVerificationViewController: UIViewController {
    
    private enum Constants {
        static let cornerRadius: CGFloat = 16
        static let buttonHeight: CGFloat = 50
        static let codeLength: Int = 6
        static let horizontalPadding: CGFloat = 20
        static let stackViewSpacing: CGFloat = 16
        static let shadowRadius: CGFloat = 10
        static let shadowOpacity: Float = 0.3
        static let resendCooldown: TimeInterval = 60
        static let checkInterval: TimeInterval = 2.0
    }
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let success = UIColor.systemGreen
        static let error = UIColor.systemRed
    }
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = true
        scrollView.showsVerticalScrollIndicator = false
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = true
        return view
    }()
    
    private lazy var iconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "envelope.circle.fill")
        imageView.tintColor = Colors.primary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("verify_email_title", comment: "")
        label.font = .systemFont(ofSize: 28, weight: .bold)
        label.textColor = Colors.primary
        label.textAlignment = .center
        return label
    }()
    
    private lazy var messageLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 16, weight: .regular)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var cardView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = .white
        view.layer.cornerRadius = Constants.cornerRadius
        view.layer.shadowColor = Colors.primary.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 4)
        view.layer.shadowRadius = Constants.shadowRadius
        view.layer.shadowOpacity = 0.2
        return view
    }()
    
    private lazy var statusLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("check_email", comment: "")
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var verifyButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = Colors.primary
        button.layer.cornerRadius = 25
        button.setTitle(NSLocalizedString("check_verification", value: "I've Verified My Email", comment: ""), for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        button.setTitleColor(Colors.secondary, for: .normal)
        button.layer.shadowColor = Colors.primary.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 4)
        button.layer.shadowRadius = Constants.shadowRadius
        button.layer.shadowOpacity = Constants.shadowOpacity
        button.addTarget(self, action: #selector(verifyButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var resendButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("resend_email", value: "Resend Verification Email", comment: ""), for: .normal)
        button.setTitleColor(Colors.primary, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        button.addTarget(self, action: #selector(resendButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = .white
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    private lazy var changeEmailButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("change_email", value: "Change Email Address", comment: ""), for: .normal)
        button.setTitleColor(Colors.textSecondary, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .regular)
        button.addTarget(self, action: #selector(changeEmailTapped), for: .touchUpInside)
        return button
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        
    }
    
    @objc private func resendButtonTapped() {
        
    }
    
    @objc private func changeEmailTapped() {
        
    }
    
    @objc private func verifyButtonTapped() {
        
    }
    
}

extension EmailVerificationViewController {
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        contentView.addViews(iconImageView, titleLabel, messageLabel, cardView, verifyButton, resendButton, changeEmailButton)
        
        cardView.addSubview(statusLabel)
        verifyButton.addSubview(activityIndicator)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        scrollView.anchor(
            top: view.safeAreaLayoutGuide.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.safeAreaLayoutGuide.bottomAnchor
        )
        
        contentView.anchor(
            top: scrollView.topAnchor,
            left: scrollView.leftAnchor,
            right: scrollView.rightAnchor,
            bottom: scrollView.bottomAnchor,
            width: view.bounds.size.width
        )
        
        iconImageView.anchor(
            top: contentView.topAnchor,
            centerX: contentView.centerXAnchor,
            paddingTop: 40,
            width: 80,
            height: 80
        )
        
        titleLabel.anchor(
            top: iconImageView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 24,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        messageLabel.anchor(
            top: titleLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 12,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        cardView.anchor(
            top: messageLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 30,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        statusLabel.anchor(
            top: cardView.topAnchor,
            left: cardView.leftAnchor,
            right: cardView.rightAnchor,
            bottom: cardView.bottomAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 20
        )
        
        verifyButton.anchor(
            top: cardView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 30,
            paddingLeft: 40,
            paddingRight: 40,
            height: 50
        )
        
        activityIndicator.anchor(
            centerX: verifyButton.centerXAnchor,
            centerY: verifyButton.centerYAnchor
        )
        
        resendButton.anchor(
            top: verifyButton.bottomAnchor,
            centerX: contentView.centerXAnchor,
            paddingTop: 20
        )
        
        changeEmailButton.anchor(
            top: resendButton.bottomAnchor,
            centerX: contentView.centerXAnchor,
            paddingTop: 12
        )
        
        changeEmailButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -30).isActive = true
    }
}
