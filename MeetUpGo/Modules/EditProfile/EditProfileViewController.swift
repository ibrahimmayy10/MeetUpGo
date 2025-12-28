//
//  EditProfileViewController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 23.10.2025.
//

import UIKit

protocol EditProfileViewControllerProtocol: AnyObject {
    func loadingStateDidChange(isLoading: Bool)
    func userLoadDidFail(with error: ServiceEditProfileError)
    func userLoadDidSucceed()
    func setUserInfo(user: UserModel)
}

class EditProfileViewController: UIViewController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let textSecondary = UIColor.darkGray
        static let white = UIColor.white
        static let lightGray = UIColor.systemGray5
        static let accent = UIColor.systemBlue
        static let danger = UIColor.systemRed
    }
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.refreshControl = refreshControl
        scrollView.keyboardDismissMode = .interactive
        scrollView.delegate = self
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var refreshControl: UIRefreshControl = {
        let refreshControl = UIRefreshControl()
        //        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        return refreshControl
    }()
    
    private lazy var tableView: UITableView = {
        let tableView = UITableView()
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.register(EditProfileImageTableViewCell.self, forCellReuseIdentifier: "EditProfileImageCell")
        tableView.register(EditProfileTableViewCell.self, forCellReuseIdentifier: "EditProfileCell")
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = Colors.secondary
        tableView.isScrollEnabled = false
        return tableView
    }()
    
    private lazy var loadingView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = UIColor.black.withAlphaComponent(0.3)
        view.isHidden = true
        return view
    }()
    
    private lazy var activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = Colors.primary
        return indicator
    }()
    
    private lazy var updateButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(NSLocalizedString("update_button_text", comment: ""), for: .normal)
        button.backgroundColor = Colors.primary
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        button.layer.cornerRadius = 14
        button.addTarget(self, action: #selector(updateButtonTapped), for: .touchUpInside)
        return button
    }()
    
    private let viewModel = EditProfileViewModel()
    
    private var activeTextField: UITextField?
    private var profileImage: UIImage?
        
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupViewModel()
        setupUI()
        setupKeyboardObservers()
        setupTapGesture()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        navigationController?.setNavigationBarHidden(false, animated: animated)
        setupNavigation()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        removeKeyboardObservers()
    }
    
    @objc private func updateButtonTapped() {
        view.endEditing(true)
        
        guard let formData = validateForm() else {
            showAlert(
                title: NSLocalizedString("validation_error_title", value: "Doğrulama Hatası", comment: ""),
                message: NSLocalizedString("validation_error_message", value: "Lütfen tüm alanları doldurun ve bir fotoğraf seçin", comment: "")
            )
            return
        }
        
        setLoadingState(true)
        
        viewModel.updateUserInfo(
            name: formData.name,
            surname: formData.surname,
            phoneNumber: formData.phoneNumber,
            image: formData.image
        ) { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.setLoadingState(false)
                
                switch result {
                case .success:
                    self.showSuccessAlert()
                    
                case .failure(let error):
                    self.showAlert(
                        title: NSLocalizedString("update_error_title", value: "Güncelleme Hatası", comment: ""),
                        message: error.localizedDescription
                    )
                }
            }
        }
    }
    
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
}

extension EditProfileViewController {
    private func setupKeyboardObservers() {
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
    }
    
    private func removeKeyboardObservers() {
        NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillHideNotification, object: nil)
    }
    
    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let activeTextField = activeTextField else { return }
        
        let keyboardHeight = keyboardFrame.height
        let bottomSpace = view.frame.height - (activeTextField.frame.origin.y + activeTextField.frame.height)
        
        let contentInsets = UIEdgeInsets(top: 0, left: 0, bottom: keyboardHeight, right: 0)
        scrollView.contentInset = contentInsets
        scrollView.scrollIndicatorInsets = contentInsets
        
        var rect = view.frame
        rect.size.height -= keyboardHeight
        
        if !rect.contains(activeTextField.frame.origin) {
            let scrollPoint = CGPoint(x: 0, y: activeTextField.frame.origin.y - keyboardHeight / 2)
            scrollView.setContentOffset(scrollPoint, animated: true)
        }
    }
    
    @objc private func keyboardWillHide(notification: NSNotification) {
        let contentInsets = UIEdgeInsets.zero
        scrollView.contentInset = contentInsets
        scrollView.scrollIndicatorInsets = contentInsets
    }
    
    private func setupTapGesture() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }
}

