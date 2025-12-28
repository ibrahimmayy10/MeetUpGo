//
//  SignUpViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 2.09.2025.
//

import UIKit
import PhotosUI

protocol SignUpViewControllerProtocol: AnyObject {
    func signUpDidSucceed()
    func signUpDidFail(with error: SignUpError)
}

class SignUpViewController: UIViewController {
    
    private enum Constants {
        static let cornerRadius: CGFloat = 16
        static let buttonHeight: CGFloat = 50
        static let imageContainerSize: CGFloat = 120
        static let imageSize: CGFloat = 100
        static let horizontalPadding: CGFloat = 20
        static let buttonHorizontalPadding: CGFloat = 40
        static let stackViewSpacing: CGFloat = 16
        static let shadowRadius: CGFloat = 10
        static let shadowOpacity: Float = 0.3
        static let animationDuration: TimeInterval = 0.25
        static let imageCompressionQuality: CGFloat = 0.8
    }
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let imageBackground = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 0.1)
    }
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.delegate = self
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var headerLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("welcome_title", comment: "Welcome title")
        label.font = .systemFont(ofSize: 25, weight: .bold)
        label.textColor = Colors.primary
        label.textAlignment = .center
        return label
    }()
    
    private lazy var subHeaderLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("create_account", comment: "Create account subtitle")
        label.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var imageContainerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.imageBackground
        view.layer.cornerRadius = Constants.imageContainerSize / 2
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(selectCoverImage))
        view.addGestureRecognizer(tapGesture)
        view.isUserInteractionEnabled = true
        return view
    }()
    
    private lazy var profileImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(systemName: "person.crop.circle.fill.badge.plus")
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFill
        imageView.tintColor = Colors.primary
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = Constants.imageSize / 2
        return imageView
    }()
    
    private lazy var photoHintLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = NSLocalizedString("photo_hint", comment: "Photo hint")
        label.font = UIFont.systemFont(ofSize: 12, weight: .regular)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        return label
    }()
    
    private lazy var formCardView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = Colors.secondary
        view.layer.cornerRadius = Constants.cornerRadius
        view.layer.shadowColor = Colors.primary.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 4)
        view.layer.shadowRadius = Constants.shadowRadius
        view.layer.shadowOpacity = 0.2
        return view
    }()
    
    private lazy var formStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .vertical
        stackView.spacing = Constants.stackViewSpacing
        stackView.distribution = .fillEqually
        return stackView
    }()
    
    private lazy var nameTextField: ImprovedTextField = {
        let textField = ImprovedTextField(
            iconName: "person.fill",
            placeHolder: NSLocalizedString("name_placeholder", comment: "Name placeholder"),
            secureText: false,
            textType: .default
        )
        textField.delegate = self
        textField.autocorrectionType = .no
        textField.autocapitalizationType = .words
        return textField
    }()
    
    private lazy var surnameTextField: ImprovedTextField = {
        let textField = ImprovedTextField(
            iconName: "person.fill",
            placeHolder: NSLocalizedString("surname_placeholder", comment: "Surname placeholder"),
            secureText: false,
            textType: .default
        )
        textField.delegate = self
        textField.autocorrectionType = .no
        textField.autocapitalizationType = .words
        return textField
    }()
    
    private lazy var phoneTextField: ImprovedTextField = {
        let textField = ImprovedTextField(
            iconName: "phone.fill",
            placeHolder: NSLocalizedString("phone_number", comment: "Phone number"),
            secureText: false,
            textType: .numberPad
        )
        textField.delegate = self
        return textField
    }()
    
    private lazy var emailTextField: ImprovedTextField = {
        let textField = ImprovedTextField(
            iconName: "envelope.fill",
            placeHolder: NSLocalizedString("email_placeholder", value: "Email", comment: "Email placeholder"),
            secureText: false,
            textType: .emailAddress
        )
        textField.delegate = self
        textField.autocorrectionType = .no
        textField.autocapitalizationType = .none
        return textField
    }()
    
    private lazy var passwordTextField: ImprovedTextField = {
        let textField = ImprovedTextField(
            iconName: "lock.fill",
            placeHolder: NSLocalizedString("password_placeholder", comment: "Password placeholder"),
            secureText: true,
            textType: .default
        )
        textField.delegate = self
        textField.autocorrectionType = .no
        textField.autocapitalizationType = .none
        return textField
    }()
    
    private lazy var signUpButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = Colors.primary
        button.layer.cornerRadius = 25
        button.setTitle(NSLocalizedString("sign_up_button", comment: "Sign up button"), for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        button.setTitleColor(Colors.secondary, for: .normal)
        button.layer.shadowColor = Colors.primary.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 4)
        button.layer.shadowRadius = Constants.shadowRadius
        button.layer.shadowOpacity = Constants.shadowOpacity
        button.addTarget(self, action: #selector(signUpButton_Clicked), for: .touchUpInside)
        return button
    }()
    
    private lazy var signInButton: UIButton = {
        let button = UIButton(type: .system)
        let normalText = NSLocalizedString("have_account_text", comment: "Have account text")
        let boldText = NSLocalizedString("sign_in_button", comment: "Sign in text")
        let attributedString = NSMutableAttributedString(string: normalText + boldText)
        
        attributedString.addAttributes([
            .foregroundColor: Colors.textSecondary,
            .font: UIFont.systemFont(ofSize: 14, weight: .regular)
        ], range: NSRange(location: 0, length: normalText.count))
        
        attributedString.addAttributes([
            .foregroundColor: Colors.primary,
            .font: UIFont.systemFont(ofSize: 14, weight: .bold)
        ], range: NSRange(location: normalText.count, length: boldText.count))
        
        button.setAttributedTitle(attributedString, for: .normal)
        button.addTarget(self, action: #selector(signInButton_Clicked), for: .touchUpInside)
        return button
    }()
    
    private lazy var activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = .white
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    private let viewModel: SignUpViewModelProtocol
    private var selectedImage: UIImage?
    weak var delegate: SignUpViewControllerProtocol?
    
    init(viewModel: SignUpViewModelProtocol = SignUpViewModel()) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
        
    required init?(coder: NSCoder) {
        self.viewModel = SignUpViewModel()
        super.init(coder: coder)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        configureWithExt()
        setupKeyboardHandling()
        
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    @objc func signInButton_Clicked() {
        navigationController?.pushViewController(LoginViewController(), animated: true)
    }
    
}

extension SignUpViewController {
    @objc func selectCoverImage() {
        presentImagePicker()
    }
    
    @objc func signUpButton_Clicked() {
        navigationController?.pushViewController(EmailVerificationViewController(), animated: true)
//        guard let userInfo = validateUserInfo() else {
//            showAlert(
//                title: NSLocalizedString("error_title", comment: "Error title"),
//                message: NSLocalizedString("fill_all_fields", comment: "Fill all fields message")
//            )
//            return
//        }
//        
//        setLoadingState(true)
//        
//        SceneDelegate.shared?.setSignUpInProgress(true)
//        
//        viewModel.signUp(
//            name: userInfo.name,
//            surname: userInfo.surname,
//            phoneNumber: userInfo.phoneNumber,
//            email: userInfo.email,
//            password: userInfo.password,
//            image: userInfo.image
//        ) { [weak self] result in
//            DispatchQueue.main.async {
//                SceneDelegate.shared?.setSignUpInProgress(false)
//                
//                self?.setLoadingState(false)
//                self?.handleSignUpResult(result)
//            }
//        }
    }
}

extension SignUpViewController {
    func setupUI() {
        view.backgroundColor = Colors.secondary
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        
        view.addViews(scrollView, signInButton)
        scrollView.addSubview(contentView)
        contentView.addViews(headerLabel, subHeaderLabel, imageContainerView, photoHintLabel, formCardView, signUpButton, activityIndicator)
        imageContainerView.addSubview(profileImageView)
        formCardView.addSubview(formStackView)
        formStackView.addArrangedSubview(nameTextField)
        formStackView.addArrangedSubview(surnameTextField)
        formStackView.addArrangedSubview(phoneTextField)
        formStackView.addArrangedSubview(emailTextField)
        formStackView.addArrangedSubview(passwordTextField)
    }
    
    func configureWithExt() {
        scrollView.anchor(
            top: view.safeAreaLayoutGuide.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: signInButton.topAnchor,
            width: view.bounds.size.width
        )
        
        contentView.anchor(
            top: scrollView.topAnchor,
            left: scrollView.leftAnchor,
            right: scrollView.rightAnchor,
            bottom: scrollView.bottomAnchor,
            width: view.bounds.size.width
        )
        
        contentView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor).isActive = true
        
        headerLabel.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        subHeaderLabel.anchor(
            top: headerLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 8,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        imageContainerView.anchor(
            top: subHeaderLabel.bottomAnchor,
            centerX: contentView.centerXAnchor,
            paddingTop: 30,
            width: 120,
            height: 120
        )
        
        profileImageView.anchor(
            centerX: imageContainerView.centerXAnchor,
            centerY: imageContainerView.centerYAnchor,
            width: 100,
            height: 100
        )
        
        photoHintLabel.anchor(
            top: imageContainerView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 8,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        formCardView.anchor(
            top: photoHintLabel.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        formStackView.anchor(
            top: formCardView.topAnchor,
            left: formCardView.leftAnchor,
            right: formCardView.rightAnchor,
            bottom: formCardView.bottomAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 20
        )
        
        nameTextField.heightAnchor.constraint(equalToConstant: 50).isActive = true
        
        signUpButton.anchor(
            top: formCardView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 30,
            paddingLeft: 40,
            paddingRight: 40,
            height: 50
        )
        
        signUpButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -30).isActive = true
        
        activityIndicator.anchor(
            centerX: signUpButton.centerXAnchor,
            centerY: signUpButton.centerYAnchor
        )
        
        signInButton.anchor(
            bottom: view.safeAreaLayoutGuide.bottomAnchor,
            centerX: view.centerXAnchor
        )
    }
}

extension SignUpViewController {
    private func setupKeyboardHandling() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        
        let keyboardHeight = keyboardFrame.height
        let contentInsets = UIEdgeInsets(top: 0, left: 0, bottom: keyboardHeight, right: 0)
        
        scrollView.contentInset = contentInsets
        scrollView.scrollIndicatorInsets = contentInsets
        
        scrollToActiveTextField()
    }
    
    @objc private func keyboardWillHide(notification: NSNotification) {
        UIView.animate(withDuration: Constants.animationDuration) {
            self.scrollView.contentInset = .zero
            self.scrollView.scrollIndicatorInsets = .zero
        }
    }
}

extension SignUpViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        switch textField {
        case nameTextField:
            surnameTextField.becomeFirstResponder()
        case surnameTextField:
            phoneTextField.becomeFirstResponder()
        case phoneTextField:
            emailTextField.becomeFirstResponder()
        case emailTextField:
            passwordTextField.becomeFirstResponder()
        case passwordTextField:
            textField.resignFirstResponder()
            signUpButton_Clicked()
        default:
            textField.resignFirstResponder()
        }
        return true
    }
}

