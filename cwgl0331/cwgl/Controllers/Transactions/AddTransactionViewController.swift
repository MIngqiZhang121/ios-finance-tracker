//
//  AddTransactionViewController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit
import FirebaseAuth

class AddTransactionViewController: UIViewController {

    static let storyboardIdentifier = "AddTransactionViewController"

    // MARK: - IBOutlets
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var typeSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var amountContainer: UIView!
    @IBOutlet private weak var currencyLabel: UILabel!
    @IBOutlet private weak var amountTextField: UITextField!
    @IBOutlet private weak var categoryContainer: UIView!
    @IBOutlet private weak var categoryLabel: UILabel!
    @IBOutlet private weak var categoryCollectionView: UICollectionView!
    @IBOutlet private weak var merchantContainer: UIView!
    @IBOutlet private weak var merchantTextField: UITextField!
    @IBOutlet private weak var merchantTableView: UITableView!
    @IBOutlet private weak var merchantTableViewHeightConstraint: NSLayoutConstraint!
    @IBOutlet private weak var historyMerchantButton: UIButton!
    @IBOutlet private weak var dateContainer: UIView!
    @IBOutlet private weak var dateTextField: UITextField!
    @IBOutlet private weak var noteContainer: UIView!
    @IBOutlet private weak var noteTextView: UITextView!
    @IBOutlet private weak var saveButton: UIButton!
    @IBOutlet private weak var loadingIndicator: UIActivityIndicatorView!

    // MARK: - Properties
    private let notePlaceholderText = "Notes (optional)"
    private let datePicker = UIDatePicker()
    private var selectedTransactionType: Transaction.TransactionType = .expense
    private var categories: [Category] = []
    private var selectedCategory: Category?
    private var merchants: [Merchant] = []
    private var filteredMerchants: [Merchant] = []
    private var selectedMerchant: Merchant?
    private var isMerchantTableVisible = false
    private var saveButtonTitle = ""
    
    // Edit mode state
    var isEditMode: Bool = false
    var transactionToEdit: Transaction?

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        setupActions()
        loadCategories()
        loadMerchants()

