//
//  DashboardViewController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore

final class DashboardViewController: UIViewController {

    // MARK: - IBOutlets
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var userHeaderView: UIView!
    @IBOutlet private weak var userAvatarImageView: UIImageView!
    @IBOutlet private weak var userNameLabel: UILabel!
    @IBOutlet private weak var greetingLabel: UILabel!
    @IBOutlet private weak var balanceCardView: UIView!
    @IBOutlet private weak var balanceLabel: UILabel!
    @IBOutlet private weak var incomeLabel: UILabel!
    @IBOutlet private weak var expenseLabel: UILabel!
    @IBOutlet private weak var recentTransactionsHeaderView: UIView!
    @IBOutlet private weak var recentTransactionsLabel: UILabel!
    @IBOutlet private weak var viewAllButton: UIButton!
    @IBOutlet private weak var transactionsTableView: UITableView!
    @IBOutlet private weak var addTransactionButton: UIButton!

    // MARK: - Properties
    private var transactions: [Transaction] = []
    private var statistics: TransactionStatistics?
    private let balanceGradientLayer = CAGradientLayer()
    private var defaultAvatarImage: UIImage?
    private let balanceCardCornerRadius: CGFloat = 16

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        setupData()
        setupNotifications()
        loadData()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateBalanceCardRendering()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadData()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        updateBalanceCardRendering()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - UI Setup
    private func configureUI() {
        view.backgroundColor = .systemGroupedBackground
        scrollView.showsVerticalScrollIndicator = false
        scrollView.backgroundColor = .clear
        contentView.backgroundColor = .clear

        configureUserHeader()
        configureBalanceCard()
        configureRecentTransactions()
        configureAddButton()
    }

    private func configureUserHeader() {
        userHeaderView.backgroundColor = .systemBackground
        userHeaderView.layer.cornerRadius = 12
        userHeaderView.layer.shadowColor = UIColor.black.cgColor
        userHeaderView.layer.shadowOffset = CGSize(width: 0, height: 2)
        userHeaderView.layer.shadowRadius = 4
        userHeaderView.layer.shadowOpacity = 0.1

        userAvatarImageView.contentMode = .scaleAspectFill
        userAvatarImageView.clipsToBounds = true
        userAvatarImageView.layer.cornerRadius = 25
        userAvatarImageView.backgroundColor = .systemGray5
        userAvatarImageView.tintColor = .systemGray3
        defaultAvatarImage = userAvatarImageView.image

        greetingLabel.font = UIFont.systemFont(ofSize: 14)
        greetingLabel.textColor = .secondaryLabel
        greetingLabel.text = getGreeting()

        userNameLabel.font = UIFont.boldSystemFont(ofSize: 18)
        userNameLabel.textColor = .label
    }

    private func configureBalanceCard() {
        balanceCardView.backgroundColor = .clear
        balanceCardView.layer.cornerRadius = balanceCardCornerRadius
        balanceCardView.layer.cornerCurve = .continuous
        balanceGradientLayer.colors = [
            UIColor(red: 0.4, green: 0.49, blue: 0.92, alpha: 1.0).cgColor,
            UIColor(red: 0.46, green: 0.29, blue: 0.64, alpha: 1.0).cgColor
        ]
        balanceGradientLayer.startPoint = CGPoint(x: 0, y: 0)
        balanceGradientLayer.endPoint = CGPoint(x: 1, y: 1)
        balanceGradientLayer.cornerRadius = balanceCardCornerRadius
        balanceGradientLayer.cornerCurve = .continuous

        if balanceGradientLayer.superlayer == nil {
            balanceCardView.layer.insertSublayer(balanceGradientLayer, at: 0)
        }

        balanceCardView.layer.shadowColor = UIColor.black.cgColor
        balanceCardView.layer.shadowOpacity = 0.1
        balanceCardView.layer.shadowOffset = CGSize(width: 0, height: 4)
        balanceCardView.layer.shadowRadius = 8

        balanceLabel.font = UIFont.boldSystemFont(ofSize: 32)
        balanceLabel.textColor = .white
        balanceLabel.textAlignment = .center

        incomeLabel.font = UIFont.systemFont(ofSize: 16)
        incomeLabel.textColor = UIColor.white.withAlphaComponent(0.9)

        expenseLabel.font = UIFont.systemFont(ofSize: 16)
        expenseLabel.textColor = UIColor.white.withAlphaComponent(0.9)
    }

