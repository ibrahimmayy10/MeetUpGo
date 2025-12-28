//
//  CreateEventViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 8.09.2025.
//

import UIKit
import CoreLocation
import MapKit

protocol CreateEventViewControllerProtocol: AnyObject {
    func createEventDidSucceed()
    func createEventDidFail(with error: CreateEventError)
    func updateEventDidSucceed()
}

class CreateEventViewController: UIViewController {
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.keyboardDismissMode = .onDrag
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var headerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowRadius = 8
        view.layer.shadowOpacity = 0.1
        return view
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("create_event_title", comment: "")
        label.font = .systemFont(ofSize: 24, weight: .bold)
        label.textColor = Colors.primary
        return label
    }()
    
    private lazy var subtitleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("create_event_subtitle", comment: "")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = Colors.textSecondary
        return label
    }()
    
    private lazy var formContainerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.white
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowRadius = 8
        view.layer.shadowOpacity = 0.1
        return view
    }()
    
    private lazy var eventTitleTextField: CustomTextField = {
        let textField = CustomTextField()
        textField.placeholder = NSLocalizedString("event_title_placeholder", comment: "")
        textField.returnKeyType = .next
        textField.delegate = self
        return textField
    }()
    
    private lazy var eventDescriptionTextView: UITextView = {
        let textView = UITextView()
        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.font = .systemFont(ofSize: 16)
        textView.textColor = Colors.textSecondary
        textView.backgroundColor = Colors.lightGray
        textView.layer.cornerRadius = 12
        textView.layer.borderWidth = 1
        textView.layer.borderColor = Colors.lightGray.cgColor
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        textView.delegate = self
        return textView
    }()
    
    private lazy var descriptionPlaceholderLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("event_description_placeholder", comment: "")
        label.font = .systemFont(ofSize: 16)
        label.textColor = UIColor.placeholderText
        label.isUserInteractionEnabled = false
        return label
    }()
    
    private lazy var organizerTextField: CustomTextField = {
        let textField = CustomTextField()
        textField.placeholder = NSLocalizedString("organizer_name_placeholder", comment: "")
        textField.returnKeyType = .next
        textField.delegate = self
        return textField
    }()

    private lazy var contactPhoneNumberTextField: CustomTextField = {
        let textField = CustomTextField()
        textField.placeholder = NSLocalizedString("contact_number_placeholder", comment: "")
        textField.keyboardType = .decimalPad
        textField.returnKeyType = .next
        textField.delegate = self
        return textField
    }()
    
    private lazy var paidEventContainer: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.lightGray
        view.layer.cornerRadius = 12
        return view
    }()
    
    private lazy var paidEventLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("paid_event_label", comment: "")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        return label
    }()
    
    private lazy var paidEventSwitch: UISwitch = {
        let switchControl = UISwitch()
        switchControl.translatesAutoresizingMaskIntoConstraints = false
        switchControl.onTintColor = Colors.primary
        switchControl.addTarget(self, action: #selector(paidEventSwitchChanged), for: .valueChanged)
        return switchControl
    }()
    
    private lazy var priceTextField: CustomTextField = {
        let textField = CustomTextField()
        textField.placeholder = NSLocalizedString("event_price_placeholder", comment: "")
        textField.keyboardType = .decimalPad
        textField.returnKeyType = .next
        textField.delegate = self
        textField.isHidden = true
        return textField
    }()
    
    private lazy var categorySelectionView: CategorySelectionView = {
        let view = CategorySelectionView()
        view.delegate = self
        return view
    }()
    
    private lazy var dateTimeSelectionView: DateTimeSelectionView = {
        let view = DateTimeSelectionView()
        view.delegate = self
        return view
    }()
    
    private lazy var locationTextField: UITextField = {
        let textField = CustomTextField()
        textField.placeholder = NSLocalizedString("select_location_placeholder", comment: "")
        textField.returnKeyType = .next
        textField.delegate = self
        textField.isUserInteractionEnabled = true
        
        let mapIcon = UIImageView(image: UIImage(systemName: "map"))
        mapIcon.tintColor = Colors.primary
        mapIcon.contentMode = .scaleAspectFit
        mapIcon.translatesAutoresizingMaskIntoConstraints = false
        
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(mapIcon)
        
        NSLayoutConstraint.activate([
            mapIcon.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            mapIcon.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -8),
            mapIcon.widthAnchor.constraint(equalToConstant: 20),
            mapIcon.heightAnchor.constraint(equalToConstant: 20),
            
            container.widthAnchor.constraint(equalToConstant: 36),
            container.heightAnchor.constraint(equalToConstant: 24)
        ])
        
        textField.rightView = container
        textField.rightViewMode = .always
        
        return textField
    }()
    
    private lazy var participantLimitTextField: CustomTextField = {
        let textField = CustomTextField()
        textField.placeholder = NSLocalizedString("participant_limit_placeholder", comment: "")
        textField.keyboardType = .numberPad
        textField.returnKeyType = .done
        textField.delegate = self
        return textField
    }()
    
    private lazy var imageSelectionButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("add_event_photo_button", comment: ""), for: .normal)
        button.setTitleColor(Colors.primary, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        button.backgroundColor = Colors.lightGray
        button.layer.cornerRadius = 12
        button.layer.borderWidth = 2
        button.layer.borderColor = Colors.lightGray.cgColor
        button.layer.style = .none
        button.addTarget(self, action: #selector(imageSelectionTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var selectedImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 12
        imageView.isHidden = true
        return imageView
    }()
    
    private lazy var removeImageButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        button.tintColor = Colors.error
        button.backgroundColor = Colors.white
        button.layer.cornerRadius = 15
        button.isHidden = true
        button.addTarget(self, action: #selector(removeImageTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var createButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("create_event_button", comment: ""), for: .normal)
        button.backgroundColor = Colors.primary
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        button.layer.cornerRadius = 14
        button.addTarget(self, action: #selector(createButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private lazy var activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = .white
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    private var selectedCategory: String?
    private var selectedDate: Date?
    private var selectedTime: Date?
    private var selectedImage: UIImage?
    
    private var selectedLocation: CLLocationCoordinate2D?
    private var selectedAddress: String = ""
    private var selectedPlaceName: String?
    
    private var priceTextFieldHeightConstraint: NSLayoutConstraint?
    private var priceTextFieldTopConstraint: NSLayoutConstraint?
    
    private let viewModel: CreateEventViewModelProtocol
    weak var delegate: CreateEventViewControllerProtocol?
    
    var event: EventModel?
    
    init(viewModel: CreateEventViewModelProtocol = CreateEventViewModel()) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        self.viewModel = CreateEventViewModel()
        super.init(coder: coder)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        setupKeyboardObservers()
        setupTapGesture()
        setupLocationTextField()
        setEventInfo()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        navigationController?.setNavigationBarHidden(false, animated: animated)
        setupNavigation()
        
    }
    
    private func setupLocationTextField() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(locationTextFieldTapped))
        locationTextField.addGestureRecognizer(tapGesture)
        locationTextField.isUserInteractionEnabled = true
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

extension CreateEventViewController {
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        contentView.addViews(
            headerView,
            formContainerView,
            createButton,
            activityIndicator
        )
        
        headerView.addViews(
            titleLabel,
            subtitleLabel
        )
        
        formContainerView.addViews(
            eventTitleTextField,
            eventDescriptionTextView,
            organizerTextField,
            contactPhoneNumberTextField,
            paidEventContainer,
            priceTextField,
            categorySelectionView,
            dateTimeSelectionView,
            locationTextField,
            participantLimitTextField,
            imageSelectionButton,
            selectedImageView,
            removeImageButton
        )
        
        eventDescriptionTextView.addSubview(descriptionPlaceholderLabel)
        paidEventContainer.addViews(
            paidEventLabel,
            paidEventSwitch
        )
                
        setupConstraints()
        setupNavigation()
    }
    
    private func setupNavigation() {
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.tintColor = Colors.primary
        
        navigationItem.title = NSLocalizedString("new_event_title", comment: "")
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "chevron.left"),
            style: .plain,
            target: self,
            action: #selector(backButtonTapped)
        )
    }

    private func setupConstraints() {
        scrollView.anchor(
            top: view.safeAreaLayoutGuide.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.bottomAnchor
        )
        
        contentView.anchor(
            top: scrollView.topAnchor,
            left: scrollView.leftAnchor,
            right: scrollView.rightAnchor,
            bottom: scrollView.bottomAnchor
        )
        contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor).isActive = true
        
        headerView.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 100
        )
        
        titleLabel.anchor(
            top: headerView.topAnchor,
            left: headerView.leftAnchor,
            paddingTop: 20,
            paddingLeft: 12
        )
        
        subtitleLabel.anchor(
            top: titleLabel.bottomAnchor,
            left: titleLabel.leftAnchor,
            paddingTop: 4
        )
        
        formContainerView.anchor(
            top: headerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        eventTitleTextField.anchor(
            top: formContainerView.topAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            height: 50
        )
        
        eventDescriptionTextView.anchor(
            top: eventTitleTextField.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 100
        )
        
        descriptionPlaceholderLabel.anchor(
            top: eventDescriptionTextView.topAnchor,
            left: eventDescriptionTextView.leftAnchor,
            paddingTop: 16,
            paddingLeft: 16
        )
        
        organizerTextField.anchor(
            top: eventDescriptionTextView.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 50
        )
        
        contactPhoneNumberTextField.anchor(
            top: organizerTextField.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 50
        )
        
        paidEventContainer.anchor(
            top: contactPhoneNumberTextField.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 56
        )
        
        paidEventLabel.anchor(
            left: paidEventContainer.leftAnchor,
            centerY: paidEventContainer.centerYAnchor,
            paddingLeft: 16
        )
        
        paidEventSwitch.anchor(
            right: paidEventContainer.rightAnchor,
            centerY: paidEventContainer.centerYAnchor,
            paddingRight: 16
        )
        
        priceTextFieldTopConstraint = priceTextField.topAnchor.constraint(equalTo: paidEventContainer.bottomAnchor, constant: 16)
        priceTextFieldTopConstraint?.isActive = true
        priceTextField.anchor(left: formContainerView.leftAnchor, right: formContainerView.rightAnchor, paddingLeft: 20, paddingRight: 20)
        priceTextFieldHeightConstraint = priceTextField.heightAnchor.constraint(equalToConstant: 0)
        priceTextFieldHeightConstraint?.isActive = true
        
        categorySelectionView.anchor(
            top: priceTextField.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 70
        )
        
        dateTimeSelectionView.anchor(
            top: categorySelectionView.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 100
        )
        
        locationTextField.anchor(
            top: dateTimeSelectionView.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 50
        )
        
        participantLimitTextField.anchor(
            top: locationTextField.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 50
        )
        
        imageSelectionButton.anchor(
            top: participantLimitTextField.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            height: 120
        )
        
        selectedImageView.anchor(
            top: participantLimitTextField.bottomAnchor,
            left: formContainerView.leftAnchor,
            right: formContainerView.rightAnchor,
            bottom: formContainerView.bottomAnchor,
            paddingTop: 16,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 20,
            height: 120
        )
        
        removeImageButton.anchor(
            top: selectedImageView.topAnchor,
            right: selectedImageView.rightAnchor,
            paddingTop: 8,
            paddingRight: 8,
            width: 30,
            height: 30
        )
        
        createButton.anchor(
            top: formContainerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 30,
            height: 56
        )
        
        activityIndicator.anchor(
            centerX: createButton.centerXAnchor,
            centerY: createButton.centerYAnchor
        )
        
        if selectedImage == nil {
            imageSelectionButton.bottomAnchor.constraint(equalTo: formContainerView.bottomAnchor, constant: -20).isActive = true
        }
    }
    
    private func setupKeyboardObservers() {
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide), name: UIResponder.keyboardWillHideNotification, object: nil)
    }
    
    private func setupTapGesture() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }
}