        if isEditMode {
            populateEditData()
        }
    }

    // MARK: - UI Setup
    private func configureUI() {
        view.backgroundColor = UIColor.systemBackground
        title = isEditMode ? "Edit Transaction" : "Add Transaction"
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelTapped)
        )
        scrollView.showsVerticalScrollIndicator = false
        typeSegmentedControl.selectedSegmentIndex = 0
        typeSegmentedControl.backgroundColor = UIColor.systemGray6
        typeSegmentedControl.selectedSegmentTintColor = UIColor.systemBlue
        typeSegmentedControl.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)

        setupAmountContainer()
        setupCategoryContainer()
        setupMerchantContainer()
        setupDateContainer()
        setupNoteContainer()
        setupSaveButton()
        saveButtonTitle = currentSaveButtonTitle()
    }

    private func setupAmountContainer() {
        amountContainer.backgroundColor = UIColor.systemBackground
        amountContainer.layer.cornerRadius = 12
        amountContainer.layer.shadowColor = UIColor.black.cgColor
        amountContainer.layer.shadowOffset = CGSize(width: 0, height: 2)
        amountContainer.layer.shadowRadius = 4
        amountContainer.layer.shadowOpacity = 0.1

        currencyLabel.font = UIFont.systemFont(ofSize: 32, weight: .medium)
        currencyLabel.textColor = UIColor.systemBlue

        amountTextField.placeholder = "0.00"
        amountTextField.font = UIFont.systemFont(ofSize: 32, weight: .medium)
        amountTextField.textColor = UIColor.label
        amountTextField.keyboardType = .decimalPad
        amountTextField.textAlignment = .left
    }

    private func setupCategoryContainer() {
        categoryContainer.backgroundColor = UIColor.systemBackground
        categoryContainer.layer.cornerRadius = 12
        categoryContainer.layer.shadowColor = UIColor.black.cgColor
        categoryContainer.layer.shadowOffset = CGSize(width: 0, height: 2)
        categoryContainer.layer.shadowRadius = 4
        categoryContainer.layer.shadowOpacity = 0.1

        categoryLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        categoryLabel.textColor = UIColor.label
        categoryCollectionView.backgroundColor = UIColor.clear
        categoryCollectionView.showsHorizontalScrollIndicator = false
        categoryCollectionView.delegate = self
        categoryCollectionView.dataSource = self
        categoryCollectionView.register(CategoryCollectionViewCell.self, forCellWithReuseIdentifier: "CategoryCell")
    }

    private func setupMerchantContainer() {
        merchantContainer.backgroundColor = UIColor.systemBackground
        merchantContainer.layer.cornerRadius = 12
        merchantContainer.layer.shadowColor = UIColor.black.cgColor
        merchantContainer.layer.shadowOffset = CGSize(width: 0, height: 2)
        merchantContainer.layer.shadowRadius = 4
        merchantContainer.layer.shadowOpacity = 0.1

        merchantTextField.placeholder = "Select or enter a merchant (optional)"
        merchantTextField.font = UIFont.systemFont(ofSize: 16)
        merchantTextField.borderStyle = .none
        merchantTextField.delegate = self
        merchantTextField.addTarget(self, action: #selector(merchantTextFieldChanged), for: .editingChanged)

        let merchantIcon = UIImageView(image: UIImage(systemName: "storefront"))
        merchantIcon.translatesAutoresizingMaskIntoConstraints = false
        merchantIcon.tintColor = UIColor.systemGray
        merchantIcon.contentMode = .scaleAspectFit

        let iconContainer = UIView()
        iconContainer.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.addSubview(merchantIcon)

        NSLayoutConstraint.activate([
            merchantIcon.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            merchantIcon.centerYAnchor.constraint(equalTo: iconContainer.centerYAnchor),
            merchantIcon.widthAnchor.constraint(equalToConstant: 20),
            merchantIcon.heightAnchor.constraint(equalToConstant: 20),
            iconContainer.widthAnchor.constraint(equalToConstant: 30),
            iconContainer.heightAnchor.constraint(equalToConstant: 30)
        ])

        merchantTextField.leftView = iconContainer
        merchantTextField.leftViewMode = .always
        merchantTableView.backgroundColor = UIColor.systemBackground
        merchantTableView.layer.cornerRadius = 8
        merchantTableView.layer.borderWidth = 1
        merchantTableView.layer.borderColor = UIColor.systemGray4.cgColor
        merchantTableView.separatorStyle = .singleLine
        merchantTableView.delegate = self
        merchantTableView.dataSource = self
        merchantTableView.isHidden = true
        merchantTableViewHeightConstraint.constant = 0

        historyMerchantButton.setTitleColor(.systemBlue, for: .normal)
        historyMerchantButton.titleLabel?.font = UIFont.systemFont(ofSize: 14)
        historyMerchantButton.backgroundColor = UIColor.systemGray6
        historyMerchantButton.layer.cornerRadius = 6
        historyMerchantButton.addTarget(self, action: #selector(historyMerchantButtonTapped), for: .touchUpInside)
    }

    private func setupDateContainer() {
        dateContainer.backgroundColor = UIColor.systemBackground
        dateContainer.layer.cornerRadius = 12
        dateContainer.layer.shadowColor = UIColor.black.cgColor
        dateContainer.layer.shadowOffset = CGSize(width: 0, height: 2)
        dateContainer.layer.shadowRadius = 4
        dateContainer.layer.shadowOpacity = 0.1

        dateTextField.placeholder = "Select date"
        dateTextField.font = UIFont.systemFont(ofSize: 16)
        dateTextField.borderStyle = .none
        let dateIcon = UIImageView(image: UIImage(systemName: "calendar"))
        dateIcon.tintColor = UIColor.systemGray
        dateTextField.leftView = dateIcon
        dateTextField.leftViewMode = .always

        datePicker.datePickerMode = .date
        datePicker.preferredDatePickerStyle = .wheels
        datePicker.locale = DisplayText.englishLocale
        dateTextField.inputView = datePicker

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = DisplayText.englishLocale
        dateTextField.text = formatter.string(from: Date())
    }

    private func setupNoteContainer() {
        noteContainer.backgroundColor = UIColor.systemBackground
        noteContainer.layer.cornerRadius = 12
        noteContainer.layer.shadowColor = UIColor.black.cgColor
        noteContainer.layer.shadowOffset = CGSize(width: 0, height: 2)
        noteContainer.layer.shadowRadius = 4
        noteContainer.layer.shadowOpacity = 0.1

        noteTextView.font = UIFont.systemFont(ofSize: 16)
        noteTextView.backgroundColor = UIColor.clear
        noteTextView.layer.cornerRadius = 8
        noteTextView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        noteTextView.text = notePlaceholderText
        noteTextView.textColor = UIColor.placeholderText
        noteTextView.delegate = self
    }

    private func setupSaveButton() {
        saveButton.setTitle(currentSaveButtonTitle(), for: .normal)
        saveButton.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        saveButton.backgroundColor = UIColor.systemBlue
        saveButton.setTitleColor(.white, for: .normal)
        saveButton.layer.cornerRadius = 12
        saveButton.layer.shadowColor = UIColor.systemBlue.cgColor
        saveButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        saveButton.layer.shadowRadius = 8
        saveButton.layer.shadowOpacity = 0.3
        loadingIndicator.hidesWhenStopped = true
    }

    // MARK: - Actions
    private func setupActions() {
        typeSegmentedControl.addTarget(self, action: #selector(transactionTypeChanged), for: .valueChanged)
        saveButton.addTarget(self, action: #selector(saveTransaction), for: .touchUpInside)
        datePicker.addTarget(self, action: #selector(dateChanged), for: .valueChanged)

        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let doneButton = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(dismissKeyboard))
        toolbar.setItems([doneButton], animated: false)
        amountTextField.inputAccessoryView = toolbar

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(hideMerchantTable))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }

    private func currentSaveButtonTitle() -> String {
        isEditMode ? "Update Transaction" : "Save Transaction"
    }
    
    @objc private func transactionTypeChanged() {
        selectedTransactionType = typeSegmentedControl.selectedSegmentIndex == 0 ? .expense : .income
        loadCategories()
    }
    
    @objc private func cancelTapped() {
        dismiss(animated: true)
    }
    
    @objc private func saveTransaction() {
        guard validateInput() else { return }
        
        setLoadingState(true)
        
        print("💾 Starting transaction save")
        
        if isEditMode {
            // Edit mode: update the current transaction
            guard let transactionToEdit = transactionToEdit else { return }
            
            var updatedTransaction = createTransaction()
            updatedTransaction.id = transactionToEdit.id
            updatedTransaction.createdAt = transactionToEdit.createdAt
            updatedTransaction.updatedAt = Date()
            
            print("✏️ Edit mode: updating transaction ID: \(transactionToEdit.id ?? "unknown")")
            
            DataManager.shared.updateTransaction(updatedTransaction) { [weak self] result in
                DispatchQueue.main.async {
                    self?.setLoadingState(false)
                    
                    switch result {
                    case .success:
                        print("✅ Transaction updated successfully")
                        // On success, update merchant stats and recent transactions
                        if let merchantName = updatedTransaction.merchantName,
                           let merchant = self?.findExistingMerchant(name: merchantName),
                           let transactionId = updatedTransaction.id,
                           let categoryName = updatedTransaction.categoryName {
                            print("🔄 Updating merchant statistics and recent transactions: \(merchantName)")
                                                    
                            // Update merchant recent transactions
                            self?.updateMerchantRecentTransactions(
                                merchant: merchant,
                                transactionId: transactionId,
                                amount: updatedTransaction.amount,
                                date: updatedTransaction.date,
                                categoryName: categoryName
                            )
                        }
                        self?.showSuccessAlert()
                    case .failure(let error):
                        print("❌ Transaction update failed: \(error.localizedDescription)")
                        self?.showErrorAlert(error.localizedDescription)
                    }
                }
            }
        } else {
            // Add mode: create a new transaction
            let transaction = createTransaction()
            
            print("➕ Add mode: creating a new transaction, merchant: \(transaction.merchantName ?? "none")")
            
            DataManager.shared.addTransaction(transaction) { [weak self] result in
                DispatchQueue.main.async {
                    self?.setLoadingState(false)
                    
                    switch result {
                    case .success(let transactionId):
                        print("✅ Transaction created successfully, ID: \(transactionId)")
                        // After save, handle merchant updates
                        if let merchantName = transaction.merchantName, !merchantName.isEmpty {
                            print("🏪 Handling merchant flow: \(merchantName)")
                            if let merchant = self?.selectedMerchant {
                                print("📝 Using the selected merchant: \(merchant.merchantDisplayName)")
                                
                                // Update merchant recent transactions
                                if let categoryName = transaction.categoryName {
                                    self?.updateMerchantRecentTransactions(
                                        merchant: merchant,
                                        transactionId: transactionId,
                                        amount: transaction.amount,
                                        date: transaction.date,
                                        categoryName: categoryName
                                    )
                                }
                            } else {
                                // Check for an existing merchant with the same name
                                if let existingMerchant = self?.findExistingMerchant(name: merchantName) {
                                    print("🔍 Found an existing merchant: \(existingMerchant.merchantDisplayName)")
                                                                        
                                    // Update merchant recent transactions
                                    if let categoryName = transaction.categoryName {
                                        self?.updateMerchantRecentTransactions(
                                            merchant: existingMerchant,
                                            transactionId: transactionId,
                                            amount: transaction.amount,
                                            date: transaction.date,
                                            categoryName: categoryName
                                        )
                                    }
                                } else {
                                    print("🆕 A new merchant needs to be created: \(merchantName)")
                                    // Create a new merchant if needed
                                    if let categoryName = transaction.categoryName {
                                        self?.createNewMerchant(
                                            name: merchantName,
                                            amount: transaction.amount,
                                            date: transaction.date,
                                            transactionId: transactionId,
                                            categoryName: categoryName
                                        )
                                    }
                                }
                            }
                        }
                        self?.showSuccessAlert()
                    case .failure(let error):
                        print("❌ Transaction creation failed: \(error.localizedDescription)")
                        self?.showErrorAlert(error.localizedDescription)
                    }
                }
            }
        }
    }
    
    @objc private func dateChanged() {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = DisplayText.englishLocale
        dateTextField.text = formatter.string(from: datePicker.date)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc private func historyMerchantButtonTapped() {
        showMerchantSelectionAlert()
    }
    
    private func showMerchantSelectionAlert() {
        let alertController = UIAlertController(title: "Choose Merchant", message: nil, preferredStyle: .actionSheet)
        
        // Add all merchant actions
        for merchant in merchants {
            let action = UIAlertAction(title: merchant.name, style: .default) { [weak self] _ in
                self?.selectMerchant(merchant)
            }
            alertController.addAction(action)
        }
        
        // Add a cancel action
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        alertController.addAction(cancelAction)
        
        // Set the popover anchor on iPad
        if let popover = alertController.popoverPresentationController {
            popover.sourceView = historyMerchantButton
            popover.sourceRect = historyMerchantButton.bounds
        }
        
        present(alertController, animated: true, completion: nil)
    }
    
    private func selectMerchant(_ merchant: Merchant) {
        selectedMerchant = merchant
        merchantTextField.text = merchant.name
        showMerchantTable(false)
    }
    
    // MARK: - Data Loading
    
    private func loadCategories() {
        DataManager.shared.fetchCategories { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let categories):
                    self?.categories = categories
                    self?.categoryCollectionView.reloadData()
                    
                    // Initialize defaults if no categories exist
                    if categories.isEmpty {
                        self?.initializeDefaultCategories()
                    }
                case .failure(let error):
                    self?.showErrorAlert("Failed to load categories: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func initializeDefaultCategories() {
        DataManager.shared.initializeDefaultCategories { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    self?.loadCategories()
                case .failure(let error):
                    self?.showErrorAlert("Failed to initialize categories: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func loadMerchants() {
        DataManager.shared.fetchMerchants { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let merchants):
                    self?.merchants = merchants
                    // Keep `filteredMerchants` in sync
                    if self?.merchantTextField.text?.isEmpty != false {
                        self?.filteredMerchants = merchants
                    }
                case .failure(let error):
                    print("Failed to load merchants: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func validateInput() -> Bool {
        guard let amountText = amountTextField.text,
              !amountText.isEmpty,
              let amount = Double(amountText),
              amount > 0 else {
            showErrorAlert("Please enter a valid amount.")
            return false
        }
        
        guard selectedCategory != nil else {
            showErrorAlert("Please choose a category.")
            return false
        }
        
        return true
    }
    
    private func createTransaction() -> Transaction {
        let amount = Double(amountTextField.text ?? "0") ?? 0
        let merchantName = selectedMerchant?.merchantDisplayName ?? merchantTextField.text
        let note = noteTextView.text == notePlaceholderText ? nil : noteTextView.text
        
        let transaction = Transaction(
            userId: Auth.auth().currentUser?.uid ?? "",
            amount: amount,
            type: selectedTransactionType,
            categoryId: selectedCategory?.id ?? "",
            categoryName: selectedCategory?.displayName ?? "",
            merchantName: merchantName?.isEmpty == false ? merchantName : nil,
            description: note,
            date: datePicker.date
        )
        
        return transaction
    }
    
    private func findExistingMerchant(name: String) -> Merchant? {
        let normalizedName = name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        return merchants.first { merchant in
            let merchantName = merchant.merchantDisplayName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            return merchantName == normalizedName
        }
    }
        
    private func updateMerchantRecentTransactions(merchant: Merchant, transactionId: String, amount: Double, date: Date, categoryName: String) {
        guard let merchantId = merchant.id else {
            print("Merchant ID is empty, unable to update recent transactions")
            return
        }
        
        // Get the category ID and transaction type
        let categoryId = selectedCategory?.id ?? "default"
        let transactionType = selectedTransactionType
        
        DataManager.shared.updateMerchantRecentTransactions(
            merchantId: merchantId,
            transactionId: transactionId,
            amount: amount,
            date: date,
            categoryName: categoryName,
            categoryId: categoryId,
            type: transactionType
        ) { result in
            switch result {
            case .success:
                print("Merchant recent transactions updated successfully")
            case .failure(let error):
                print("Failed to update merchant recent transactions: \(error.localizedDescription)")
            }
        }
    }
    
    private func createNewMerchant(name: String, amount: Double, date: Date, transactionId: String, categoryName: String) {
        let merchantKey = name.lowercased().replacingOccurrences(of: " ", with: "")
        
        var note = MerchantNote()
        note.category = "Other"
        
        let merchant = Merchant(
            userId: Auth.auth().currentUser?.uid ?? "",
            merchantKey: merchantKey,
            merchantDisplayName: name,
            note: note
        )
        
        print("🏪 Starting new merchant creation: \(name)")
        
        DataManager.shared.addMerchant(merchant) { [weak self] result in
            switch result {
            case .success(let merchantId):
                print("✅ New merchant created successfully, ID: \(merchantId)")
                // Use the returned ID to update stats and recent items
                var merchantWithId = merchant
                merchantWithId.id = merchantId                
                // Update merchant recent transactions
                self?.updateMerchantRecentTransactions(
                    merchant: merchantWithId,
                    transactionId: transactionId,
                    amount: amount,
                    date: date,
                    categoryName: categoryName
                )
                
                // Reload merchants to include the new one
                self?.loadMerchants()
            case .failure(let error):
                print("❌ Failed to create a new merchant: \(error.localizedDescription)")
            }
        }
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
    
    private func showSuccessAlert() {
        let alert = UIAlertController(title: "Success", message: "The transaction has been saved.", preferredStyle: .alert)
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
    
    // MARK: - Edit Mode Support
    
    private func populateEditData() {
        guard let transaction = transactionToEdit else { return }
        
        // Set transaction type
        selectedTransactionType = transaction.type
        typeSegmentedControl.selectedSegmentIndex = transaction.type == .expense ? 0 : 1
        
        // Set amount
        amountTextField.text = String(format: "%.2f", transaction.amount)
        
        // Set merchant name
        if let merchantName = transaction.merchantName {
            merchantTextField.text = merchantName
            // Try to find a matching merchant
            selectedMerchant = merchants.first { $0.merchantDisplayName == merchantName }
        }
        
        // Set date
        datePicker.date = transaction.date
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = DisplayText.englishLocale
        dateTextField.text = formatter.string(from: transaction.date)
        
        // Set note
        if let description = transaction.description, !description.isEmpty {
            noteTextView.text = description
            noteTextView.textColor = UIColor.label
        }
        
        // Set the category after categories load
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.selectCategoryForEdit(categoryId: transaction.categoryId)
        }
    }
    
    private func selectCategoryForEdit(categoryId: String) {
        if let categoryIndex = categories.firstIndex(where: { $0.id == categoryId }) {
            selectedCategory = categories[categoryIndex]
            categoryCollectionView.reloadData()
            
            // Scroll to the selected category
            let indexPath = IndexPath(item: categoryIndex, section: 0)
            categoryCollectionView.selectItem(at: indexPath, animated: false, scrollPosition: .centeredHorizontally)
        }
    }
}

// MARK: - UICollectionViewDataSource & UICollectionViewDelegate

extension AddTransactionViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return categories.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "CategoryCell", for: indexPath) as! CategoryCollectionViewCell
        let category = categories[indexPath.item]
        cell.configure(with: category, isSelected: selectedCategory?.id == category.id)
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        selectedCategory = categories[indexPath.item]
        collectionView.reloadData()
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 80, height: 60)
    }
}

// MARK: - UITextViewDelegate

extension AddTransactionViewController: UITextViewDelegate {
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.text == notePlaceholderText {
            textView.text = ""
            textView.textColor = UIColor.label
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            textView.text = notePlaceholderText
            textView.textColor = UIColor.placeholderText
        }
    }
}

// MARK: - CategoryCollectionViewCell

class CategoryCollectionViewCell: UICollectionViewCell {
    
    private let iconLabel = UILabel()
    private let nameLabel = UILabel()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        backgroundColor = UIColor.systemGray6
        layer.cornerRadius = 8
        
        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        iconLabel.font = UIFont.systemFont(ofSize: 20)
        iconLabel.textAlignment = .center
        addSubview(iconLabel)
        
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.font = UIFont.systemFont(ofSize: 12)
        nameLabel.textAlignment = .center
        nameLabel.textColor = UIColor.label
        addSubview(nameLabel)
        
        NSLayoutConstraint.activate([
            iconLabel.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            iconLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            
            nameLabel.topAnchor.constraint(equalTo: iconLabel.bottomAnchor, constant: 4),
            nameLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            nameLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            nameLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4)
        ])
    }
    
    func configure(with category: Category, isSelected: Bool) {
        iconLabel.text = category.icon
        nameLabel.text = category.displayName
        
        if isSelected {
            backgroundColor = UIColor.systemBlue
            nameLabel.textColor = UIColor.white
        } else {
            backgroundColor = UIColor.systemGray6
            nameLabel.textColor = UIColor.label
        }
    }
}

// MARK: - Merchant TextField Methods

extension AddTransactionViewController {
    
    @objc private func merchantTextFieldChanged() {
        let searchText = merchantTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        if searchText.isEmpty {
            filteredMerchants = merchants
            hideMerchantTable()
        } else {
            filteredMerchants = merchants.filter { merchant in
                merchant.merchantDisplayName.localizedCaseInsensitiveContains(searchText)
            }
            showMerchantTable(true)
        }
        
        // Keep UI updates on the main thread
        DispatchQueue.main.async { [weak self] in
            self?.merchantTableView.reloadData()
        }
    }
    
    @objc private func hideMerchantTable() {
        showMerchantTable(false)
    }
    
    private func showMerchantTable(_ show: Bool) {
        isMerchantTableVisible = show
        merchantTableView.isHidden = !show
        merchantTableViewHeightConstraint.constant = show ? min(200, CGFloat(filteredMerchants.count * 44)) : 0
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate (Merchant Picker)

extension AddTransactionViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView == merchantTableView {
            return filteredMerchants.count
        }
        return 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if tableView == merchantTableView {
            let identifier = "MerchantCell"
            let cell = tableView.dequeueReusableCell(withIdentifier: identifier)
                ?? UITableViewCell(style: .subtitle, reuseIdentifier: identifier)
            
            // Add bounds checking to avoid out-of-range access
            guard indexPath.row < filteredMerchants.count else {
                print("Warning: merchant table index out of bounds - row: \(indexPath.row), count: \(filteredMerchants.count)")
                return cell
            }
            
            let merchant = filteredMerchants[indexPath.row]
            
            cell.textLabel?.text = merchant.merchantDisplayName
            cell.detailTextLabel?.text = merchant.displayCategoryName
            cell.imageView?.image = UIImage(systemName: "storefront")
            cell.imageView?.tintColor = UIColor.systemBlue
            
            return cell
        }
        return UITableViewCell()
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if tableView == merchantTableView {
            tableView.deselectRow(at: indexPath, animated: true)
            
            // Add bounds checking to avoid out-of-range access
            guard indexPath.row < filteredMerchants.count else {
                print("Warning: merchant selection index out of bounds - row: \(indexPath.row), count: \(filteredMerchants.count)")
                return
            }
            
            let merchant = filteredMerchants[indexPath.row]
            selectedMerchant = merchant
            merchantTextField.text = merchant.merchantDisplayName
            
            showMerchantTable(false)
            view.endEditing(true)
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 44
    }
}

// MARK: - UITextFieldDelegate

extension AddTransactionViewController: UITextFieldDelegate {
    
    func textFieldDidBeginEditing(_ textField: UITextField) {
        if textField == merchantTextField {
            filteredMerchants = merchants
            if !merchants.isEmpty {
                showMerchantTable(true)
                merchantTableView.reloadData()
            }
        }
    }
    
    func textFieldDidEndEditing(_ textField: UITextField) {
        if textField == merchantTextField {
            // Delay hiding so taps can register
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if !self.isMerchantTableVisible {
                    self.showMerchantTable(false)
                }
            }
        }
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