extension EditProfileViewController {
    private func setupViewModel() {
        viewModel.delegate = self
        viewModel.loadUserData()
    }
    
    private func setupNavigation() {
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.tintColor = Colors.primary
        navigationItem.title = NSLocalizedString("edit_profile_button", comment: "")
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "chevron.left"), style: .plain,
            target: self,
            action: #selector(backButtonTapped)
        )
    }
    
    private func setupUI() {
        view.backgroundColor = Colors.secondary
        
        view.addViews(scrollView, updateButton, loadingView)
        loadingView.addSubview(activityIndicator)
        scrollView.addViews(contentView)
        contentView.addViews(tableView)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        loadingView.anchor(
            top: view.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.bottomAnchor
        )
        
        activityIndicator.anchor(
            centerX: loadingView.centerXAnchor,
            centerY: loadingView.centerYAnchor
        )
        
        scrollView.anchor(
            top: view.safeAreaLayoutGuide.topAnchor,
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: updateButton.topAnchor
        )
        
        contentView.anchor(
            top: scrollView.topAnchor,
            left: scrollView.leftAnchor,
            right: scrollView.rightAnchor,
            bottom: scrollView.bottomAnchor
        )
        contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor).isActive = true
        
        tableView.anchor(
            top: contentView.topAnchor,
            left: contentView.leftAnchor,
            right: contentView.rightAnchor,
            bottom: contentView.bottomAnchor,
            paddingBottom: 20,
            height: 300
        )
        
        updateButton.anchor(
            left: view.leftAnchor,
            right: view.rightAnchor,
            bottom: view.safeAreaLayoutGuide.bottomAnchor,
            paddingLeft: 20,
            paddingRight: 20,
            paddingBottom: 16,
            height: 56
        )
    }
}

extension EditProfileViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 4
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.row == 0 {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "EditProfileImageCell", for: indexPath) as? EditProfileImageTableViewCell else { return UITableViewCell() }
            cell.delegate = self
            cell.configure(with: profileImage)
            return cell
        }
        
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "EditProfileCell", for: indexPath) as? EditProfileTableViewCell else {
            return UITableViewCell()
        }
        cell.delegate = self
        
        guard let user = viewModel.user else { return cell }
        
        switch indexPath.row {
        case 1:
            cell.configure(title: NSLocalizedString("name_placeholder", comment: ""), value: user.name)
        case 2:
            cell.configure(title: NSLocalizedString("surname_placeholder", comment: ""), value: user.surname)
        case 3:
            cell.configure(title: NSLocalizedString("phone_number_placeholder", comment: ""), value: user.phoneNumber)
            cell.textField.keyboardType = .phonePad
        default:
            break
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return indexPath.row == 0 ? 110 : 60
    }
}

extension EditProfileViewController: EditProfileImageTableViewCellProtocol {
    func changeImageButtonTapped() {
        view.endEditing(true)
        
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
    
    private func presentImagePicker(sourceType: UIImagePickerController.SourceType) {
        guard UIImagePickerController.isSourceTypeAvailable(sourceType) else { return }
        
        let imagePickerController = UIImagePickerController()
        imagePickerController.delegate = self
        imagePickerController.sourceType = sourceType
        imagePickerController.allowsEditing = true
        
        present(imagePickerController, animated: true)
    }
}

extension EditProfileViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        if let editedImage = info[.editedImage] as? UIImage {
            profileImage = editedImage
        } else if let originalImage = info[.originalImage] as? UIImage {
            profileImage = originalImage
        }
        