extension CreateEventViewController {
    @objc private func locationTextFieldTapped() {
        presentLocationPicker()
    }
    
    private func presentLocationPicker() {
        let locationPicker = LocationPickerViewController()
        locationPicker.delegate = self
        
        let navigationController = UINavigationController(rootViewController: locationPicker)
        navigationController.modalPresentationStyle = .pageSheet
        
        if #available(iOS 15.0, *) {
            if let sheet = navigationController.sheetPresentationController {
                sheet.detents = [.medium(), .large()]
                sheet.prefersGrabberVisible = true
            }
        }
        
        present(navigationController, animated: true)
    }
    
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func paidEventSwitchChanged(_ sender: UISwitch) {
        UIView.animate(withDuration: 0.3) {
            if sender.isOn {
                self.priceTextField.isHidden = false
                self.priceTextFieldHeightConstraint?.constant = 50
                self.priceTextFieldTopConstraint?.constant = 16
            } else {
                self.priceTextField.isHidden = true
                self.priceTextFieldHeightConstraint?.constant = 0
                self.priceTextFieldTopConstraint?.constant = 0
                self.priceTextField.text = ""
            }
            self.view.layoutIfNeeded()
        }
    }
    
    @objc private func imageSelectionTapped() {
        let alertController = UIAlertController(
            title: NSLocalizedString("select_photo_title", comment: "Select photo title"),
            message: NSLocalizedString("select_photo_message", comment: "Select photo message"),
            preferredStyle: .actionSheet
        )
        
        alertController.addAction(UIAlertAction(
            title: NSLocalizedString("camera_option", comment: "Camera option"),
            style: .default
        ) { _ in
            self.presentImagePicker(sourceType: .camera)
        })
        
        alertController.addAction(UIAlertAction(
            title: NSLocalizedString("photo_library_option", comment: "Photo library option"),
            style: .default
        ) { _ in
            self.presentImagePicker(sourceType: .photoLibrary)
        })
        
        alertController.addAction(UIAlertAction(
            title: NSLocalizedString("cancel_button", comment: "Cancel button"),
            style: .cancel
        ))
        
        present(alertController, animated: true)
    }
    
    @objc private func removeImageTapped() {
        selectedImage = nil
        selectedImageView.image = nil
        selectedImageView.isHidden = true
        removeImageButton.isHidden = true
        imageSelectionButton.isHidden = false
        
        setupConstraints()
    }
    
    @objc private func createButtonTapped() {
        guard let eventInfo = validateForm() else {
            showAlert(
                title: NSLocalizedString("error_title", comment: "Error title"),
                message: NSLocalizedString("fill_all_fields", comment: "Fill all fields message")
            )
            return
        }
        
        setLoadingState(true)
        
        if let existingEvent = event {
            viewModel.updateEvent(
                eventID: existingEvent.eventID,
                eventName: eventInfo.eventName,
                eventDescription: eventInfo.eventDescription,
                eventCategory: eventInfo.eventCategory,
                eventDate: eventInfo.eventDate,
                eventTime: eventInfo.eventTime,
                location: eventInfo.location,
                address: eventInfo.address,
                placeName: eventInfo.placeName,
                organizerName: eventInfo.organizerName,
                phoneNumber: eventInfo.phoneNumber,
                isPaid: eventInfo.isPaid,
                price: eventInfo.price ?? 0,
                participantLimit: eventInfo.participantLimit,
                participants: existingEvent.participants ?? [],
                image: eventInfo.image,
                currentImageUrl: existingEvent.imageUrl
            ) { [weak self] result in
                DispatchQueue.main.async {
                    self?.setLoadingState(false)
                    self?.handleUpdateEventResult(result)
                }
            }
        } else {
            viewModel.createEvent(
                eventName: eventInfo.eventName,
                eventDescription: eventInfo.eventDescription,
                eventCategory: eventInfo.eventCategory,
                eventDate: eventInfo.eventDate,
                eventTime: eventInfo.eventTime,
                location: eventInfo.location,
                address: eventInfo.address,
                placeName: eventInfo.placeName,
                organizerName: eventInfo.organizerName,
                phoneNumber: eventInfo.phoneNumber,
                isPaid: eventInfo.isPaid,
                price: eventInfo.price ?? 0,
                participantLimit: eventInfo.participantLimit,
                participants: [],
                image: eventInfo.image
            ) { [weak self] result in
                DispatchQueue.main.async {
                    self?.setLoadingState(false)
                    self?.handleCreateEventResult(result)
                }
            }
        }
    }
    
    private func handleUpdateEventResult(_ result: Result<Void, CreateEventError>) {
        switch result {
        case .success:
            showSuccessAlert()
        case .failure(let error):
            delegate?.createEventDidFail(with: error)
            showAlert(
                title: NSLocalizedString("error_title", value: "Hata", comment: "Error title"),
                message: error.localizedDescription
            )
        }
    }
    
    private func showSuccessAlert() {
        let alert = UIAlertController(
            title: NSLocalizedString("success_title", comment: ""),
            message: NSLocalizedString("event_updated_message", comment: ""),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("ok_button", comment: ""), style: .default) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        
        present(alert, animated: true)
    }

    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardSize = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
        
        let contentInsets = UIEdgeInsets(top: 0, left: 0, bottom: keyboardSize.height, right: 0)
        scrollView.contentInset = contentInsets
        scrollView.scrollIndicatorInsets = contentInsets
    }
    
    @objc private func keyboardWillHide(notification: NSNotification) {
        scrollView.contentInset = .zero
        scrollView.scrollIndicatorInsets = .zero
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
}

