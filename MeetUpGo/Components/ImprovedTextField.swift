//
//  ImprovedTextField.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 1.09.2025.
//

import UIKit

class ImprovedTextField: UIView {
    let containerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        view.layer.cornerRadius = 12
        view.layer.borderWidth = 1
        view.layer.borderColor = UIColor.lightGray.cgColor
        return view
    }()
    
    private let iconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        return imageView
    }()
    
    let textField: UITextField = {
        let textField = UITextField()
        textField.translatesAutoresizingMaskIntoConstraints = false
        textField.backgroundColor = .clear
        textField.textColor = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        textField.font = UIFont.systemFont(ofSize: 16)
        textField.returnKeyType = .next
        return textField
    }()
    
    private let secureButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "eye.slash.fill"), for: .normal)
        button.tintColor = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        button.isHidden = true
        return button
    }()
    
    var text: String? {
        get { return textField.text }
        set { textField.text = newValue }
    }
    
    var isSecureTextEntry: Bool {
        get { return textField.isSecureTextEntry }
        set { textField.isSecureTextEntry = newValue }
    }
    
    var delegate: UITextFieldDelegate? {
        get { return textField.delegate }
        set { textField.delegate = newValue }
    }
    
    var autocapitalizationType: UITextAutocapitalizationType {
        get { return textField.autocapitalizationType }
        set { textField.autocapitalizationType = newValue }
    }
    
    var autocorrectionType: UITextAutocorrectionType {
        get { return textField.autocorrectionType }
        set { textField.autocorrectionType = newValue }
    }
    
    override var isFirstResponder: Bool {
        return textField.isFirstResponder
    }
    
    init(iconName: String, placeHolder: String, secureText: Bool, textType: UIKeyboardType, maxLength: Int = 30) {
        super.init(frame: .zero)
        
        setupUI(iconName: iconName, placeHolder: placeHolder, secureText: secureText, textType: textType)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI(iconName: String, placeHolder: String, secureText: Bool, textType: UIKeyboardType) {
        translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(containerView)
        containerView.addSubview(iconImageView)
        containerView.addSubview(textField)
        
        iconImageView.image = UIImage(systemName: iconName)
        textField.placeholder = placeHolder
        textField.isSecureTextEntry = secureText
        textField.keyboardType = textType
        
        textField.attributedPlaceholder = NSAttributedString(
            string: placeHolder,
            attributes: [
                .foregroundColor: UIColor.gray,
                .font: UIFont.systemFont(ofSize: 16)
            ]
        )
        
        if secureText {
            containerView.addSubview(secureButton)
            secureButton.isHidden = false
            secureButton.addTarget(self, action: #selector(toggleSecureText), for: .touchUpInside)
            
            secureButton.anchor(right: containerView.rightAnchor, centerY: containerView.centerYAnchor, paddingRight: 12, width: 24, height: 22)
        }
        
        containerView.anchor(top: topAnchor, left: leftAnchor, right: rightAnchor, bottom: bottomAnchor)
        iconImageView.anchor(left: containerView.leftAnchor, centerY: containerView.centerYAnchor, paddingLeft: 12, width: 22, height: 22)
        textField.anchor(top: containerView.topAnchor, left: iconImageView.rightAnchor, right: secureText ? secureButton.leftAnchor : containerView.rightAnchor, bottom: containerView.bottomAnchor, paddingLeft: 12, paddingRight: 12)
        
        textField.addTarget(self, action: #selector(textFieldDidBeginEditing), for: .editingDidBegin)
        textField.addTarget(self, action: #selector(textFieldDidEndEditing), for: .editingDidEnd)
    }
    
    override func becomeFirstResponder() -> Bool {
        return textField.becomeFirstResponder()
    }
    
    @objc private func toggleSecureText() {
        textField.isSecureTextEntry.toggle()
        
        if textField.isSecureTextEntry {
            secureButton.setImage(UIImage(systemName: "eye.slash.fill"), for: .normal)
        } else {
            secureButton.setImage(UIImage(systemName: "eye.fill"), for: .normal)
        }
    }
    
    @objc private func textFieldDidBeginEditing() {
        UIView.animate(withDuration: 0.3) {
            self.containerView.layer.borderColor = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1).cgColor
            self.containerView.layer.borderWidth = 2
        }
    }
    
    @objc private func textFieldDidEndEditing() {
        UIView.animate(withDuration: 0.3) {
            self.containerView.layer.borderColor = UIColor.darkGray.cgColor
            self.containerView.layer.borderWidth = 1
        }
    }
}