extension SignUpViewController: UIScrollViewDelegate {
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        view.endEditing(true)
    }
}

extension SignUpViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        picker.dismiss(animated: true)
        
        if let selectedImage = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage {
            updateProfileImage(selectedImage)
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

@available(iOS 14, *)
extension SignUpViewController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        
        guard let result = results.first else { return }
        
        result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
            if let image = object as? UIImage {
                DispatchQueue.main.async {
                    self?.updateProfileImage(image)
                }
            }
        }
    }
}

extension SignUpViewController {
    private func validateUserInfo() -> (name: String, surname: String, phoneNumber: String, email: String, password: String, image: UIImage)? {
        guard let name = nameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty,
              let surname = surnameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !surname.isEmpty,
              let phoneNumber = phoneTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !phoneNumber.isEmpty,
              let email = emailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !email.isEmpty,
              let password = passwordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !password.isEmpty,
              let image = selectedImage else {
            return nil
        }
        
        return (name: name, surname: surname, phoneNumber: phoneNumber, email: email, password: password, image: image)
    }
    
    private func setLoadingState(_ isLoading: Bool) {
        signUpButton.isEnabled = !isLoading
        
        if isLoading {
            activityIndicator.startAnimating()
            signUpButton.setTitle("", for: .normal)
        } else {
            activityIndicator.stopAnimating()
            signUpButton.setTitle(NSLocalizedString("sign_up_button", comment: "Sign up button"), for: .normal)
        }
    }
    