extension CreateEventViewController {
    private func presentImagePicker(sourceType: UIImagePickerController.SourceType) {
        guard UIImagePickerController.isSourceTypeAvailable(sourceType) else { return }
        
        let imagePickerController = UIImagePickerController()
        imagePickerController.delegate = self
        imagePickerController.sourceType = sourceType
        imagePickerController.allowsEditing = true
        
        present(imagePickerController, animated: true)
    }
    
    private func validateForm() -> (eventName: String, eventDescription: String, organizerName: String, phoneNumber: String, isPaid: Bool, price: Double?, eventCategory: String, eventDate: Date, eventTime: Date, location: CLLocationCoordinate2D, address: String, placeName: String, participantLimit: Int, image: UIImage)? {
        
        guard let eventName = eventTitleTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !eventName.isEmpty,
              let eventDescription = eventDescriptionTextView.text?.trimmingCharacters(in: .whitespacesAndNewlines), !eventDescription.isEmpty,
              let organizerName = organizerTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !organizerName.isEmpty,
              let phoneNumber = contactPhoneNumberTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !phoneNumber.isEmpty,
              let eventCategory = selectedCategory?.trimmingCharacters(in: .whitespacesAndNewlines), !eventCategory.isEmpty,
              let eventDate = selectedDate,
              let eventTime = selectedTime,
              let location = selectedLocation,
              !selectedAddress.isEmpty,
              let placeName = selectedPlaceName?.trimmingCharacters(in: .whitespacesAndNewlines), !placeName.isEmpty,
              let image = selectedImage else {
            return nil
        }
        
        let participantLimit = Int(participantLimitTextField.text ?? "")
        let isPaid = paidEventSwitch.isOn
        var price: Double? = nil
        
        if isPaid {
            guard let priceText = priceTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !priceText.isEmpty,
                  let priceValue = Double(priceText), priceValue > 0 else {
                return nil
            }
            price = priceValue
        }
        
        return (
            eventName: eventName,
            eventDescription: eventDescription,
            organizerName: organizerName,
            phoneNumber: phoneNumber,
            isPaid: isPaid,
            price: price,
            eventCategory: eventCategory,
            eventDate: eventDate,
            eventTime: eventTime,
            location: location,
            address: selectedAddress,
            placeName: placeName,
            participantLimit: participantLimit ?? 0,
            image: image
        )
    }
    
