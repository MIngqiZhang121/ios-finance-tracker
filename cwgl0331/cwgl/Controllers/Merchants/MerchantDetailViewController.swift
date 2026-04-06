//
//  MerchantDetailViewController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit

final class MerchantDetailViewController: UIViewController {

    static let storyboardIdentifier = "MerchantDetailViewController"

    // MARK: - IBOutlets
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var headerCardView: UIView!
    @IBOutlet private weak var merchantIconContainerView: UIView!
    @IBOutlet private weak var merchantIconLabel: UILabel!
    @IBOutlet private weak var merchantNameLabel: UILabel!
    @IBOutlet private weak var merchantCategoryLabel: UILabel!
    @IBOutlet private weak var statsCardView: UIView!
    @IBOutlet private weak var visitCountValueLabel: UILabel!
    @IBOutlet private weak var totalSpentValueLabel: UILabel!
    @IBOutlet private weak var averageSpentValueLabel: UILabel!
    @IBOutlet private weak var ratingCardView: UIView!
    @IBOutlet private weak var ratingStarsStackView: UIStackView!
    @IBOutlet private weak var ratingLabel: UILabel!
    @IBOutlet private weak var verdictLabel: UILabel!
    @IBOutlet private weak var notesCardView: UIView!
    @IBOutlet private weak var prosLabel: UILabel!
    @IBOutlet private weak var consLabel: UILabel!
    @IBOutlet private weak var tipsLabel: UILabel!
    @IBOutlet private weak var rawNotesLabel: UILabel!
    @IBOutlet private weak var transactionsCardView: UIView!
    @IBOutlet private weak var transactionsTableView: UITableView!
    @IBOutlet private weak var transactionsTableHeightConstraint: NSLayoutConstraint!

    // MARK: - Properties
    private var merchant: Merchant?
    private var transactions: [Transaction] = []

    func configure(with merchant: Merchant) {
        self.merchant = merchant
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        updateUI()
        loadData()
    }

    private func configureUI() {
        view.backgroundColor = .systemGroupedBackground
        scrollView.showsVerticalScrollIndicator = false

        [
            headerCardView,
            statsCardView,
            ratingCardView,
            notesCardView,
            transactionsCardView
        ].forEach { styleCard($0) }

        merchantIconContainerView.backgroundColor = .systemBlue
        merchantIconContainerView.layer.cornerRadius = 30

        merchantIconLabel.font = UIFont.systemFont(ofSize: 28, weight: .semibold)
        merchantIconLabel.textColor = .white

        merchantNameLabel.font = UIFont.boldSystemFont(ofSize: 24)
        merchantNameLabel.textColor = .label

        merchantCategoryLabel.font = UIFont.systemFont(ofSize: 16)
        merchantCategoryLabel.textColor = .secondaryLabel

        [visitCountValueLabel, totalSpentValueLabel, averageSpentValueLabel].forEach {
            $0?.font = UIFont.boldSystemFont(ofSize: 18)
            $0?.textColor = .label
        }

        ratingStarsStackView.spacing = 4
        ratingLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        ratingLabel.textColor = .secondaryLabel

        verdictLabel.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        verdictLabel.textAlignment = .center
        verdictLabel.layer.cornerRadius = 10
        verdictLabel.layer.masksToBounds = true
        verdictLabel.isHidden = true

        [prosLabel, consLabel, tipsLabel, rawNotesLabel].forEach {
            $0?.font = UIFont.systemFont(ofSize: 15)
            $0?.textColor = .label
            $0?.numberOfLines = 0
        }

        transactionsTableView.delegate = self
        transactionsTableView.dataSource = self
        transactionsTableView.backgroundColor = .clear
        transactionsTableView.separatorStyle = .singleLine
        transactionsTableView.isScrollEnabled = false
        transactionsTableView.tableFooterView = UIView()
    }

    private func styleCard(_ cardView: UIView) {
        cardView.backgroundColor = .systemBackground
        cardView.layer.cornerRadius = 16
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.06
        cardView.layer.shadowOffset = CGSize(width: 0, height: 2)
        cardView.layer.shadowRadius = 6
    }

