//
//  CategoryCollectionViewCell.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 8.09.2025.
//

import UIKit

class CategoryCollectionViewCell: UICollectionViewCell {
    private lazy var emojiLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 24)
        label.textAlignment = .center
        return label
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textAlignment = .center
        label.textColor = .white
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupCell()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupCell() {
        layer.cornerRadius = 12
        
        addSubview(emojiLabel)
        addSubview(titleLabel)
        
        emojiLabel.anchor(top: topAnchor, centerX: centerXAnchor, paddingTop: 12)
        titleLabel.anchor(top: emojiLabel.bottomAnchor, centerX: centerXAnchor, paddingTop: 4)
        titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 4).isActive = true
        titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -4).isActive = true
    }
    
    func configure(emoji: String, title: String, color: UIColor) {
        emojiLabel.text = emoji
        titleLabel.text = title
        backgroundColor = color
    }
}
