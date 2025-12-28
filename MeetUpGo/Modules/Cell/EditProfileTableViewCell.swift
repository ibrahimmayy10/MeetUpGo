//
//  EditProfileTableViewCell.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 23.10.2025.
//

import UIKit

protocol EditProfileTableViewCellProtocol: AnyObject {
    func textFieldDidChange(_ cell: EditProfileTableViewCell, text: String)
    func textFieldDidBeginEditing(_ cell: EditProfileTableViewCell)
    func textFieldDidEndEditing(_ cell: EditProfileTableViewCell)
}

class EditProfileTableViewCell: UITableViewCell, UITextFieldDelegate {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
    }
    
    weak var delegate: EditProfileTableViewCellProtocol?
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        label.textColor = Colors.primary
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    lazy var textField: UITextField = {
        let tf = UITextField()
        tf.font = UIFont.systemFont(ofSize: 15)
        tf.textColor = Colors.primary
        tf.translatesAutoresizingMaskIntoConstraints = false
        tf.returnKeyType = .done
        return tf
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupConstraints()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupConstraints() {
        contentView.addViews(titleLabel, textField)
        contentView.backgroundColor = Colors.secondary
        selectionStyle = .none
        
        textField.delegate = self
        textField.addTarget(self, action: #selector(textFieldDidChangeValue), for: .editingChanged)
        
        titleLabel.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            bottom: contentView.bottomAnchor,
            paddingLeft: 16,
            width: 96
        )
        
        textField.anchor(
            top: contentView.topAnchor,
            left: titleLabel.rightAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingLeft: 8,
            paddingRight: 16
        )
    }
    
    func configure(title: String, value: String) {
        titleLabel.text = title
        textField.text = value
    }
        
    @objc private func textFieldDidChangeValue() {
        delegate?.textFieldDidChange(self, text: textField.text ?? "")
    }
    
    func textFieldDidBeginEditing(_ textField: UITextField) {
        delegate?.textFieldDidBeginEditing(self)
    }
    
    func textFieldDidEndEditing(_ textField: UITextField) {
        delegate?.textFieldDidEndEditing(self)
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
