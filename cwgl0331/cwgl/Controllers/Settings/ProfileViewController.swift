//
//  ProfileViewController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore

class ProfileViewController: UIViewController {

    static let storyboardIdentifier = "ProfileViewController"

    // MARK: - IBOutlets
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var avatarContainerView: UIView!
    @IBOutlet private weak var avatarImageView: UIImageView!
    @IBOutlet private weak var editAvatarButton: UIButton!
    @IBOutlet private weak var userInfoContainerView: UIView!
    @IBOutlet private weak var usernameLabel: UILabel!
    @IBOutlet private weak var usernameValueLabel: UILabel!
    @IBOutlet private weak var phoneLabel: UILabel!
    @IBOutlet private weak var phoneValueLabel: UILabel!
    @IBOutlet private weak var emailLabel: UILabel!
    @IBOutlet private weak var emailValueLabel: UILabel!
    @IBOutlet private weak var timeInfoContainerView: UIView!
    @IBOutlet private weak var registrationTimeLabel: UILabel!
    @IBOutlet private weak var registrationTimeValueLabel: UILabel!
    @IBOutlet private weak var lastLoginTimeLabel: UILabel!
    @IBOutlet private weak var lastLoginTimeValueLabel: UILabel!

    // MARK: - Properties
    private var userInfo: UserInfo?
    private var isEditMode = false

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        loadUserInfo()
    }

    // MARK: - UI Setup
    private func configureUI() {
        view.backgroundColor = UIColor.systemGroupedBackground
        scrollView.showsVerticalScrollIndicator = false

        avatarContainerView.backgroundColor = UIColor.systemBackground
        avatarContainerView.layer.cornerRadius = 12
        avatarContainerView.layer.shadowColor = UIColor.black.cgColor
        avatarContainerView.layer.shadowOffset = CGSize(width: 0, height: 2)
        avatarContainerView.layer.shadowRadius = 4
        avatarContainerView.layer.shadowOpacity = 0.1

        avatarImageView.contentMode = .scaleAspectFill
        avatarImageView.clipsToBounds = true
        avatarImageView.layer.cornerRadius = 50
        avatarImageView.backgroundColor = UIColor.systemGray5
        avatarImageView.image = UIImage(systemName: "person.circle.fill")
        avatarImageView.tintColor = UIColor.systemGray3

        avatarImageView.isUserInteractionEnabled = true
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(avatarTapped))
        avatarImageView.addGestureRecognizer(tapGesture)

        editAvatarButton.titleLabel?.font = UIFont.systemFont(ofSize: 16)
        editAvatarButton.setTitleColor(UIColor.systemBlue, for: .normal)
        editAvatarButton.addTarget(self, action: #selector(editAvatarTapped), for: .touchUpInside)
        editAvatarButton.isHidden = true

        userInfoContainerView.backgroundColor = UIColor.systemBackground
        userInfoContainerView.layer.cornerRadius = 12
        userInfoContainerView.layer.shadowColor = UIColor.black.cgColor
        userInfoContainerView.layer.shadowOffset = CGSize(width: 0, height: 2)
        userInfoContainerView.layer.shadowRadius = 4
        userInfoContainerView.layer.shadowOpacity = 0.1

        usernameLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        usernameLabel.textColor = UIColor.label

        usernameValueLabel.font = UIFont.systemFont(ofSize: 16)
        usernameValueLabel.textColor = UIColor.secondaryLabel
        usernameValueLabel.textAlignment = .right

        phoneLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        phoneLabel.textColor = UIColor.label

        phoneValueLabel.font = UIFont.systemFont(ofSize: 16)
        phoneValueLabel.textColor = UIColor.secondaryLabel
        phoneValueLabel.textAlignment = .right

        emailLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        emailLabel.textColor = UIColor.label

        emailValueLabel.font = UIFont.systemFont(ofSize: 16)
        emailValueLabel.textColor = UIColor.secondaryLabel
        emailValueLabel.textAlignment = .right

        timeInfoContainerView.backgroundColor = UIColor.systemBackground
        timeInfoContainerView.layer.cornerRadius = 12
        timeInfoContainerView.layer.shadowColor = UIColor.black.cgColor
        timeInfoContainerView.layer.shadowOffset = CGSize(width: 0, height: 2)
        timeInfoContainerView.layer.shadowRadius = 4
        timeInfoContainerView.layer.shadowOpacity = 0.1

        registrationTimeLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        registrationTimeLabel.textColor = UIColor.label

        registrationTimeValueLabel.font = UIFont.systemFont(ofSize: 16)
        registrationTimeValueLabel.textColor = UIColor.secondaryLabel
        registrationTimeValueLabel.textAlignment = .right

        lastLoginTimeLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        lastLoginTimeLabel.textColor = UIColor.label

        lastLoginTimeValueLabel.font = UIFont.systemFont(ofSize: 16)
        lastLoginTimeValueLabel.textColor = UIColor.secondaryLabel
        lastLoginTimeValueLabel.textAlignment = .right
    }

    // MARK: - Data Loading
    private func loadUserInfo() {
        guard let currentUser = Auth.auth().currentUser else { return }

        let db = Firestore.firestore()
        db.collection("users").document(currentUser.uid).getDocument { [weak self] document, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Failed to fetch user information: \(error.localizedDescription)")
                    self?.loadBasicUserInfo()
                    return
                }

                if let document = document, document.exists {
                    let data = document.data()
                    self?.updateUI(with: data, currentUser: currentUser)
                } else {
                    self?.loadBasicUserInfo()
                }
            }
        }
    }

    private func loadBasicUserInfo() {
        guard let currentUser = Auth.auth().currentUser else { return }

        usernameValueLabel.text = DisplayText.profileValue(currentUser.displayName)
        phoneValueLabel.text = DisplayText.profileValue(currentUser.phoneNumber)
        emailValueLabel.text = DisplayText.profileValue(currentUser.email)

        if let creationDate = currentUser.metadata.creationDate {
            registrationTimeValueLabel.text = formatDate(creationDate)
        } else {
            registrationTimeValueLabel.text = "Unknown"
        }

        if let lastSignInDate = currentUser.metadata.lastSignInDate {
            lastLoginTimeValueLabel.text = formatDate(lastSignInDate)
        } else {
            lastLoginTimeValueLabel.text = "Unknown"
        }
    }

    private func updateUI(with data: [String: Any]?, currentUser: FirebaseAuth.User) {
        usernameValueLabel.text = DisplayText.profileValue(data?["displayName"] as? String ?? currentUser.displayName)
        phoneValueLabel.text = DisplayText.profileValue(data?["phoneNumber"] as? String ?? currentUser.phoneNumber)
        emailValueLabel.text = DisplayText.profileValue(data?["email"] as? String ?? currentUser.email)

        if let createdAt = data?["createdAt"] as? Timestamp {
            registrationTimeValueLabel.text = formatDate(createdAt.dateValue())
        } else if let creationDate = currentUser.metadata.creationDate {
            registrationTimeValueLabel.text = formatDate(creationDate)
        } else {
            registrationTimeValueLabel.text = "Unknown"
        }
        
        // Last login time
        if let lastLoginAt = data?["lastLoginAt"] as? Timestamp {
            lastLoginTimeValueLabel.text = formatDate(lastLoginAt.dateValue())
        } else if let lastSignInDate = currentUser.metadata.lastSignInDate {
            lastLoginTimeValueLabel.text = formatDate(lastSignInDate)
        } else {
            lastLoginTimeValueLabel.text = "Unknown"
        }

        loadAvatarFromKeychain(userId: currentUser.uid)
    }

    private func loadAvatarFromKeychain(userId: String) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            if let avatarImage = KeychainHelper.shared.loadAvatarImage(forUserId: userId) {
                DispatchQueue.main.async {
                    self?.avatarImageView.image = avatarImage
                }
            } else {
                DispatchQueue.main.async {
                    self?.avatarImageView.image = UIImage(systemName: "person.circle.fill")
                }
            }
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = DisplayText.englishLocale
        return formatter.string(from: date)
    }

    // MARK: - Actions
    @objc private func editButtonTapped() {
        isEditMode.toggle()
        updateEditMode()
    }

    @objc private func avatarTapped() {
        editAvatarTapped()
    }

    @objc private func editAvatarTapped() {
        let alert = UIAlertController(title: "Change Photo", message: "Choose a photo source.", preferredStyle: .actionSheet)

        alert.addAction(UIAlertAction(title: "Take Photo", style: .default) { _ in
            self.presentImagePicker(sourceType: .camera)
        })

        alert.addAction(UIAlertAction(title: "Choose from Library", style: .default) { _ in
            self.presentImagePicker(sourceType: .photoLibrary)
        })

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        present(alert, animated: true)
    }

    private func updateEditMode() {
        navigationItem.rightBarButtonItem?.title = isEditMode ? "Done" : "Edit"

        if isEditMode {
            showEditAlert()
        }
    }

    private func showEditAlert() {
        let alert = UIAlertController(title: "Edit Profile", message: "Update your details below.", preferredStyle: .alert)

        alert.addTextField { textField in
            textField.placeholder = "Username"
            textField.text = self.usernameValueLabel.text == "Not set" ? "" : self.usernameValueLabel.text
        }

        alert.addTextField { textField in
            textField.placeholder = "Phone"
            textField.keyboardType = .phonePad
            textField.text = self.phoneValueLabel.text == "Not set" ? "" : self.phoneValueLabel.text
        }

        alert.addAction(UIAlertAction(title: "Save", style: .default) { _ in
            let username = alert.textFields?[0].text ?? ""
            let phone = alert.textFields?[1].text ?? ""
            self.saveUserInfo(username: username, phone: phone)
        })

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
            self.isEditMode = false
            self.updateEditMode()
        })

        present(alert, animated: true)
    }

    private func saveUserInfo(username: String, phone: String) {
        guard let currentUser = Auth.auth().currentUser else { return }

        let db = Firestore.firestore()
        let userRef = db.collection("users").document(currentUser.uid)

        var updateData: [String: Any] = [
            "updatedAt": Timestamp(date: Date())
        ]

        if !username.isEmpty {
            updateData["displayName"] = username
        }

        if !phone.isEmpty {
            updateData["phoneNumber"] = phone
        }

        updateData["lastLoginAt"] = Timestamp(date: Date())

        userRef.setData(updateData, merge: true) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.showAlert(title: "Save Failed", message: error.localizedDescription)
                } else {
                    self?.showAlert(title: "Saved", message: "Your profile has been updated.")
                    self?.loadUserInfo()
                }

                self?.isEditMode = false
                self?.updateEditMode()
            }
        }
    }

    private func presentImagePicker(sourceType: UIImagePickerController.SourceType) {
        guard UIImagePickerController.isSourceTypeAvailable(sourceType) else { return }

        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = self
        picker.allowsEditing = true

        present(picker, animated: true)
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    @IBAction private func editBarButtonTapped(_ sender: UIBarButtonItem) {
        editButtonTapped()
    }
}