    private func setLoadingState(_ isLoading: Bool) {
        createButton.isEnabled = !isLoading
        
        if isLoading {
            activityIndicator.startAnimating()
            createButton.setTitle("", for: .normal)
        } else {
            activityIndicator.stopAnimating()
            
            if event != nil {
                createButton.setTitle(NSLocalizedString("update_event_button", comment: "Update event button"), for: .normal)
            } else {
                createButton.setTitle(NSLocalizedString("create_event_button", comment: "Create event button"), for: .normal)
            }
        }
    }
    
    private func handleCreateEventResult(_ result: Result<Void, CreateEventError>) {
        switch result {
        case .success:
            delegate?.createEventDidSucceed()
            navigationController?.popViewController(animated: true)
        case .failure(let error):
            delegate?.createEventDidFail(with: error)
            showAlert(
                title: NSLocalizedString("error_title", value: "Hata", comment: "Error title"),
                message: error.localizedDescription
            )
        }
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("ok_button", value: "Tamam", comment: "OK button"),
            style: .default
        ))
        present(alert, animated: true)
    }
}


extension CreateEventViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == eventTitleTextField {
            eventDescriptionTextView.becomeFirstResponder()
        } else if textField == organizerTextField {
            textField.resignFirstResponder()
        } else if textField == contactPhoneNumberTextField {
            textField.resignFirstResponder()
        } else if textField == priceTextField {
            textField.resignFirstResponder()
        } else if textField == locationTextField {
            participantLimitTextField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }
}

