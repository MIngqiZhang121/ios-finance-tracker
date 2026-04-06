//
//  StatisticsViewController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit
import DGCharts

final class StatisticsViewController: UIViewController, ChartViewDelegate {

    // MARK: - IBOutlets
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var periodSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var overviewCardView: UIView!
    @IBOutlet private weak var totalIncomeLabel: UILabel!
    @IBOutlet private weak var totalExpenseLabel: UILabel!
    @IBOutlet private weak var netIncomeLabel: UILabel!
    @IBOutlet private weak var trendChartView: UIView!
    @IBOutlet private weak var trendTitleLabel: UILabel!
    @IBOutlet private weak var barChartView: BarChartView!
    @IBOutlet private weak var categoryStatsView: UIView!
    @IBOutlet private weak var categoryTitleLabel: UILabel!
    @IBOutlet private weak var categoryTableView: UITableView!
    @IBOutlet private weak var categoryTableHeightConstraint: NSLayoutConstraint!

    // MARK: - Properties
    private var currentPeriod: StatisticsPeriod = .month
    private var statistics: TransactionStatistics?
    private var monthlyData: [MonthlyStatistic] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        setupData()
        loadStatistics()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadStatistics()
    }

    // MARK: - UI Setup
    private func configureUI() {
        view.backgroundColor = .systemGroupedBackground
        scrollView.showsVerticalScrollIndicator = false
        scrollView.backgroundColor = .clear
        contentView.backgroundColor = .clear

        configurePeriodSelector()
        configureOverviewCard()
        configureTrendChart()
        configureCategoryStats()
    }

    private func configurePeriodSelector() {
        periodSegmentedControl.selectedSegmentIndex = 1
        periodSegmentedControl.backgroundColor = .systemBackground
        periodSegmentedControl.selectedSegmentTintColor = .systemBlue
        periodSegmentedControl.addTarget(self, action: #selector(periodChanged), for: .valueChanged)
    }

    private func configureOverviewCard() {
        styleCard(overviewCardView)

        totalIncomeLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        totalIncomeLabel.textColor = .systemGreen
        totalIncomeLabel.textAlignment = .center
        totalIncomeLabel.numberOfLines = 2

        totalExpenseLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        totalExpenseLabel.textColor = .systemRed
        totalExpenseLabel.textAlignment = .center
        totalExpenseLabel.numberOfLines = 2

        netIncomeLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        netIncomeLabel.textColor = .label
        netIncomeLabel.textAlignment = .center
        netIncomeLabel.numberOfLines = 2
    }

    private func configureTrendChart() {
        styleCard(trendChartView)

        trendTitleLabel.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        trendTitleLabel.textColor = .label

        barChartView.backgroundColor = .systemGray6
        barChartView.layer.cornerRadius = 12
        barChartView.layer.masksToBounds = true
        barChartView.delegate = self
        barChartView.chartDescription.enabled = false
        barChartView.dragEnabled = false
        barChartView.setScaleEnabled(false)
        barChartView.pinchZoomEnabled = false
        barChartView.rightAxis.enabled = false
        barChartView.legend.enabled = true
        barChartView.legend.horizontalAlignment = .center
        barChartView.legend.verticalAlignment = .bottom
        barChartView.legend.orientation = .horizontal
        barChartView.legend.drawInside = false

        let xAxis = barChartView.xAxis
        xAxis.labelPosition = .bottom
        xAxis.granularity = 1
        xAxis.centerAxisLabelsEnabled = true
        xAxis.drawGridLinesEnabled = false
        xAxis.labelTextColor = .secondaryLabel

        let leftAxis = barChartView.leftAxis
        leftAxis.drawGridLinesEnabled = true
        leftAxis.gridColor = .systemGray4
        leftAxis.labelTextColor = .secondaryLabel
        leftAxis.axisMinimum = 0
    }

    private func configureCategoryStats() {
        styleCard(categoryStatsView)

        categoryTitleLabel.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        categoryTitleLabel.textColor = .label

        categoryTableView.backgroundColor = .clear
        categoryTableView.separatorStyle = .none
        categoryTableView.showsVerticalScrollIndicator = false
        categoryTableView.isScrollEnabled = false
    }

    private func styleCard(_ view: UIView) {
        view.backgroundColor = .systemBackground
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowRadius = 8
        view.layer.shadowOpacity = 0.1
    }

    private func setupData() {
        categoryTableView.dataSource = self
        categoryTableView.delegate = self
        categoryTableView.register(CategoryStatisticCell.self, forCellReuseIdentifier: "CategoryStatisticCell")
    }

    @objc private func periodChanged() {
        switch periodSegmentedControl.selectedSegmentIndex {
        case 0:
            currentPeriod = .week
        case 1:
            currentPeriod = .month
        case 2:
            currentPeriod = .year
        default:
            currentPeriod = .month
        }
        loadStatistics()
    }

    // MARK: - Data Loading
    private func loadStatistics() {
        DataManager.shared.calculateStatistics(for: currentPeriod) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let statistics):
                    self?.statistics = statistics
                    self?.updateUI(with: statistics)
                case .failure(let error):
                    print("Failed to load statistics: \(error.localizedDescription)")
                    self?.updateUI(with: nil)
                }
            }
        }

        loadTrendData()
    }

    private func loadTrendData() {
        let requestedPeriod = currentPeriod
        DataManager.shared.fetchTransactions(for: requestedPeriod) { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                guard self.currentPeriod == requestedPeriod else { return }

                switch result {
                case .success(let transactions):
                    self.monthlyData = self.buildTrendData(from: transactions, period: requestedPeriod)
                    self.updateTrendChart()
                case .failure(let error):
                    print("Failed to load trend data: \(error.localizedDescription)")
                    self.monthlyData = []
                    self.updateTrendChart()
                }
            }
        }
    }

    private func updateUI(with statistics: TransactionStatistics?) {
        guard let statistics = statistics else {
            totalIncomeLabel.text = "Income\n¥0.00"
            totalExpenseLabel.text = "Expense\n¥0.00"
            netIncomeLabel.text = "Net\n¥0.00"
            categoryTableHeightConstraint.constant = 60
            categoryTableView.reloadData()
            return
        }

        totalIncomeLabel.text = String(format: "Income\n¥%.2f", statistics.totalIncome)
        totalExpenseLabel.text = String(format: "Expense\n¥%.2f", statistics.totalExpense)
        netIncomeLabel.text = String(format: "Net\n¥%.2f", statistics.netAmount)

        categoryTableHeightConstraint.constant = max(CGFloat(statistics.categoryBreakdown.count * 60), 60)
        categoryTableView.reloadData()
    }

    private func updateTrendChart() {
        guard !monthlyData.isEmpty else {
            barChartView.data = nil
            return
        }

        var incomeEntries: [BarChartDataEntry] = []
        var expenseEntries: [BarChartDataEntry] = []
        var xAxisLabels: [String] = []

        for (index, data) in monthlyData.enumerated() {
            incomeEntries.append(BarChartDataEntry(x: Double(index), y: data.income))
            expenseEntries.append(BarChartDataEntry(x: Double(index), y: data.expense))
            xAxisLabels.append(data.month)
        }

        let incomeDataSet = BarChartDataSet(entries: incomeEntries, label: "Income")
        incomeDataSet.colors = [.systemGreen]
        incomeDataSet.valueTextColor = .label
        incomeDataSet.valueFont = UIFont.systemFont(ofSize: 10)

        let expenseDataSet = BarChartDataSet(entries: expenseEntries, label: "Expense")
        expenseDataSet.colors = [.systemRed]
        expenseDataSet.valueTextColor = .label
        expenseDataSet.valueFont = UIFont.systemFont(ofSize: 10)

        let groupSpace = 0.18
        let barSpace = 0.03
        let barWidth = 0.38
        let chartData = BarChartData(dataSets: [incomeDataSet, expenseDataSet])
        chartData.barWidth = barWidth
        chartData.groupBars(fromX: 0, groupSpace: groupSpace, barSpace: barSpace)

        barChartView.xAxis.valueFormatter = IndexAxisValueFormatter(values: xAxisLabels)
        barChartView.xAxis.axisMinimum = 0
        barChartView.xAxis.axisMaximum = Double(xAxisLabels.count)
        barChartView.xAxis.setLabelCount(xAxisLabels.count, force: xAxisLabels.count <= 7)
        barChartView.data = chartData
        barChartView.notifyDataSetChanged()
        barChartView.animate(yAxisDuration: 1.0)
    }

    private func buildTrendData(from transactions: [Transaction], period: StatisticsPeriod) -> [MonthlyStatistic] {
        let calendar = Calendar.current
        let now = Date()

        switch period {
        case .day:
            let interval = calendar.dateInterval(of: .day, for: now)
            let start = interval?.start ?? calendar.startOfDay(for: now)
            let end = interval?.end ?? calendar.date(byAdding: .day, value: 1, to: start) ?? now
            return aggregateTrendData(
                transactions,
                bucketStarts: makeSequentialBucketStarts(startingAt: start, component: .hour, count: 24, calendar: calendar),
                periodEnd: end,
                formatter: configuredFormatter("HH")
            )
        case .week:
            let interval = calendar.dateInterval(of: .weekOfYear, for: now)
            let start = interval?.start ?? calendar.startOfDay(for: now)
            let end = interval?.end ?? calendar.date(byAdding: .day, value: 7, to: start) ?? now
            return aggregateTrendData(
                transactions,
                bucketStarts: makeSequentialBucketStarts(startingAt: start, component: .day, count: 7, calendar: calendar),
                periodEnd: end,
                formatter: configuredFormatter("E")
            )
        case .month:
            let interval = calendar.dateInterval(of: .month, for: now)
            let start = interval?.start ?? calendar.startOfDay(for: now)
            let end = interval?.end ?? calendar.date(byAdding: .month, value: 1, to: start) ?? now
            return aggregateTrendData(
                transactions,
                bucketStarts: makeRollingWeekBucketStarts(startingAt: start, endingBefore: end, calendar: calendar),
                periodEnd: end,
                formatter: configuredFormatter("MM/dd")
            )
        case .year:
            let interval = calendar.dateInterval(of: .year, for: now)
            let start = interval?.start ?? now
            let end = interval?.end ?? calendar.date(byAdding: .year, value: 1, to: start) ?? now
            return aggregateTrendData(
                transactions,
                bucketStarts: makeSequentialBucketStarts(startingAt: start, component: .month, count: 12, calendar: calendar),
                periodEnd: end,
                formatter: configuredFormatter("MMM")
            )
        }
    }

    private func aggregateTrendData(
        _ transactions: [Transaction],
        bucketStarts: [Date],
        periodEnd: Date,
        formatter: DateFormatter
    ) -> [MonthlyStatistic] {
        guard !bucketStarts.isEmpty else { return [] }

        return bucketStarts.enumerated().map { index, bucketStart in
            let bucketEnd = index + 1 < bucketStarts.count ? bucketStarts[index + 1] : periodEnd
            let bucketTransactions = transactions.filter { transaction in
                transaction.date >= bucketStart && transaction.date < bucketEnd
            }
            let income = bucketTransactions
                .filter { $0.type == .income }
                .reduce(0) { $0 + $1.amount }
            let expense = bucketTransactions
                .filter { $0.type == .expense }
                .reduce(0) { $0 + $1.amount }

            return MonthlyStatistic(
                month: formatter.string(from: bucketStart),
                income: income,
                expense: expense,
                net: income - expense,
                date: bucketStart
            )
        }
    }

    private func makeSequentialBucketStarts(
        startingAt start: Date,
        component: Calendar.Component,
        count: Int,
        calendar: Calendar
    ) -> [Date] {
        (0..<count).compactMap { offset in
            calendar.date(byAdding: component, value: offset, to: start)
        }
    }

    private func makeRollingWeekBucketStarts(
        startingAt start: Date,
        endingBefore end: Date,
        calendar: Calendar
    ) -> [Date] {
        var bucketStarts: [Date] = []
        var currentStart = start

        while currentStart < end {
            bucketStarts.append(currentStart)
            guard let nextStart = calendar.date(byAdding: .day, value: 7, to: currentStart) else { break }
            currentStart = nextStart
        }

        return bucketStarts
    }

    private func configuredFormatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = DisplayText.englishLocale
        formatter.dateFormat = format
        return formatter
    }
}

// MARK: - UITableViewDataSource
extension StatisticsViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        statistics?.categoryBreakdown.count ?? 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "CategoryStatisticCell", for: indexPath) as! CategoryStatisticCell

        if let categoryStat = statistics?.categoryBreakdown[indexPath.row] {
            cell.configure(with: categoryStat)
        }

        return cell
    }
}

// MARK: - UITableViewDelegate
extension StatisticsViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        60
    }
}