// MARK: - UIImagePickerControllerDelegate
extension ProfileViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        picker.dismiss(animated: true)

        guard let image = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage else { return }

        avatarImageView.image = image
        uploadAvatar(image: image)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }

    private func uploadAvatar(image: UIImage) {
        guard let currentUser = Auth.auth().currentUser else {
            showAlert(title: "Error", message: "You are not signed in.")
            return
        }
        
        print("uploadAvatar: Starting avatar upload flow, userId: \(currentUser.uid)")
        
        // Show a saving indicator
//        let alert = UIAlertController(title: "Saving", message: "Saving your photo...", preferredStyle: .alert)
//        present(alert, animated: true)
        
        print("uploadAvatar: Save flow started, beginning async storage")
        
        // Save to the keychain in the background
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            print("uploadAvatar: Entered background queue, saving avatar to keychain")
            
            let success = KeychainHelper.shared.saveAvatarImage(image, forUserId: currentUser.uid, compressionQuality: 0.8)
            
            print("uploadAvatar: Avatar save finished, result: \(success)")
            
            // Close the alert and show the result on the main thread
            DispatchQueue.main.async {
                print("uploadAvatar: Returned to the main thread")
                
//                // Dismiss the current alert first
//                if alert.presentingViewController != nil {
//                    alert.dismiss(animated: false, completion: nil)
//                }
                
                // Show the result right away
                if success {
                    // Update local UI
                    self?.avatarImageView.image = image
                    self?.showAlert(title: "Success", message: "Your photo has been saved.")
                    print("uploadAvatar: Showing success alert")
                    // Update the Firestore avatar flag
                    self?.updateAvatarStatus(hasAvatar: true)
                } else {
                    self?.showAlert(title: "Save Failed", message: "The photo could not be saved locally.")
                    print("uploadAvatar: Showing failure alert")
                }
            }
        }
    }
    
    private func updateAvatarStatus(hasAvatar: Bool) {
        guard let currentUser = Auth.auth().currentUser else { return }
        
        let db = Firestore.firestore()
        db.collection("users").document(currentUser.uid).updateData([
            "hasAvatar": hasAvatar,
            "updatedAt": FieldValue.serverTimestamp()
        ]) { error in
            if let error = error {
                print("Failed to update avatar status: \(error.localizedDescription)")
            } else {
                print("Avatar status updated successfully")
            }
        }
    }
}

// MARK: - UserInfo Model
struct UserInfo {
    var displayName: String?
    var phoneNumber: String?
    var email: String?
    var hasAvatar: Bool?
    var createdAt: Date?
    var lastLoginAt: Date?
}