extension CreateEventViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        descriptionPlaceholderLabel.isHidden = !textView.text.isEmpty
    }
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        descriptionPlaceholderLabel.isHidden = true
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        descriptionPlaceholderLabel.isHidden = !textView.text.isEmpty
    }
}

extension CreateEventViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        if let editedImage = info[.editedImage] as? UIImage {
            selectedImage = editedImage
            selectedImageView.image = editedImage
        } else if let originalImage = info[.originalImage] as? UIImage {
            selectedImage = originalImage
            selectedImageView.image = originalImage
        }
        
        selectedImageView.isHidden = false
        removeImageButton.isHidden = false
        imageSelectionButton.isHidden = true
        
        setupConstraints()
        picker.dismiss(animated: true)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

extension CreateEventViewController: CategorySelectionDelegate {
    func didSelectCategory(_ category: String) {
        selectedCategory = category
    }
}

extension CreateEventViewController: DateTimeSelectionDelegate {
    func didSelectDate(_ date: Date) {
        selectedDate = date
    }
    
    func didSelectTime(_ time: Date) {
        selectedTime = time
    }
}

extension CreateEventViewController: LocationPickerDelegate {
    func didSelectLocation(_ location: CLLocationCoordinate2D, address: String, placeName: String?) {
        selectedLocation = location
        selectedAddress = address
        selectedPlaceName = placeName
        
        locationTextField.text = placeName ?? address
    }
}

