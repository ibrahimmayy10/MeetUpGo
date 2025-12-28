//
//  CategorySelectionView.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 9.09.2025.
//

import UIKit

protocol CategorySelectionDelegate: AnyObject {
    func didSelectCategory(_ category: String)
}

class CategorySelectionView: UIView {
    weak var delegate: CategorySelectionDelegate?
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let lightGray = UIColor.systemGray5
        static let textSecondary = UIColor.darkGray
    }
    
    lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("category", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        return label
    }()
    
    private lazy var categoryButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("select_category", comment: ""), for: .normal)
        button.setTitleColor(UIColor.placeholderText, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16)
        button.backgroundColor = Colors.lightGray
        button.layer.cornerRadius = 12
        button.layer.borderWidth = 1
        button.layer.borderColor = Colors.lightGray.cgColor
        button.contentHorizontalAlignment = .left
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        button.addTarget(self, action: #selector(categoryButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var chevronImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "chevron.down"))
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.tintColor = Colors.textSecondary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private let categories = [
        ("🎵", NSLocalizedString("music", comment: ""), "music"),
        ("🍕", NSLocalizedString("meal", comment: ""), "meal"),
        ("⚽", NSLocalizedString("sports", comment: ""), "sports"),
        ("🎨", NSLocalizedString("art", comment: ""), "art"),
        ("💼", NSLocalizedString("job", comment: ""), "job"),
        ("🌍", NSLocalizedString("travel", comment: ""), "travel"),
        ("📚", NSLocalizedString("education", comment: ""), "education"),
        ("🎬", NSLocalizedString("entertainment", comment: ""), "entertainment"),
        ("💪", NSLocalizedString("fitness", comment: ""), "fitness"),
        ("🎮", NSLocalizedString("gaming", comment: ""), "gaming")
    ]
    
    private var selectedCategory: String?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(titleLabel)
        addSubview(categoryButton)
        categoryButton.addSubview(chevronImageView)
        
        titleLabel.anchor(top: topAnchor, left: leftAnchor)
        categoryButton.anchor(top: titleLabel.bottomAnchor, left: leftAnchor, right: rightAnchor, bottom: bottomAnchor, paddingTop: 8, height: 44)
        chevronImageView.anchor(right: categoryButton.rightAnchor, centerY: categoryButton.centerYAnchor, paddingRight: 16, width: 16, height: 16)
    }
    
    @objc private func categoryButtonTapped() {
        let alertController = UIAlertController(title: NSLocalizedString("select_category", comment: ""), message: nil, preferredStyle: .actionSheet)
        
        for category in categories {
            let action = UIAlertAction(title: "\(category.0) \(category.1)", style: .default) { _ in
                self.selectedCategory = category.1
                self.categoryButton.setTitle("\(category.0) \(category.1)", for: .normal)
                self.categoryButton.setTitleColor(Colors.primary, for: .normal)
                self.delegate?.didSelectCategory(category.2)
            }
            alertController.addAction(action)
        }
        
        alertController.addAction(UIAlertAction(title: NSLocalizedString("select_category", comment: ""), style: .cancel))
        
        if let viewController = findViewController() {
            viewController.present(alertController, animated: true)
        }
    }
    
    func setSelectedCategory(_ category: String) {
        selectedCategory = category
        
        if let selectedCategoryInfo = categories.first(where: { $0.1 == category }) {
            categoryButton.setTitle("\(selectedCategoryInfo.0) \(selectedCategoryInfo.1)", for: .normal)
            categoryButton.setTitleColor(Colors.primary, for: .normal)
            delegate?.didSelectCategory(category)
        } else {
            categoryButton.setTitle(NSLocalizedString("select_category", comment: ""), for: .normal)
            categoryButton.setTitleColor(UIColor.placeholderText, for: .normal)
        }
        
        categoryButton.setNeedsLayout()
        categoryButton.layoutIfNeeded()
    }
}
