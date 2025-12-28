//
//  LoginViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 12.08.2025.
//

import UIKit

protocol LoginViewControllerProtocol: AnyObject {
    func loginDidSucceed()
    func loginDidFail(with error: LoginError)
}

enum Colors {
    static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
    static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
    static let textSecondary = UIColor.darkGray
    static let white = UIColor.white
    static let lightGray = UIColor.systemGray5
    static let success = UIColor.systemGreen
    static let error = UIColor.systemRed
}

class LoginViewController: UIViewController {
    
    private enum Constants {
        static let logoImageName = "meetUpGoLogo"
        static let logoSize: CGFloat = UIScreen.main.bounds.height > 800 ? 200 : 180
        static let cornerRadius: CGFloat = 16
        static let buttonHeight: CGFloat = 50
        static let horizontalPadding: CGFloat = 20
        static let buttonHorizontalPadding: CGFloat = 40
        static let shadowRadius: CGFloat = 10
        static let shadowOpacity: Float = 0.3
        static let animationDuration: TimeInterval = 0.25
    }
    
    private lazy var logoImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: Constants.logoImageName))
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFill
        return imageView
    }()
    
    private let headerLabel: UILabel = {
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
        label.text = NSLocalizedString("login_subtitle", comment: "Login subtitle")
        label.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        label.textColor = Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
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
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.delegate = self
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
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
    
    private lazy var signInButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = Colors.primary
        button.layer.cornerRadius = 25
        button.setTitle(NSLocalizedString("sign_in_button", comment: "Sign in button"), for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        button.setTitleColor(Colors.secondary, for: .normal)
        button.layer.shadowColor = Colors.primary.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 4)
        button.layer.shadowRadius = Constants.shadowRadius
        button.layer.shadowOpacity = Constants.shadowOpacity
        button.addTarget(self, action: #selector(signInButton_Clicked), for: .touchUpInside)
        return button
    }()
    
    private lazy var signUpButton: UIButton = {
        let button = UIButton(type: .system)
        let normalText = NSLocalizedString("no_account_text", comment: "No account text")
        let boldText = NSLocalizedString("sign_up_button", comment: "Sign up text")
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
        button.addTarget(self, action: #selector(signUpButton_Clicked), for: .touchUpInside)
        return button
    }()
    
    private lazy var activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = .white
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    private let viewModel: LoginViewModelProtocol
    weak var delegate: LoginViewControllerProtocol?
    
    init(viewModel: LoginViewModelProtocol = LoginViewModel()) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        self.viewModel = LoginViewModel()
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
    
}

extension LoginViewController {
    @objc func signUpButton_Clicked() {
        navigationController?.pushViewController(SignUpViewController(), animated: true)
    }
    
    @objc func signInButton_Clicked() {
        guard let credentials = validateCredentials() else {
            showAlert(
                title: NSLocalizedString("error_title", comment: "Error title"),
                message: NSLocalizedString("fill_all_fields", comment: "Fill all fields message")
            )
            return
        }
        
        setLoadingState(true)
        
        viewModel.login(email: credentials.email, password: credentials.password) { [weak self] result in
            DispatchQueue.main.async {
                self?.setLoadingState(false)
                self?.handleLoginResult(result)
            }
        }
    }
}

extension LoginViewController {
    private func setupUI() {
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        view.backgroundColor = Colors.secondary
        
        view.addViews(scrollView, signUpButton)
        scrollView.addViews(contentView)
        contentView.addViews(logoImageView, headerLabel, subHeaderLabel, formCardView, signInButton, activityIndicator)
        formCardView.addViews(emailTextField, passwordTextField)
    }
    
    func configureWithExt() {
        scrollView.anchor(
            top: view.safeAreaLayoutGuide.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: signUpButton.topAnchor,
            width: view.bounds.size.width
        )
        
        contentView.anchor(
            top: scrollView.topAnchor,
            left: scrollView.leftAnchor,
            right: scrollView.rightAnchor,
            bottom: scrollView.bottomAnchor,
            width: view.bounds.size.width
        )
        
        contentView.heightAnchor.constraint(equalTo: scrollView.heightAnchor).isActive = true
        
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
            paddingTop: 8 / 2,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        let imageSize: CGFloat = UIScreen.main.bounds.height > 800 ? 200 : 180
        
        logoImageView.anchor(
            top: subHeaderLabel.bottomAnchor,
            centerX: contentView.centerXAnchor,
            paddingTop: 20,
            width: imageSize,
            height: imageSize
        )
        
        formCardView.anchor(
            top: logoImageView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20
        )
        
        emailTextField.anchor(
            top: formCardView.topAnchor,
            left: formCardView.leftAnchor,
            right: formCardView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            height: 50
        )
        
        passwordTextField.anchor(
            top: emailTextField.bottomAnchor,
            left: formCardView.leftAnchor,
            right: formCardView.rightAnchor,
            bottom: formCardView.bottomAnchor,
            paddingTop: 20,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 20,
            height: 50
        )
        
        signInButton.anchor(
            top: formCardView.bottomAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            paddingTop: 20,
            paddingLeft: 40,
            paddingRight: 40,
            paddingBottom: 20,
            height: 50
        )
        
        signUpButton.anchor(
            bottom: view.safeAreaLayoutGuide.bottomAnchor,
            centerX: view.centerXAnchor
        )
        
        activityIndicator.anchor(
            centerX: signInButton.centerXAnchor,
            centerY: signInButton.centerYAnchor
        )
    }
}

extension LoginViewController {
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
    
    func keyboardShowing() {
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide), name: UIResponder.keyboardWillHideNotification, object: nil)
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc func keyboardWillShow(notification: NSNotification) {
        if let keyboardSize = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue {
            let keyboardHeight = keyboardSize.height
            let contentInsets = UIEdgeInsets(top: 0, left: 0, bottom: keyboardHeight, right: 0)
            
            scrollView.contentInset = contentInsets
            scrollView.scrollIndicatorInsets = contentInsets
            
            var activeField: UIView?
            if emailTextField.isFirstResponder {
                activeField = emailTextField
            } else if passwordTextField.isFirstResponder {
                activeField = passwordTextField
            }
            
            if let activeField = activeField {
                let rect = activeField.convert(activeField.bounds, to: scrollView)
                scrollView.scrollRectToVisible(rect, animated: true)
            }
        }
    }
    
    @objc func keyboardWillHide(notification: NSNotification) {
        UIView.animate(withDuration: 0.25) {
            let contentInsets = UIEdgeInsets.zero
            self.scrollView.contentInset = contentInsets
            self.scrollView.scrollIndicatorInsets = contentInsets
        }
    }
}

