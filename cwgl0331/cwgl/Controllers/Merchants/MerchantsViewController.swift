//
//  MerchantsViewController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit

final class MerchantsViewController: UIViewController {

    // MARK: - IBOutlets
    @IBOutlet private weak var searchBar: UISearchBar!
    @IBOutlet private weak var merchantsTableView: UITableView!
    @IBOutlet private weak var emptyStateView: UIView!
    @IBOutlet private weak var emptyStateLabel: UILabel!

    // MARK: - Properties
    private var merchants: [Merchant] = []
    private var filteredMerchants: [Merchant] = []
    private var isSearching = false

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        setupData()
        setupNotifications()
        loadMerchants()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadMerchants()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func configureUI() {
        view.backgroundColor = .systemGroupedBackground

        searchBar.backgroundColor = .clear
        searchBar.backgroundImage = UIImage()
        searchBar.searchBarStyle = .minimal
        searchBar.delegate = self

        merchantsTableView.backgroundColor = .clear
        merchantsTableView.separatorStyle = .none
        merchantsTableView.showsVerticalScrollIndicator = false

        emptyStateView.backgroundColor = .clear
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.font = UIFont.systemFont(ofSize: 16)
        emptyStateLabel.textColor = .systemGray

        showEmptyState()
    }

    private func setupData() {
        merchantsTableView.delegate = self
        merchantsTableView.dataSource = self
        merchantsTableView.register(MerchantTableViewCell.self, forCellReuseIdentifier: "MerchantCell")
    }

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(merchantsUpdated),
            name: .merchantsUpdated,
            object: nil
        )
    }

    @objc private func merchantsUpdated() {
        DispatchQueue.main.async {
            self.loadMerchants()
        }
    }

    @IBAction private func addMerchantTapped(_ sender: UIBarButtonItem) {
        let alert = UIAlertController(
            title: "Add Merchant",
            message: "Enter the merchant details below.",
            preferredStyle: .alert
        )

        alert.addTextField { textField in
            textField.placeholder = "Merchant name"
        }

        alert.addTextField { textField in
            textField.placeholder = "Merchant category (optional)"
        }

        let addAction = UIAlertAction(title: "Add", style: .default) { [weak self] _ in
            guard let nameField = alert.textFields?[0],
                  let categoryField = alert.textFields?[1],
                  let name = nameField.text,
                  !name.isEmpty else {
                return
            }

            let merchantKey = name.lowercased().replacingOccurrences(of: " ", with: "")
            let category = categoryField.text?.isEmpty == false ? categoryField.text : "Other"

            var note = MerchantNote()
            note.category = category

            let merchant = Merchant(
                userId: "",
                merchantKey: merchantKey,
                merchantDisplayName: name,
                note: note
            )

            self?.saveMerchant(merchant)
        }

        alert.addAction(addAction)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    private func loadMerchants() {
        DataManager.shared.fetchMerchants { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let merchants):
                    self?.merchants = merchants
                    self?.updateUI()
                case .failure(let error):
                    print("Failed to load merchants: \(error.localizedDescription)")
                    self?.showError("Failed to load merchants: \(error.localizedDescription)")
                }
            }
        }
    }

    private func saveMerchant(_ merchant: Merchant) {
        DataManager.shared.addMerchant(merchant) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    self?.loadMerchants()
                case .failure(let error):
                    print("Failed to save the merchant: \(error.localizedDescription)")
                    self?.showError("Failed to save the merchant: \(error.localizedDescription)")
                }
            }
        }
    }

    private func deleteMerchant(at indexPath: IndexPath) {
        let merchant = isSearching ? filteredMerchants[indexPath.row] : merchants[indexPath.row]

        guard let merchantId = merchant.id else { return }

        let alert = UIAlertController(
            title: "Delete Merchant",
            message: "Are you sure you want to delete \(merchant.merchantDisplayName)?",
            preferredStyle: .alert
        )

        let deleteAction = UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            DataManager.shared.deleteMerchant(id: merchantId) { result in
                DispatchQueue.main.async {
                    switch result {
                    case .success:
                        self?.loadMerchants()
                    case .failure(let error):
                        print("Failed to delete the merchant: \(error.localizedDescription)")
                        self?.showError("Failed to delete the merchant: \(error.localizedDescription)")
                    }
                }
            }
        }

        alert.addAction(deleteAction)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    private func updateUI() {
        if merchants.isEmpty {
            showEmptyState()
        } else {
            hideEmptyState()
            merchantsTableView.reloadData()
        }
    }

    private func filterMerchants(with searchText: String) {
        if searchText.isEmpty {
            isSearching = false
            filteredMerchants = []
        } else {
            isSearching = true
            filteredMerchants = merchants.filter { merchant in
                merchant.merchantDisplayName.localizedCaseInsensitiveContains(searchText) ||
                merchant.merchantKey.localizedCaseInsensitiveContains(searchText) ||
                merchant.displayCategoryName.localizedCaseInsensitiveContains(searchText) ||
                (merchant.note.category?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }

        merchantsTableView.reloadData()
    }

    private func showError(_ message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func showEmptyState() {
        emptyStateView.isHidden = false
        merchantsTableView.isHidden = true
    }

    private func hideEmptyState() {
        emptyStateView.isHidden = true
        merchantsTableView.isHidden = false
    }
}

// MARK: - UISearchBarDelegate
extension MerchantsViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        filterMerchants(with: searchText)
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        filterMerchants(with: "")
    }
}

// MARK: - UITableViewDataSource, UITableViewDelegate
extension MerchantsViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        isSearching ? filteredMerchants.count : merchants.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "MerchantCell", for: indexPath) as! MerchantTableViewCell
        let merchant = isSearching ? filteredMerchants[indexPath.row] : merchants[indexPath.row]
        cell.configure(with: merchant)
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        80
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let merchant = isSearching ? filteredMerchants[indexPath.row] : merchants[indexPath.row]
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let detailVC = storyboard.instantiateViewController(
            withIdentifier: MerchantDetailViewController.storyboardIdentifier
        ) as? MerchantDetailViewController else {
            assertionFailure("MerchantDetailViewController is not configured in Main.storyboard.")
            return
        }

        detailVC.configure(with: merchant)
        navigationController?.pushViewController(detailVC, animated: true)
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            deleteMerchant(at: indexPath)
        }
    }

    func tableView(_ tableView: UITableView, titleForDeleteConfirmationButtonForRowAt indexPath: IndexPath) -> String? {
        "Delete"
    }
}
