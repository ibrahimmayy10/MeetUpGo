//
//  EditProfileImageTableViewCell.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 26.10.2025.
//

import UIKit

protocol EditProfileImageTableViewCellProtocol: AnyObject {
    func changeImageButtonTapped()
}

class EditProfileImageTableViewCell: UITableViewCell {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let lightGray = UIColor.systemGray5
    }
    
    weak var delegate: EditProfileImageTableViewCellProtocol?
    
    private lazy var profileImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.layer.cornerRadius = 30
        imageView.clipsToBounds = true
        imageView.backgroundColor = Colors.lightGray
        imageView.contentMode = .scaleAspectFill
        imageView.isUserInteractionEnabled = true
        return imageView
    }()
    
    private lazy var changeImageButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("change_image_button_text", comment: ""), for: .normal)
        button.setTitleColor(Colors.primary, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        button.addTarget(self, action: #selector(changeImageButtonTapped), for: .touchUpInside)
        return button
    }()

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupConstraints()
    }
        
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupConstraints() {
        contentView.addViews(profileImageView, changeImageButton)
        contentView.backgroundColor = Colors.secondary
        selectionStyle = .none
        
        profileImageView.anchor(
            top: contentView.topAnchor,
            centerX: contentView.centerXAnchor,
            paddingTop: 16,
            width: 60,
            height: 60
        )
        
        changeImageButton.anchor(
            top: profileImageView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 8,
            paddingLeft: 16,
            paddingRight: 16,
            paddingBottom: 16
        )
    }
    
    func configure(with image: UIImage?) {
        profileImageView.image = image
    }
    
    @objc private func changeImageButtonTapped() {
        delegate?.changeImageButtonTapped()
    }

}
