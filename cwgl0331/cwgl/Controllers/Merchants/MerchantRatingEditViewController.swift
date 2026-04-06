//
//  MerchantRatingEditViewController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit

protocol MerchantRatingEditDelegate: AnyObject {
    func didUpdateMerchantRating(_ merchant: Merchant)
}

final class MerchantRatingEditViewController: UIViewController {

    static let storyboardIdentifier = "MerchantRatingEditViewController"

    // MARK: - IBOutlets
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var merchantNameLabel: UILabel!
    @IBOutlet private weak var ratingContainerView: UIView!
    @IBOutlet private weak var verdictContainerView: UIView!
    @IBOutlet private weak var verdictSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var prosContainerView: UIView!
    @IBOutlet private weak var prosTextView: UITextView!
    @IBOutlet private weak var prosPlaceholderLabel: UILabel!
    @IBOutlet private weak var consContainerView: UIView!
    @IBOutlet private weak var consTextView: UITextView!
    @IBOutlet private weak var consPlaceholderLabel: UILabel!
    @IBOutlet private weak var tipsContainerView: UIView!
    @IBOutlet private weak var tipsTextView: UITextView!
    @IBOutlet private weak var tipsPlaceholderLabel: UILabel!
    @IBOutlet private weak var rawNotesContainerView: UIView!
    @IBOutlet private weak var rawNotesTextView: UITextView!
    @IBOutlet private weak var rawNotesPlaceholderLabel: UILabel!
    @IBOutlet private weak var categoryContainerView: UIView!
    @IBOutlet private weak var categoryTextField: UITextField!
    @IBOutlet private weak var saveButton: UIButton!
    @IBOutlet private weak var loadingIndicator: UIActivityIndicatorView!

    // MARK: - Properties
    weak var delegate: MerchantRatingEditDelegate?

    private var merchant: Merchant?
    private var currentRating = 0
    private var saveButtonTitle = ""
    private var starButtons: [UIButton] = []

    func configure(with merchant: Merchant) {
        self.merchant = merchant
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        setupActions()
        populateData()
    }

