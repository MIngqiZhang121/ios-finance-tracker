//
//  RegisterViewController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit

final class RegisterViewController: UIViewController {

    static let storyboardIdentifier = "RegisterViewController"

    // MARK: - IBOutlets
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var inputContainerView: UIView!
    @IBOutlet private weak var emailContainerView: UIView!
    @IBOutlet private weak var emailIconImageView: UIImageView!
    @IBOutlet private weak var emailTextField: UITextField!
    @IBOutlet private weak var passwordContainerView: UIView!
    @IBOutlet private weak var passwordIconImageView: UIImageView!
    @IBOutlet private weak var passwordTextField: UITextField!
    @IBOutlet private weak var showPasswordButton: UIButton!
    @IBOutlet private weak var confirmPasswordContainerView: UIView!
    @IBOutlet private weak var confirmPasswordIconImageView: UIImageView!
    @IBOutlet private weak var confirmPasswordTextField: UITextField!
    @IBOutlet private weak var showConfirmPasswordButton: UIButton!
    @IBOutlet private weak var registerButton: UIButton!
    @IBOutlet private weak var loginButton: UIButton!
    @IBOutlet private weak var loadingIndicator: UIActivityIndicatorView!

    // MARK: - Properties
    private let authManager = AuthManager.shared
    private let gradientLayer = CAGradientLayer()
    private var registerButtonTitle: String?

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        setupActions()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureNavigationBar(animated: animated)
    }

    // MARK: - UI Setup
    private func configureUI() {
        configureGradient()

        view.backgroundColor = .systemBackground
        scrollView.showsVerticalScrollIndicator = false
        scrollView.keyboardDismissMode = .onDrag
        scrollView.backgroundColor = .clear
        contentView.backgroundColor = .clear
        titleLabel.textColor = .white
        subtitleLabel.textColor = UIColor.white.withAlphaComponent(0.8)

        styleInputCard(inputContainerView)
        styleInputRow(emailContainerView)
        styleInputRow(passwordContainerView)
        styleInputRow(confirmPasswordContainerView)

        emailIconImageView.tintColor = .systemGray

        passwordIconImageView.tintColor = .systemGray

        confirmPasswordIconImageView.tintColor = .systemGray

        emailTextField.font = UIFont.systemFont(ofSize: 16)
        emailTextField.textColor = .label
        emailTextField.borderStyle = .none
        emailTextField.keyboardType = .emailAddress
        emailTextField.autocapitalizationType = .none
        emailTextField.autocorrectionType = .no
        emailTextField.spellCheckingType = .no
        emailTextField.returnKeyType = .next
        emailTextField.textContentType = .username
        emailTextField.delegate = self

        passwordTextField.font = UIFont.systemFont(ofSize: 16)
        passwordTextField.textColor = .label
        passwordTextField.borderStyle = .none
        passwordTextField.autocorrectionType = .no
        passwordTextField.spellCheckingType = .no
        passwordTextField.returnKeyType = .next
        passwordTextField.textContentType = .newPassword
        passwordTextField.delegate = self

        confirmPasswordTextField.font = UIFont.systemFont(ofSize: 16)
        confirmPasswordTextField.textColor = .label
        confirmPasswordTextField.borderStyle = .none
        confirmPasswordTextField.autocorrectionType = .no
        confirmPasswordTextField.spellCheckingType = .no
        confirmPasswordTextField.returnKeyType = .done
        confirmPasswordTextField.textContentType = .newPassword
        confirmPasswordTextField.delegate = self

        showPasswordButton.tintColor = .systemGray
        showPasswordButton.isSelected = !passwordTextField.isSecureTextEntry

        showConfirmPasswordButton.tintColor = .systemGray
        showConfirmPasswordButton.isSelected = !confirmPasswordTextField.isSecureTextEntry

        registerButton.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        stylePrimaryButton(registerButton)
        registerButtonTitle = registerButton.title(for: .normal)

        loginButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        loginButton.setTitleColor(.white, for: .normal)

        loadingIndicator.color = .white
        loadingIndicator.hidesWhenStopped = true
    }

    private func configureGradient() {
        gradientLayer.colors = [
            UIColor(red: 0.4, green: 0.49, blue: 0.92, alpha: 1.0).cgColor,
            UIColor(red: 0.46, green: 0.29, blue: 0.64, alpha: 1.0).cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)

        if gradientLayer.superlayer == nil {
            view.layer.insertSublayer(gradientLayer, at: 0)
        }
    }

    private func configureNavigationBar(animated: Bool) {
        navigationController?.setNavigationBarHidden(false, animated: animated)
        navigationController?.navigationBar.tintColor = .white

        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]

        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.compactAppearance = appearance
    }

    private func styleInputCard(_ containerView: UIView) {
        containerView.backgroundColor = .white
        containerView.layer.cornerRadius = 20
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOffset = CGSize(width: 0, height: 4)
        containerView.layer.shadowRadius = 12
        containerView.layer.shadowOpacity = 0.1
        containerView.layer.masksToBounds = false
    }

    private func styleInputRow(_ containerView: UIView) {
        containerView.backgroundColor = .systemGray6
        containerView.layer.cornerRadius = 12
        containerView.layer.masksToBounds = true
    }

    private func stylePrimaryButton(_ button: UIButton) {
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = UIColor(red: 0.4, green: 0.49, blue: 0.92, alpha: 1.0)
        button.layer.cornerRadius = 25
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.layer.shadowRadius = 8
        button.layer.shadowOpacity = 0.2
        button.layer.masksToBounds = false
    }

    // MARK: - Actions
    private func setupActions() {
        registerButton.addTarget(self, action: #selector(registerButtonTapped), for: .touchUpInside)
        loginButton.addTarget(self, action: #selector(loginButtonTapped), for: .touchUpInside)
        showPasswordButton.addTarget(self, action: #selector(togglePasswordVisibility), for: .touchUpInside)
        showConfirmPasswordButton.addTarget(self, action: #selector(toggleConfirmPasswordVisibility), for: .touchUpInside)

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

    @objc private func registerButtonTapped() {
        guard let email = emailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              let password = passwordTextField.text,
              let confirmPassword = confirmPasswordTextField.text else {
            showAlert(message: "Please complete all fields.")
            return
        }

        setLoading(true)

        authManager.register(email: email, password: password, confirmPassword: confirmPassword) { [weak self] result in
            DispatchQueue.main.async {
                self?.setLoading(false)

                switch result {
                case .success:
                    self?.showSuccessAlert()
                case .failure(let error):
                    self?.showAlert(message: error.localizedDescription)
                }
            }
        }
    }

    @objc private func loginButtonTapped() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func togglePasswordVisibility() {
        passwordTextField.isSecureTextEntry.toggle()
        showPasswordButton.isSelected = !passwordTextField.isSecureTextEntry
    }

    @objc private func toggleConfirmPasswordVisibility() {
        confirmPasswordTextField.isSecureTextEntry.toggle()
        showConfirmPasswordButton.isSelected = !confirmPasswordTextField.isSecureTextEntry
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue else {
            return
        }

        let keyboardHeight = keyboardFrame.cgRectValue.height
        scrollView.contentInset.bottom = keyboardHeight
        scrollView.scrollIndicatorInsets.bottom = keyboardHeight
    }

    @objc private func keyboardWillHide(notification: NSNotification) {
        scrollView.contentInset.bottom = 0
        scrollView.scrollIndicatorInsets.bottom = 0
    }

    // MARK: - Helpers
    private func setLoading(_ loading: Bool) {
        registerButton.isEnabled = !loading
        loginButton.isEnabled = !loading
        registerButton.alpha = loading ? 0.6 : 1.0

        if loading {
            loadingIndicator.startAnimating()
            registerButton.setTitle("", for: .normal)
        } else {
            loadingIndicator.stopAnimating()
            registerButton.setTitle(registerButtonTitle, for: .normal)
        }
    }

    private func showAlert(message: String) {
        let alert = UIAlertController(title: "Notice", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func showSuccessAlert() {
        let alert = UIAlertController(
            title: "Account Created",
            message: "Your account has been created. Please return to the login screen to sign in.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        present(alert, animated: true)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - UITextFieldDelegate
extension RegisterViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == emailTextField {
            passwordTextField.becomeFirstResponder()
        } else if textField == passwordTextField {
            confirmPasswordTextField.becomeFirstResponder()
        } else if textField == confirmPasswordTextField {
            registerButtonTapped()
        }

        return true
    }
}