    private func updateBalanceCardRendering() {
        balanceCardView.layoutIfNeeded()

        let bounds = balanceCardView.bounds.integral
        guard bounds.width > 0, bounds.height > 0 else { return }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        balanceGradientLayer.frame = bounds
        CATransaction.commit()

        balanceCardView.layer.shadowPath = UIBezierPath(
            roundedRect: bounds,
            cornerRadius: balanceCardCornerRadius
        ).cgPath
    }

    private func configureRecentTransactions() {
        recentTransactionsLabel.font = UIFont.boldSystemFont(ofSize: 18)
        recentTransactionsLabel.textColor = .label

        viewAllButton.titleLabel?.font = UIFont.systemFont(ofSize: 16)
        viewAllButton.setTitleColor(.systemBlue, for: .normal)
        viewAllButton.addTarget(self, action: #selector(viewAllTransactionsTapped), for: .touchUpInside)

        transactionsTableView.backgroundColor = .clear
        transactionsTableView.separatorStyle = .none
        transactionsTableView.showsVerticalScrollIndicator = false
        transactionsTableView.isScrollEnabled = false
    }

    private func configureAddButton() {
        addTransactionButton.backgroundColor = UIColor(red: 0.94, green: 0.58, blue: 0.98, alpha: 1.0)
        addTransactionButton.tintColor = .white
        addTransactionButton.setTitle(nil, for: .normal)
        addTransactionButton.setImage(
            UIImage(
                systemName: "plus",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .bold)
            ),
            for: .normal
        )
        addTransactionButton.contentHorizontalAlignment = .center
        addTransactionButton.contentVerticalAlignment = .center
        addTransactionButton.imageView?.contentMode = .center
        addTransactionButton.layer.cornerRadius = 28
        addTransactionButton.layer.shadowColor = UIColor.black.cgColor
        addTransactionButton.layer.shadowOpacity = 0.2
        addTransactionButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        addTransactionButton.layer.shadowRadius = 8
        addTransactionButton.addTarget(self, action: #selector(addTransactionTapped), for: .touchUpInside)
    }

    private func getGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 6..<12:
            return "Good morning"
        case 12..<18:
            return "Good afternoon"
        case 18..<22:
            return "Good evening"
        default:
            return "Working late"
        }
    }

    // MARK: - Data Setup
    private func setupData() {
        transactionsTableView.delegate = self
        transactionsTableView.dataSource = self
        transactionsTableView.register(TransactionTableViewCell.self, forCellReuseIdentifier: "TransactionCell")
    }

    // MARK: - Notifications
    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(transactionAdded),
            name: .transactionAdded,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(transactionUpdated),
            name: .transactionUpdated,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(transactionDeleted),
            name: .transactionDeleted,
            object: nil
        )
    }

    @objc private func transactionAdded() {
        loadData()
    }

    @objc private func transactionUpdated() {
        loadData()
    }

    @objc private func transactionDeleted() {
        loadData()
    }

    // MARK: - Data Loading
    private func loadData() {
        greetingLabel.text = getGreeting()
        loadStatistics()
        loadRecentTransactions()
        loadUserInfo()
    }

    private func loadUserInfo() {
        guard let currentUser = Auth.auth().currentUser else { return }

        let db = Firestore.firestore()
        db.collection("users").document(currentUser.uid).getDocument { [weak self] document, error in
            DispatchQueue.main.async {
                if let document = document, document.exists {
                    let data = document.data()

                    if let displayName = data?["displayName"] as? String, !displayName.isEmpty {
                        self?.userNameLabel.text = displayName
                    } else if let authDisplayName = currentUser.displayName, !authDisplayName.isEmpty {
                        self?.userNameLabel.text = authDisplayName
                    } else {
                        self?.userNameLabel.text = currentUser.email?.components(separatedBy: "@").first ?? "User"
                    }
                }

                self?.loadAvatarFromKeychain()
            }
        }
    }

    private func loadAvatarFromKeychain() {
        if let avatarImage = UIImage.loadAvatarImage() {
            userAvatarImageView.image = avatarImage
            userAvatarImageView.backgroundColor = .clear
        } else {
            setDefaultAvatar()
        }
    }

    private func setDefaultAvatar() {
        userAvatarImageView.image = defaultAvatarImage
        userAvatarImageView.tintColor = .systemGray3
        userAvatarImageView.backgroundColor = .systemGray5
    }

    private func loadStatistics() {
        DataManager.shared.calculateStatistics(for: .month) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let statistics):
                    self?.statistics = statistics
                    self?.updateBalanceCard(with: statistics)
                case .failure(let error):
                    print("Failed to load statistics: \(error.localizedDescription)")
                    self?.updateBalanceCard(with: nil)
                }
            }
        }
    }

    private func loadRecentTransactions() {
        DataManager.shared.fetchTransactions(limit: 4) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let transactions):
                    self?.transactions = transactions
                    self?.transactionsTableView.reloadData()
                case .failure(let error):
                    print("Failed to load recent transactions: \(error.localizedDescription)")
                }
            }
        }
    }

    private func updateBalanceCard(with statistics: TransactionStatistics?) {
        let totalIncome = statistics?.totalIncome ?? 0
        let totalExpense = statistics?.totalExpense ?? 0
        let balance = totalIncome - totalExpense

        balanceLabel.text = String(format: "¥%.2f", balance)
        incomeLabel.text = String(format: "Income ¥%.2f", totalIncome)
        expenseLabel.text = String(format: "Expense ¥%.2f", totalExpense)
        balanceLabel.textColor = balance >= 0 ? .white : .systemRed
    }

    // MARK: - Actions
    @objc private func addTransactionTapped() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let addTransactionVC = storyboard.instantiateViewController(
            withIdentifier: AddTransactionViewController.storyboardIdentifier
        ) as? AddTransactionViewController else {
            assertionFailure("AddTransactionViewController is not configured in Main.storyboard.")
            return
        }

        let navController = UINavigationController(rootViewController: addTransactionVC)
        navController.modalPresentationStyle = .pageSheet
        present(navController, animated: true)
    }

    @objc private func viewAllTransactionsTapped() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let transactionListVC = storyboard.instantiateViewController(
            withIdentifier: TransactionListViewController.storyboardIdentifier
        ) as? TransactionListViewController else {
            assertionFailure("TransactionListViewController is not configured in Main.storyboard.")
            return
        }

        navigationController?.pushViewController(transactionListVC, animated: true)
    }

    private func editTransaction(_ transaction: Transaction) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let addTransactionVC = storyboard.instantiateViewController(
            withIdentifier: AddTransactionViewController.storyboardIdentifier
        ) as? AddTransactionViewController else {
            assertionFailure("AddTransactionViewController is not configured in Main.storyboard.")
            return
        }

        addTransactionVC.isEditMode = true
        addTransactionVC.transactionToEdit = transaction

        let navController = UINavigationController(rootViewController: addTransactionVC)
        navController.modalPresentationStyle = .pageSheet
        present(navController, animated: true)
    }
}

// MARK: - UITableViewDataSource
extension DashboardViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        transactions.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "TransactionCell", for: indexPath) as! TransactionTableViewCell
        let transaction = transactions[indexPath.row]
        cell.configure(with: transaction)
        return cell
    }
}

// MARK: - UITableViewDelegate
extension DashboardViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        70
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        editTransaction(transactions[indexPath.row])
    }
}