    private func loadData() {
        guard let merchantId = merchant?.id else {
            updateTransactionsFromMerchant()
            updateUI()
            return
        }

        DataManager.shared.fetchMerchantById(merchantId) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let merchant):
                    self?.merchant = merchant
                case .failure(let error):
                    print("Failed to fetch merchant details: \(error.localizedDescription)")
                }

                self?.updateTransactionsFromMerchant()
                self?.updateUI()
            }
        }
    }

    private func updateTransactionsFromMerchant() {
        guard let merchant else {
            transactions = []
            return
        }

        transactions = merchant.recentTransactions.map { recentTransaction in
            Transaction(
                userId: merchant.userId,
                amount: recentTransaction.amount,
                type: recentTransaction.type,
                categoryId: recentTransaction.categoryId,
                categoryName: recentTransaction.categoryName,
                merchantId: merchant.id,
                merchantName: merchant.merchantDisplayName,
                description: nil,
                date: recentTransaction.date
            )
        }
    }

    private func updateUI() {
        guard let merchant else { return }

        title = merchant.merchantDisplayName
        merchantNameLabel.text = merchant.merchantDisplayName
        merchantCategoryLabel.text = merchant.displayCategoryName
        merchantIconLabel.text = String(merchant.merchantDisplayName.prefix(1)).uppercased()

        visitCountValueLabel.text = "\(merchant.stats.visitCount)"
        totalSpentValueLabel.text = String(format: "¥%.2f", merchant.stats.totalSpending)

        let averageSpent = merchant.stats.visitCount > 0
            ? merchant.stats.totalSpending / Double(merchant.stats.visitCount)
            : 0
        averageSpentValueLabel.text = String(format: "¥%.2f", averageSpent)

        updateRatingDisplay(for: merchant.note)
        updateNotesDisplay(for: merchant.note)
        updateTransactionsLayout()
        transactionsTableView.reloadData()
    }

    private func updateRatingDisplay(for note: MerchantNote) {
        ratingStarsStackView.arrangedSubviews.forEach { starView in
            ratingStarsStackView.removeArrangedSubview(starView)
            starView.removeFromSuperview()
        }

        let rating = note.rating ?? 0
        ratingLabel.text = rating > 0 ? "\(rating)/5" : "Not rated"

        for index in 1...5 {
            let starLabel = UILabel()
            starLabel.text = index <= rating ? "★" : "☆"
            starLabel.textColor = index <= rating ? .systemYellow : .systemGray3
            starLabel.font = UIFont.systemFont(ofSize: 20)
            ratingStarsStackView.addArrangedSubview(starLabel)
        }

        if let verdict = note.verdict {
            let verdictColor = UIColor(hex: verdict.color) ?? .label
            verdictLabel.text = verdict.displayName
            verdictLabel.textColor = verdictColor
            verdictLabel.backgroundColor = verdictColor.withAlphaComponent(0.12)
            verdictLabel.isHidden = false
        } else {
            verdictLabel.isHidden = true
        }
    }

    private func updateNotesDisplay(for note: MerchantNote) {
        prosLabel.text = note.pros.isEmpty ? "Pros: None" : "Pros: \(note.pros.joined(separator: ", "))"
        consLabel.text = note.cons.isEmpty ? "Cons: None" : "Cons: \(note.cons.joined(separator: ", "))"
        tipsLabel.text = note.tips.isEmpty ? "Tips: None" : "Tips: \(note.tips.joined(separator: ", "))"
        rawNotesLabel.text = (note.raw?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
            ? "Notes: \(note.raw!)"
            : "Notes: None"
    }

    private func updateTransactionsLayout() {
        let rowHeight: CGFloat = transactions.isEmpty ? 52 : 60
        let rowCount = max(transactions.count, 1)
        transactionsTableHeightConstraint.constant = rowHeight * CGFloat(rowCount)
    }

    @IBAction private func editMerchantTapped(_ sender: UIBarButtonItem) {
        guard let merchant else { return }

        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let editViewController = storyboard.instantiateViewController(
            withIdentifier: MerchantRatingEditViewController.storyboardIdentifier
        ) as? MerchantRatingEditViewController else {
            assertionFailure("MerchantRatingEditViewController is not configured in Main.storyboard.")
            return
        }

        editViewController.configure(with: merchant)
        editViewController.delegate = self

        let navigationController = UINavigationController(rootViewController: editViewController)
        navigationController.modalPresentationStyle = .pageSheet
        present(navigationController, animated: true)
    }
}

// MARK: - UITableViewDataSource, UITableViewDelegate
extension MerchantDetailViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        max(transactions.count, 1)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let identifier = "TransactionCell"
        let cell = tableView.dequeueReusableCell(withIdentifier: identifier)
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: identifier)

        cell.selectionStyle = .none
        cell.backgroundColor = .clear
        cell.imageView?.tintColor = .systemBlue

        guard !transactions.isEmpty else {
            cell.textLabel?.text = "No recent transactions"
            cell.textLabel?.font = UIFont.systemFont(ofSize: 15)
            cell.textLabel?.textColor = .secondaryLabel
            cell.detailTextLabel?.text = nil
            cell.imageView?.image = UIImage(systemName: "tray")
            return cell
        }

        let transaction = transactions[indexPath.row]
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd HH:mm"
        formatter.locale = DisplayText.englishLocale

        cell.textLabel?.text = transaction.displayCategoryName
        cell.textLabel?.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        cell.textLabel?.textColor = .label
        cell.detailTextLabel?.text = "\(formatter.string(from: transaction.date))   ¥\(String(format: "%.2f", transaction.amount))"
        cell.detailTextLabel?.font = UIFont.systemFont(ofSize: 13)
        cell.detailTextLabel?.textColor = .secondaryLabel
        cell.imageView?.image = UIImage(systemName: transaction.type == .expense ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
        cell.imageView?.tintColor = transaction.type == .expense ? .systemRed : .systemGreen

        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        transactions.isEmpty ? 52 : 60
    }
}

// MARK: - MerchantRatingEditDelegate
extension MerchantDetailViewController: MerchantRatingEditDelegate {
    func didUpdateMerchantRating(_ merchant: Merchant) {
        self.merchant = merchant
        loadData()
    }
}

// MARK: - UIColor Extension
extension UIColor {
    convenience init?(hex: String) {
        let r, g, b, a: CGFloat

        if hex.hasPrefix("#") {
            let start = hex.index(hex.startIndex, offsetBy: 1)
            let hexColor = String(hex[start...])

            if hexColor.count == 6 {
                let scanner = Scanner(string: hexColor)
                var hexNumber: UInt64 = 0

                if scanner.scanHexInt64(&hexNumber) {
                    r = CGFloat((hexNumber & 0xff0000) >> 16) / 255
                    g = CGFloat((hexNumber & 0x00ff00) >> 8) / 255
                    b = CGFloat(hexNumber & 0x0000ff) / 255
                    a = 1.0

                    self.init(red: r, green: g, blue: b, alpha: a)
                    return
                }
            }
        }

        return nil
    }
}