    private func handleSignUpResult(_ result: Result<Void, SignUpError>) {
        switch result {
        case .success:
            delegate?.signUpDidSucceed()
            showAlert(
                title: NSLocalizedString("success_title", comment: "Success title"),
                message: NSLocalizedString("signup_success_message", comment: "Signup success message")
            ) { [weak self] in
                let loginVC = LoginViewController()
                self?.navigationController?.pushViewController(loginVC, animated: true)
            }
        case .failure(let error):
            delegate?.signUpDidFail(with: error)
            showAlert(
                title: NSLocalizedString("error_title", comment: "Error title"),
                message: error.localizedDescription
            )
        }
    }

    private func showAlert(title: String, message: String, completion: (() -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("ok_button", comment: "OK button"),
            style: .default
        ) { _ in
            completion?()
        })
        present(alert, animated: true)
    }
    
    private func scrollToActiveTextField() {
        var activeField: UIView?
        
        if nameTextField.isFirstResponder {
            activeField = nameTextField
        } else if surnameTextField.isFirstResponder {
            activeField = surnameTextField
        } else if phoneTextField.isFirstResponder {
            activeField = phoneTextField
        } else if emailTextField.isFirstResponder {
            activeField = emailTextField
        } else if passwordTextField.isFirstResponder {
            activeField = passwordTextField
        }
        
        guard let field = activeField else { return }
        
        let rect = field.convert(field.bounds, to: scrollView)
        scrollView.scrollRectToVisible(rect, animated: true)
    }
    
    private func presentImagePicker() {
        if #available(iOS 14, *) {
            presentPHPicker()
        } else {
            presentUIImagePicker()
        }
    }
    
    @available(iOS 14, *)
    private func presentPHPicker() {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }
    
    private func presentUIImagePicker() {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = self
        picker.allowsEditing = true
        present(picker, animated: true)
    }
    
    private func updateProfileImage(_ image: UIImage) {
        selectedImage = image
        profileImageView.image = image
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.tintColor = .clear
        photoHintLabel.text = NSLocalizedString("photo_selected", comment: "Photo selected")
    }
}
