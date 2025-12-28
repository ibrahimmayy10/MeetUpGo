//
//  CustomTextField.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 9.09.2025.
//

import UIKit

class CustomTextField: UITextField {
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let lightGray = UIColor.systemGray5
        static let textSecondary = UIColor.darkGray
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupTextField()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupTextField()
    }
    
    private func setupTextField() {
        translatesAutoresizingMaskIntoConstraints = false
        font = .systemFont(ofSize: 16)
        textColor = Colors.textSecondary
        backgroundColor = Colors.lightGray
        layer.cornerRadius = 12
        layer.borderWidth = 1
        layer.borderColor = Colors.lightGray.cgColor
        
        leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: frame.height))
        leftViewMode = .always
        rightView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: frame.height))
        rightViewMode = .always
    }
    
    override func becomeFirstResponder() -> Bool {
        let result = super.becomeFirstResponder()
        if result {
            layer.borderColor = Colors.primary.cgColor
            layer.borderWidth = 2
        }
        return result
    }
    
    override func resignFirstResponder() -> Bool {
        let result = super.resignFirstResponder()
        if result {
            layer.borderColor = Colors.lightGray.cgColor
            layer.borderWidth = 1
        }
        return result
    }
}
