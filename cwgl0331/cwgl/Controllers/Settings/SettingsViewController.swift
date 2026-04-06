//
//  SettingsViewController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore

final class SettingsViewController: UIViewController {

    // MARK: - IBOutlets
    @IBOutlet private weak var settingsTableView: UITableView!
    @IBOutlet private weak var userInfoHeaderView: UIView!
    @IBOutlet private weak var userInfoCardView: UIView!
    @IBOutlet private weak var avatarImageView: UIImageView!
    @IBOutlet private weak var userNameLabel: UILabel!
    @IBOutlet private weak var userEmailLabel: UILabel!

    // MARK: - Properties
    private let settingsItems = [
        ("Categories", "folder.fill", UIColor.systemBlue),
        ("About", "info.circle.fill", UIColor.systemGray),
        ("Sign Out", "power", UIColor.systemRed)
    ]
    private var defaultAvatarImage: UIImage?

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        setupData()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateTableHeaderLayout()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadUserInfo()
    }

    private func configureUI() {
        view.backgroundColor = .systemGroupedBackground

        configureUserInfoHeader()
        configureSettingsTable()
    }

    private func configureUserInfoHeader() {
        userInfoHeaderView.backgroundColor = .clear

        userInfoCardView.backgroundColor = .systemBackground
        userInfoCardView.layer.cornerRadius = 12
        userInfoCardView.layer.shadowColor = UIColor.black.cgColor
        userInfoCardView.layer.shadowOpacity = 0.05
        userInfoCardView.layer.shadowOffset = CGSize(width: 0, height: 2)
        userInfoCardView.layer.shadowRadius = 4
        userInfoCardView.isUserInteractionEnabled = true

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(userInfoCardTapped))
        userInfoCardView.addGestureRecognizer(tapGesture)

        avatarImageView.layer.cornerRadius = 30
        avatarImageView.clipsToBounds = true
        avatarImageView.tintColor = .white
        defaultAvatarImage = avatarImageView.image
        setDefaultAvatar()

        userNameLabel.font = UIFont.boldSystemFont(ofSize: 18)
        userNameLabel.textColor = .label

        userEmailLabel.font = UIFont.systemFont(ofSize: 14)
        userEmailLabel.textColor = .systemGray
    }

    private func configureSettingsTable() {
        settingsTableView.backgroundColor = .clear
        settingsTableView.separatorStyle = .none
        settingsTableView.showsVerticalScrollIndicator = false
        settingsTableView.tableFooterView = UIView()

        if settingsTableView.tableHeaderView !== userInfoHeaderView {
            settingsTableView.tableHeaderView = userInfoHeaderView
        }
    }

    private func setupData() {
        settingsTableView.delegate = self
        settingsTableView.dataSource = self
        settingsTableView.register(SettingsTableViewCell.self, forCellReuseIdentifier: "SettingsCell")
        loadUserInfo()
    }

    private func updateTableHeaderLayout() {
        guard let headerView = settingsTableView.tableHeaderView else { return }

        let targetSize = CGSize(width: settingsTableView.bounds.width, height: UIView.layoutFittingCompressedSize.height)
        let fittingSize = headerView.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )

        guard headerView.frame.width != targetSize.width || headerView.frame.height != fittingSize.height else {
            return
        }

        var frame = headerView.frame
        frame.size.width = targetSize.width
        frame.size.height = fittingSize.height
        headerView.frame = frame
        settingsTableView.tableHeaderView = headerView
    }

    // MARK: - User Info Management
    private func loadUserInfo() {
        guard let currentUser = Auth.auth().currentUser else {
            print("No user is signed in")
            return
        }

        userEmailLabel.text = currentUser.email

        let db = Firestore.firestore()
        db.collection("users").document(currentUser.uid).getDocument { [weak self] document, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Failed to fetch user information: \(error.localizedDescription)")
                    self?.updateUIWithAuthInfo(currentUser)
                    return
                }

                if let document = document, document.exists {
                    let data = document.data() ?? [:]
                    self?.updateUIWithFirestoreData(data, authUser: currentUser)
                } else {
                    print("User document does not exist, falling back to Auth data")
                    self?.updateUIWithAuthInfo(currentUser)
                }
            }
        }
    }

    private func updateUIWithFirestoreData(_ data: [String: Any], authUser: FirebaseAuth.User) {
        if let displayName = data["displayName"] as? String, !displayName.isEmpty {
            userNameLabel.text = displayName
        } else if let authDisplayName = authUser.displayName, !authDisplayName.isEmpty {
            userNameLabel.text = authDisplayName
        } else {
            let email = authUser.email ?? "User"
            userNameLabel.text = String(email.split(separator: "@").first ?? "User")
        }

        loadAvatarFromKeychain()
    }

    private func updateUIWithAuthInfo(_ authUser: FirebaseAuth.User) {
        if let displayName = authUser.displayName, !displayName.isEmpty {
            userNameLabel.text = displayName
        } else if let email = authUser.email {
            userNameLabel.text = String(email.split(separator: "@").first ?? "User")
        } else {
            userNameLabel.text = "User"
        }

        loadAvatarFromKeychain()
    }

    private func loadAvatarFromKeychain() {
        if let avatarImage = UIImage.loadAvatarImage() {
            avatarImageView.image = avatarImage
            avatarImageView.backgroundColor = .clear
            avatarImageView.contentMode = .scaleAspectFill
        } else {
            setDefaultAvatar()
        }
    }

    private func setDefaultAvatar() {
        avatarImageView.image = defaultAvatarImage
        avatarImageView.backgroundColor = UIColor(red: 0.4, green: 0.49, blue: 0.92, alpha: 1.0)
        avatarImageView.contentMode = .scaleAspectFit
    }

    @objc private func userInfoCardTapped() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let profileVC = storyboard.instantiateViewController(
            withIdentifier: ProfileViewController.storyboardIdentifier
        ) as? ProfileViewController else {
            assertionFailure("ProfileViewController is not configured in Main.storyboard.")
            return
        }

        navigationController?.pushViewController(profileVC, animated: true)
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate
extension SettingsViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        settingsItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SettingsCell", for: indexPath) as! SettingsTableViewCell
        let item = settingsItems[indexPath.row]
        cell.configure(title: item.0, iconName: item.1, iconColor: item.2)
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        60
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        switch indexPath.row {
        case 0:
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            guard let categoryManagementVC = storyboard.instantiateViewController(
                withIdentifier: CategoryManagementViewController.storyboardIdentifier
            ) as? CategoryManagementViewController else {
                assertionFailure("CategoryManagementViewController is not configured in Main.storyboard.")
                return
            }

            navigationController?.pushViewController(categoryManagementVC, animated: true)
        case 1:
            showAboutAppAlert()
        case 2:
            showLogoutAlert()
        default:
            break
        }
    }

    private func showAboutAppAlert() {
        let alert = UIAlertController(
            title: "About Finance Tracker",
            message: """
            Finance Tracker v1.0

            A simple personal finance app that helps you:
            • track income and expenses
            • organize spending categories
            • manage merchant records
            • review spending trends

            Your data is stored securely in the cloud.
            Thanks for using Finance Tracker.

            © 2025 Finance Tracker Team
            """,
            preferredStyle: .alert
        )

        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func showLogoutAlert() {
        let alert = UIAlertController(
            title: "Sign Out",
            message: "Are you sure you want to sign out?",
            preferredStyle: .alert
        )

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Sign Out", style: .destructive) { _ in
            AuthManager.shared.logout()
            NotificationCenter.default.post(name: .userDidLogout, object: nil)
        })

        present(alert, animated: true)
    }
}