extension CreateEventViewController {
    func setEventInfo() {
        guard let event = event else { return }
        
        createButton.setTitle(NSLocalizedString("update_event_button", comment: ""), for: .normal)
        navigationItem.title = NSLocalizedString("edit_event_title", comment: "")
        
        if !event.eventDescription.isEmpty {
            descriptionPlaceholderLabel.isHidden = true
        } else {
            descriptionPlaceholderLabel.isHidden = false
        }
        
        if event.isPaid {
            paidEventSwitch.isOn = true
            priceTextField.isHidden = false
            priceTextFieldHeightConstraint?.constant = 50
            priceTextFieldTopConstraint?.constant = 16
            priceTextField.text = String(event.price)
        } else {
            paidEventSwitch.isOn = false
            priceTextField.isHidden = true
            priceTextFieldHeightConstraint?.constant = 0
            priceTextFieldTopConstraint?.constant = 0
        }
        
        eventTitleTextField.text = event.eventName
        eventDescriptionTextView.text = event.eventDescription
        organizerTextField.text = event.organizerName
        contactPhoneNumberTextField.text = event.phoneNumber
        selectedCategory = event.eventCategory
        selectedDate = event.eventDate
        selectedTime = event.eventTime
        selectedLocation = event.eventLocation
        selectedAddress = event.address
        selectedPlaceName = event.placeName
        locationTextField.text = event.placeName
        participantLimitTextField.text = String(event.participantLimit)
        
        DispatchQueue.main.async { [weak self] in
            self?.categorySelectionView.setSelectedCategory(NSLocalizedString(event.eventCategory, comment: ""))
        }
        
        dateTimeSelectionView.setSelectedDate(event.eventDate)
        dateTimeSelectionView.setSelectedTime(event.eventTime)
        
        loadEventImage(from: event.imageUrl)
    }
    
    private func loadEventImage(from urlString: String) {
        guard let url = URL(string: urlString) else { return }
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let imageData = try? Data(contentsOf: url),
                  let image = UIImage(data: imageData) else {
                return
            }
            
            DispatchQueue.main.async {
                self?.selectedImage = image
                self?.selectedImageView.image = image
                self?.selectedImageView.isHidden = false
                self?.removeImageButton.isHidden = false
                self?.imageSelectionButton.isHidden = true
            }
        }
    }
}