        picker.dismiss(animated: true) {
            self.tableView.reloadRows(at: [IndexPath(row: 0, section: 0)], with: .fade)
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

extension EditProfileViewController: EditProfileTableViewCellProtocol {
    func textFieldDidChange(_ cell: EditProfileTableViewCell, text: String) {
        guard let indexPath = tableView.indexPath(for: cell),
              var user = viewModel.user else { return }
        
        switch indexPath.row {
        case 1: user.name = text
        case 2: user.surname = text
        case 3: user.phoneNumber = text
        default: break
        }
        viewModel.user = user
    }
    
    func textFieldDidBeginEditing(_ cell: EditProfileTableViewCell) {
        activeTextField = cell.textField
    }
    
    func textFieldDidEndEditing(_ cell: EditProfileTableViewCell) {
        activeTextField = nil
        
        guard let indexPath = tableView.indexPath(for: cell),
              var user = viewModel.user else { return }
        
        let text = cell.textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        switch indexPath.row {
        case 1: user.name = text
        case 2: user.surname = text
        case 3: user.phoneNumber = text
        default: break
        }
        
        viewModel.user = user
    }
}

extension EditProfileViewController: EditProfileViewControllerProtocol {
    func setUserInfo(user: UserModel) {
        guard let url = URL(string: user.imageUrl) else { return }
        loadImage(from: url)
    }
    
    func loadingStateDidChange(isLoading: Bool) {
        loadingView.isHidden = !isLoading
        
        if isLoading {
            activityIndicator.startAnimating()
        } else {
            activityIndicator.stopAnimating()
            refreshControl.endRefreshing()
        }
    }
    
    func userLoadDidSucceed() {
        tableView.reloadData()
    }
    
    func userLoadDidFail(with error: ServiceEditProfileError) {
        showAlert(
            title: NSLocalizedString("user_error_title", value: "Kullanıcı Hatası", comment: "User error title"),
            message: error.localizedDescription
        )
    }
    
    private func loadImage(from url: URL) {
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let data = data, let image = UIImage(data: data) else { return }
            
            DispatchQueue.main.async {
                self?.profileImage = image
                self?.tableView.reloadRows(at: [IndexPath(row: 0, section: 0)], with: .none)
            }
        }.resume()
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("ok_button", value: "Tamam", comment: "OK button"),
            style: .default
        ) { _ in
            
        })
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("try_again", value: "Tekrar Dene", comment: "Try again"),
            style: .default
        ) { _ in
            self.viewModel.loadUserData()
        })
        present(alert, animated: true)
    }
}

extension EditProfileViewController: UIScrollViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        view.endEditing(true)
    }
}

extension EditProfileViewController {
    private func validateForm() -> (name: String, surname: String, phoneNumber: String, image: UIImage)? {
        guard let nameCell = tableView.cellForRow(at: IndexPath(row: 1, section: 0)) as? EditProfileTableViewCell,
              let surnameCell = tableView.cellForRow(at: IndexPath(row: 2, section: 0)) as? EditProfileTableViewCell,
              let phoneCell = tableView.cellForRow(at: IndexPath(row: 3, section: 0)) as? EditProfileTableViewCell else {
            return nil
        }
        
        let name = nameCell.textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let surname = surnameCell.textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let phoneNumber = phoneCell.textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard let image = profileImage else {
            return nil
        }
        
        guard !name.isEmpty, !surname.isEmpty, !phoneNumber.isEmpty else {
            return nil
        }
        
        return (name, surname, phoneNumber, image)
    }
    
    private func setLoadingState(_ isLoading: Bool) {
        updateButton.isEnabled = !isLoading
        updateButton.alpha = isLoading ? 0.6 : 1.0
        tableView.isUserInteractionEnabled = !isLoading
        
        if isLoading {
            let indicator = UIActivityIndicatorView(style: .medium)
            indicator.color = .white
            indicator.tag = 999
            indicator.translatesAutoresizingMaskIntoConstraints = false
            updateButton.addSubview(indicator)
            indicator.centerXAnchor.constraint(equalTo: updateButton.centerXAnchor).isActive = true
            indicator.centerYAnchor.constraint(equalTo: updateButton.centerYAnchor).isActive = true
            indicator.startAnimating()
            updateButton.setTitle("", for: .normal)
        } else {
            if let indicator = updateButton.viewWithTag(999) as? UIActivityIndicatorView {
                indicator.stopAnimating()
                indicator.removeFromSuperview()
            }
            updateButton.setTitle(NSLocalizedString("update_button_text", comment: ""), for: .normal)
        }
    }
    
    private func showSuccessAlert() {
        let alert = UIAlertController(
            title: NSLocalizedString("success_title", value: "Başarılı", comment: ""),
            message: NSLocalizedString("profile_update_success", value: "", comment: ""),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("ok_button", value: "Tamam", comment: ""),
            style: .default
        ) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        
        present(alert, animated: true)
    }
}