// MARK: - SettingsTableViewCell
class SettingsTableViewCell: UITableViewCell {

    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    private let arrowImageView = UIImageView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
        setupConstraints()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        backgroundColor = UIColor.systemBackground
        layer.cornerRadius = 12
        layer.masksToBounds = true

        iconImageView.contentMode = .scaleAspectFit
        iconImageView.tintColor = UIColor.white
        iconImageView.backgroundColor = UIColor.systemBlue
        iconImageView.layer.cornerRadius = 8
        iconImageView.clipsToBounds = true

        titleLabel.font = UIFont.systemFont(ofSize: 16)
        titleLabel.textColor = UIColor.label

        arrowImageView.image = UIImage(systemName: "chevron.right")
        arrowImageView.tintColor = UIColor.systemGray3
        arrowImageView.contentMode = .scaleAspectFit

        contentView.addSubview(iconImageView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(arrowImageView)
    }

    private func setupConstraints() {
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        arrowImageView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            iconImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            iconImageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 28),
            iconImageView.heightAnchor.constraint(equalToConstant: 28),

            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 15),
            titleLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: arrowImageView.leadingAnchor, constant: -10),

            arrowImageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            arrowImageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            arrowImageView.widthAnchor.constraint(equalToConstant: 12),
            arrowImageView.heightAnchor.constraint(equalToConstant: 12)
        ])
    }

    func configure(title: String, iconName: String, iconColor: UIColor) {
        titleLabel.text = title
        iconImageView.image = UIImage(systemName: iconName)
        iconImageView.backgroundColor = iconColor
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        contentView.frame = contentView.frame.inset(by: UIEdgeInsets(top: 4, left: 20, bottom: 4, right: 20))
        contentView.layer.cornerRadius = 12
        contentView.layer.masksToBounds = true

        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.05
        layer.shadowOffset = CGSize(width: 0, height: 2)
        layer.shadowRadius = 4
        layer.masksToBounds = false
    }
}