    private func configureUI() {
        view.backgroundColor = .systemGroupedBackground
        title = "Edit Merchant Review"
        scrollView.showsVerticalScrollIndicator = false
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelTapped)
        )

        saveButtonTitle = saveButton.title(for: .normal) ?? "Save Review"

        [
            ratingContainerView,
            verdictContainerView,
            prosContainerView,
            consContainerView,
            tipsContainerView,
            rawNotesContainerView,
            categoryContainerView
        ].forEach { styleCard($0) }

        [prosTextView, consTextView, tipsTextView, rawNotesTextView].forEach { styleTextView($0) }
        applyTextViewHeightConstraints()

        starButtons = resolveStarButtons()
        starButtons.forEach { button in
            button.configuration = nil
            button.backgroundColor = .clear
            button.tintColor = .systemGray3
            button.setTitle(nil, for: .normal)
            button.setTitle(nil, for: .selected)
            button.setPreferredSymbolConfiguration(
                UIImage.SymbolConfiguration(pointSize: 28, weight: .regular),
                forImageIn: .normal
            )
        }

        merchantNameLabel.font = UIFont.systemFont(ofSize: 18)
        merchantNameLabel.textColor = .secondaryLabel
        merchantNameLabel.numberOfLines = 0
        merchantNameLabel.textAlignment = .center

        categoryTextField.font = UIFont.systemFont(ofSize: 16)
        categoryTextField.borderStyle = .roundedRect
        categoryTextField.backgroundColor = .systemGray6

        saveButton.layer.cornerRadius = 14
        saveButton.backgroundColor = .systemBlue
        saveButton.setTitleColor(.white, for: .normal)
        saveButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)

        loadingIndicator.hidesWhenStopped = true
        hidePlaceholderLabels()
        updateStarButtons()
        updatePlaceholderVisibility()
    }

    private func styleCard(_ cardView: UIView) {
        cardView.backgroundColor = .systemBackground
        cardView.layer.cornerRadius = 16
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.06
        cardView.layer.shadowOffset = CGSize(width: 0, height: 2)
        cardView.layer.shadowRadius = 6
    }

    private func styleTextView(_ textView: UITextView?) {
        textView?.font = UIFont.systemFont(ofSize: 16)
        textView?.backgroundColor = .systemGray6
        textView?.layer.cornerRadius = 10
        textView?.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
    }

    private func applyTextViewHeightConstraints() {
        [prosTextView, consTextView, tipsTextView, rawNotesTextView].forEach { textView in
            guard let textView else { return }

            if !textView.constraints.contains(where: {
                $0.firstAttribute == .height && $0.relation == .equal
            }) {
                textView.heightAnchor.constraint(equalToConstant: 80).isActive = true
            }
        }
    }

    private func placeholderText(for textView: UITextView) -> String {
        if textView === prosTextView {
            return "Add the merchant's strengths..."
        }
        if textView === consTextView {
            return "Add the merchant's drawbacks..."
        }
        if textView === tipsTextView {
            return "Add practical tips..."
        }
        return "Write a detailed review..."
    }

    private func hidePlaceholderLabels() {
        [prosPlaceholderLabel, consPlaceholderLabel, tipsPlaceholderLabel, rawNotesPlaceholderLabel].forEach {
            $0?.isHidden = true
        }
    }

    private func isShowingPlaceholder(in textView: UITextView) -> Bool {
        textView.textColor == .placeholderText && textView.text == placeholderText(for: textView)
    }

    private func setText(_ text: String?, on textView: UITextView) {
        let trimmedText = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmedText.isEmpty {
            textView.text = placeholderText(for: textView)
            textView.textColor = .placeholderText
        } else {
            textView.text = text
            textView.textColor = .label
        }
    }

    private func textContent(from textView: UITextView) -> String {
        guard !isShowingPlaceholder(in: textView) else { return "" }
        return textView.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func setupActions() {
        [prosTextView, consTextView, tipsTextView, rawNotesTextView].forEach {
            $0?.delegate = self
        }

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }

    private func populateData() {
        guard let merchant else { return }

        merchantNameLabel.text = merchant.merchantDisplayName
        currentRating = merchant.note.rating ?? 0
        updateStarButtons()

        if let verdict = merchant.note.verdict {
            switch verdict {
            case .recommended:
                verdictSegmentedControl.selectedSegmentIndex = 0
            case .neutral:
                verdictSegmentedControl.selectedSegmentIndex = 1
            case .avoid:
                verdictSegmentedControl.selectedSegmentIndex = 2
            }
        } else {
            verdictSegmentedControl.selectedSegmentIndex = 1
        }

        setText(merchant.note.pros.joined(separator: "\n"), on: prosTextView)
        setText(merchant.note.cons.joined(separator: "\n"), on: consTextView)
        setText(merchant.note.tips.joined(separator: "\n"), on: tipsTextView)
        setText(merchant.note.raw, on: rawNotesTextView)
        categoryTextField.text = merchant.note.category

        updatePlaceholderVisibility()
    }

    private func updateStarButtons() {
        starButtons.forEach { button in
            let isSelected = button.tag <= currentRating
            let image = UIImage(systemName: isSelected ? "star.fill" : "star")
            button.isSelected = isSelected
            button.tintColor = isSelected ? .systemYellow : .systemGray3
            button.setImage(image, for: .normal)
            button.setImage(image, for: .selected)
        }
    }

    private func resolveStarButtons() -> [UIButton] {
        findButtons(in: ratingContainerView)
            .filter { $0.tag > 0 }
            .sorted { $0.tag < $1.tag }
    }

    private func findButtons(in view: UIView) -> [UIButton] {
        var buttons: [UIButton] = []

        for subview in view.subviews {
            if let button = subview as? UIButton {
                buttons.append(button)
            }

            buttons.append(contentsOf: findButtons(in: subview))
        }

        return buttons
    }

    private func updatePlaceholderVisibility() {
        hidePlaceholderLabels()
    }

    private func setLoadingState(_ isLoading: Bool) {
        saveButton.isEnabled = !isLoading

        if isLoading {
            loadingIndicator.startAnimating()
            saveButton.setTitle("", for: .normal)
        } else {
            loadingIndicator.stopAnimating()
            saveButton.setTitle(saveButtonTitle, for: .normal)
        }
    }

    @IBAction private func starButtonTapped(_ sender: UIButton) {
        currentRating = sender.tag
        updateStarButtons()
    }

    @IBAction private func saveButtonTapped(_ sender: UIButton) {
        guard var merchant else { return }

        setLoadingState(true)

        var updatedNote = merchant.note
        updatedNote.rating = currentRating > 0 ? currentRating : nil

        switch verdictSegmentedControl.selectedSegmentIndex {
        case 0:
            updatedNote.verdict = .recommended
        case 1:
            updatedNote.verdict = .neutral
        case 2:
            updatedNote.verdict = .avoid
        default:
            updatedNote.verdict = nil
        }

        updatedNote.pros = textLines(from: prosTextView)
        updatedNote.cons = textLines(from: consTextView)
        updatedNote.tips = textLines(from: tipsTextView)
        let rawNotes = textContent(from: rawNotesTextView)
        updatedNote.raw = rawNotes.isEmpty ? nil : rawNotes
        updatedNote.category = categoryTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? categoryTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
            : nil

        merchant.note = updatedNote
        merchant.updatedAt = Date()

        DataManager.shared.updateMerchant(merchant) { [weak self] result in
            DispatchQueue.main.async {
                self?.setLoadingState(false)

                switch result {
                case .success:
                    self?.merchant = merchant
                    self?.delegate?.didUpdateMerchantRating(merchant)
                    self?.showSuccessAlert()
                case .failure(let error):
                    self?.showErrorAlert("Failed to save: \(error.localizedDescription)")
                }
            }
        }
    }

    private func textLines(from textView: UITextView) -> [String] {
        textContent(from: textView)
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    @objc private func cancelTapped() {
        dismiss(animated: true)
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    private func showSuccessAlert() {
        let alert = UIAlertController(title: "Saved", message: "The merchant review has been updated.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.dismiss(animated: true)
        })
        present(alert, animated: true)
    }

    private func showErrorAlert(_ message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UITextViewDelegate
extension MerchantRatingEditViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        updatePlaceholderVisibility()
    }

    func textViewDidBeginEditing(_ textView: UITextView) {
        if isShowingPlaceholder(in: textView) {
            textView.text = nil
            textView.textColor = .label
        }
        updatePlaceholderVisibility()
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            setText(nil, on: textView)
        }
        updatePlaceholderVisibility()
    }
}