extension LoginViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == emailTextField {
            passwordTextField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
            signInButton_Clicked()
        }
        return true
    }
}

extension LoginViewController: UIScrollViewDelegate {
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        view.endEditing(true)
    }
}

extension LoginViewController {
    private func validateCredentials() -> (email: String, password: String)? {
        guard let email = emailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !email.isEmpty,
              let password = passwordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !password.isEmpty else {
            return nil
        }
        
        return (email: email, password: password)
    }
    
    private func setLoadingState(_ isLoading: Bool) {
        signInButton.isEnabled = !isLoading
        
        if isLoading {
            activityIndicator.startAnimating()
            signInButton.setTitle("", for: .normal)
        } else {
            activityIndicator.stopAnimating()
            signInButton.setTitle(NSLocalizedString("sign_in_button", comment: "Sign in button"), for: .normal)
        }
    }
    
    private func handleLoginResult(_ result: Result<Void, LoginError>) {
        switch result {
        case .success:
            delegate?.loginDidSucceed()
            SceneDelegate.shared?.switchToTabBar()
        case .failure(let error):
            delegate?.loginDidFail(with: error)
            showAlert(
                title: NSLocalizedString("error_title", comment: "Error title"),
                message: error.localizedDescription
            )
        }
    }
    
    private func scrollToActiveTextField() {
        var activeField: UIView?
        
        if emailTextField.isFirstResponder {
            activeField = emailTextField
        } else if passwordTextField.isFirstResponder {
            activeField = passwordTextField
        }
        
        guard let field = activeField else { return }
        
        let rect = field.convert(field.bounds, to: scrollView)
        scrollView.scrollRectToVisible(rect, animated: true)
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("ok_button", comment: "OK button"),
            style: .default
        ))
        present(alert, animated: true)
    }
}
