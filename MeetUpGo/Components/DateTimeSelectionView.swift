//
//  DateTimeSelectionView.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 9.09.2025.
//

import UIKit

protocol DateTimeSelectionDelegate: AnyObject {
    func didSelectDate(_ date: Date)
    func didSelectTime(_ time: Date)
}

final class DateTimeSelectionView: UIView {
    
    weak var delegate: DateTimeSelectionDelegate?
    private var selectedDate: Date?
    private var selectedTime: Date?
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let lightGray = UIColor.systemGray5
        static let textSecondary = UIColor.darkGray
    }
    
    private enum PickerType {
        case date, time
    }
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("date_time_label", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        return label
    }()
    
    private lazy var dateButton = makeSelectionButton(
        title: NSLocalizedString("select_date", comment: ""),
        icon: "calendar",
        action: #selector(dateButtonTapped)
    )
    
    private lazy var timeButton = makeSelectionButton(
        title: NSLocalizedString("select_time", comment: ""),
        icon: "clock",
        action: #selector(timeButtonTapped)
    )
    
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
        
        let stackView = UIStackView(arrangedSubviews: [dateButton, timeButton])
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.distribution = .fillEqually
        
        addSubview(stackView)
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            
            stackView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stackView.heightAnchor.constraint(equalToConstant: 44)
        ])
    }
    
    private func makeSelectionButton(title: String, icon: String, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(title, for: .normal)
        button.setTitleColor(.placeholderText, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16)
        button.backgroundColor = Colors.lightGray
        button.layer.cornerRadius = 12
        button.layer.borderWidth = 1
        button.layer.borderColor = Colors.lightGray.cgColor
        button.contentHorizontalAlignment = .left
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 40)
        button.addTarget(self, action: action, for: .touchUpInside)
        
        let iconView = UIImageView(image: UIImage(systemName: icon))
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.tintColor = Colors.textSecondary
        iconView.contentMode = .scaleAspectFit
        button.addSubview(iconView)
        
        NSLayoutConstraint.activate([
            iconView.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -16),
            iconView.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 16),
            iconView.heightAnchor.constraint(equalToConstant: 16)
        ])
        
        return button
    }
    
    @objc private func dateButtonTapped() {
        presentPicker(type: .date)
    }
    
    @objc private func timeButtonTapped() {
        presentPicker(type: .time)
    }
    
    private func presentPicker(type: PickerType) {
        guard let viewController = findViewController() else { return }
        
        let picker = UIDatePicker()
        picker.translatesAutoresizingMaskIntoConstraints = false
        picker.locale = Locale.current
        picker.preferredDatePickerStyle = .wheels
        picker.datePickerMode = (type == .date) ? .date : .time
        if type == .date { picker.minimumDate = Date() }
        
        let pickerVC = UIViewController()
        pickerVC.view.backgroundColor = .systemBackground
        
        let toolbar = UIToolbar()
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        let cancelButton = UIBarButtonItem(title: NSLocalizedString("cancel_button", comment: "Cancel"), style: .plain, target: self, action: #selector(dismissPicker))
        let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let doneButton = UIBarButtonItem(title: NSLocalizedString("select", comment: "Select"), style: .done, target: nil, action: nil)
        
        doneButton.action = (type == .date) ? #selector(datePickerDone(_:)) : #selector(timePickerDone(_:))
        doneButton.target = self
        
        toolbar.items = [cancelButton, flexSpace, doneButton]
        
        pickerVC.view.addSubview(toolbar)
        pickerVC.view.addSubview(picker)
        
        NSLayoutConstraint.activate([
            toolbar.topAnchor.constraint(equalTo: pickerVC.view.safeAreaLayoutGuide.topAnchor),
            toolbar.leadingAnchor.constraint(equalTo: pickerVC.view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: pickerVC.view.trailingAnchor),
            toolbar.heightAnchor.constraint(equalToConstant: 44),
            
            picker.topAnchor.constraint(equalTo: toolbar.bottomAnchor, constant: 20),
            picker.leadingAnchor.constraint(equalTo: pickerVC.view.leadingAnchor, constant: 20),
            picker.trailingAnchor.constraint(equalTo: pickerVC.view.trailingAnchor, constant: -20),
            picker.bottomAnchor.constraint(lessThanOrEqualTo: pickerVC.view.safeAreaLayoutGuide.bottomAnchor, constant: -20)
        ])
        
        pickerVC.view.tag = (type == .date) ? 1001 : 2001
        picker.tag = (type == .date) ? 1002 : 2002
        
        let nav = UINavigationController(rootViewController: pickerVC)
        nav.navigationBar.isHidden = true
        
        if let sheet = nav.sheetPresentationController {
            sheet.detents = [.medium()]
            sheet.prefersGrabberVisible = true
        }
        
        viewController.present(nav, animated: true)
    }
    
    @objc private func dismissPicker() {
        findViewController()?.presentedViewController?.dismiss(animated: true)
    }
    
    @objc private func datePickerDone(_ sender: UIBarButtonItem) {
        guard let picker = findPicker(withTag: 1002) else { return }
        selectedDate = picker.date
        dateButton.setTitle(format(date: picker.date), for: .normal)
        dateButton.setTitleColor(Colors.primary, for: .normal)
        delegate?.didSelectDate(picker.date)
        dismissPicker()
    }
    
    @objc private func timePickerDone(_ sender: UIBarButtonItem) {
        guard let picker = findPicker(withTag: 2002) else { return }
        selectedTime = picker.date
        timeButton.setTitle(format(time: picker.date), for: .normal)
        timeButton.setTitleColor(Colors.primary, for: .normal)
        delegate?.didSelectTime(picker.date)
        dismissPicker()
    }
    
    private func findPicker(withTag tag: Int) -> UIDatePicker? {
        guard let nav = findViewController()?.presentedViewController as? UINavigationController,
              let pickerVC = nav.viewControllers.first else { return nil }
        return pickerVC.view.subviews.first(where: { $0.tag == tag }) as? UIDatePicker
    }
    
    private func format(date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale.current
        return formatter.string(from: date)
    }
    
    private func format(time: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.locale = Locale.current
        return formatter.string(from: time)
    }
    
    func setSelectedDate(_ date: Date) {
        selectedDate = date
        dateButton.setTitle(format(date: date), for: .normal)
        dateButton.setTitleColor(Colors.primary, for: .normal)
    }
    
    func setSelectedTime(_ time: Date) {
        selectedTime = time
        timeButton.setTitle(format(time: time), for: .normal)
        timeButton.setTitleColor(Colors.primary, for: .normal)
    }
}
