
//
//  models.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//


import Foundation
import FirebaseFirestore

// MARK: - Transaction Model
struct Transaction: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String
    var amount: Double
    var type: TransactionType
    var categoryId: String
    var categoryName: String?
    var merchantId: String?
    var merchantName: String?
    var description: String?
    var date: Date
    var location: Location?
    var imageURL: String?
    var createdAt: Date
    var updatedAt: Date
    
    enum TransactionType: String, CaseIterable, Codable {
        case income = "income"
        case expense = "expense"
        
        var displayName: String {
            switch self {
            case .income:
                return "Income"
            case .expense:
                return "Expense"
            }
        }
        
        var color: String {
            switch self {
            case .income:
                return "#4CAF50" // Green
            case .expense:
                return "#F44336" // Red
            }
        }
    }
    
    init(userId: String, amount: Double, type: TransactionType, categoryId: String, categoryName: String, merchantId: String? = nil, merchantName: String? = nil, description: String? = nil, date: Date = Date(), location: Location? = nil, imageURL: String? = nil) {
        self.userId = userId
        self.amount = amount
        self.type = type
        self.categoryId = categoryId
        self.categoryName = categoryName
        self.merchantId = merchantId
        self.merchantName = merchantName
        self.description = description
        self.date = date
        self.location = location
        self.imageURL = imageURL
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - Category Model
struct Category: Codable, Identifiable {
    @DocumentID var id: String?
    var name: String
    var icon: String
    var color: String
    var isDefault: Bool
    var userId: String?
    var createdAt: Date
    
    init(name: String, icon: String, color: String, isDefault: Bool = false, userId: String? = nil) {
        self.name = name
        self.icon = icon
        self.color = color
        self.isDefault = isDefault
        self.userId = userId
        self.createdAt = Date()
    }
    
    // Shared default categories
    static let defaultCategories: [Category] = [
        Category(name: "Dining", icon: "🍽️", color: "#FF9800", isDefault: true),
        Category(name: "Transport", icon: "🚗", color: "#2196F3", isDefault: true),
        Category(name: "Shopping", icon: "🛍️", color: "#E91E63", isDefault: true),
        Category(name: "Entertainment", icon: "🎮", color: "#9C27B0", isDefault: true),
        Category(name: "Healthcare", icon: "🏥", color: "#F44336", isDefault: true),
        Category(name: "Education", icon: "📚", color: "#3F51B5", isDefault: true),
        Category(name: "Housing", icon: "🏠", color: "#795548", isDefault: true),
        Category(name: "Salary", icon: "💰", color: "#4CAF50", isDefault: true),
        Category(name: "Bonus", icon: "🎁", color: "#8BC34A", isDefault: true),
        Category(name: "Investments", icon: "📈", color: "#CDDC39", isDefault: true),
        Category(name: "Part-time", icon: "💼", color: "#FFC107", isDefault: true),
        Category(name: "Transfer", icon: "💸", color: "#00BCD4", isDefault: true),
        Category(name: "Gifts", icon: "🎀", color: "#FF5722", isDefault: true),
        Category(name: "Other", icon: "📦", color: "#607D8B", isDefault: true)
    ]

    var displayName: String {
        DisplayText.category(name)
    }
}

// MARK: - Merchant Model
struct Merchant: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String
    var merchantKey: String // Normalized merchant name
    var merchantDisplayName: String // Original display name
    var note: MerchantNote
    var stats: MerchantStats
    var recentTransactions: [RecentTransaction] // Recent transactions
    var createdAt: Date
    var updatedAt: Date
    
    // Legacy compatibility fields
    var name: String { merchantDisplayName }
    var category: String { DisplayText.category(note.category) }
    var location: Location? { note.location }
    var isFrequent: Bool { stats.visitCount >= 5 }
    var transactionCount: Int { stats.visitCount }
    
    init(userId: String, merchantKey: String, merchantDisplayName: String, note: MerchantNote = MerchantNote(), stats: MerchantStats = MerchantStats()) {
        self.userId = userId
        self.merchantKey = merchantKey
        self.merchantDisplayName = merchantDisplayName
        self.note = note
        self.stats = stats
        self.recentTransactions = []
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // Convenience initializer
    init(userId: String, merchantKey: String, merchantDisplayName: String) {
        self.init(userId: userId, merchantKey: merchantKey, merchantDisplayName: merchantDisplayName, note: MerchantNote(), stats: MerchantStats())
    }
}

// MARK: - Recent Transaction Model
struct RecentTransaction: Codable, Identifiable {
    var id: String
    var amount: Double
    var date: Date
    var categoryName: String
    var categoryId: String
    var type: Transaction.TransactionType
    
    init(id: String, amount: Double, date: Date, categoryName: String, categoryId: String, type: Transaction.TransactionType) {
        self.id = id
        self.amount = amount
        self.date = date
        self.categoryName = categoryName
        self.categoryId = categoryId
        self.type = type
    }
}

// MARK: - Merchant Note Model
struct MerchantNote: Codable {
    var rating: Int? // Rating from 1 to 5
    var verdict: MerchantVerdict? // Recommendation status
    var tips: [String] // Quick tips
    var pros: [String] // Pros
    var cons: [String] // Cons
    var raw: String? // Raw review text
    var category: String? // Merchant category
    var location: Location? // Location info
    
    enum MerchantVerdict: String, CaseIterable, Codable {
        case recommended = "recommended"
        case avoid = "avoid"
        case neutral = "neutral"
        
        var displayName: String {
            switch self {
            case .recommended:
                return "Recommended"
            case .avoid:
                return "Avoid"
            case .neutral:
                return "Neutral"
            }
        }
        
        var color: String {
            switch self {
            case .recommended:
                return "#4CAF50" // Green
            case .avoid:
                return "#F44336" // Red
            case .neutral:
                return "#FF9800" // Orange
            }
        }
    }
    
    init(rating: Int? = nil, verdict: MerchantVerdict? = nil, tips: [String] = [], pros: [String] = [], cons: [String] = [], raw: String? = nil, category: String? = nil, location: Location? = nil) {
        self.rating = rating
        self.verdict = verdict
        self.tips = tips
        self.pros = pros
        self.cons = cons
        self.raw = raw
        self.category = category
        self.location = location
    }
}

// MARK: - Merchant Stats Model
struct MerchantStats: Codable {
    var totalSpending: Double // Total spending
    var visitCount: Int // Visit count
    var lastVisitDate: Date? // Last spend date
    
    init(totalSpending: Double = 0.0, visitCount: Int = 0, lastVisitDate: Date? = nil) {
        self.totalSpending = totalSpending
        self.visitCount = visitCount
        self.lastVisitDate = lastVisitDate
    }
}

// MARK: - Location Model
struct Location: Codable {
    var latitude: Double
    var longitude: Double
    var address: String?
    var city: String?
    var country: String?
    
    init(latitude: Double, longitude: Double, address: String? = nil, city: String? = nil, country: String? = nil) {
        self.latitude = latitude
        self.longitude = longitude
        self.address = address
        self.city = city
        self.country = country
    }
}

// MARK: - Budget Model
struct Budget: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String
    var categoryId: String
    var categoryName: String
    var amount: Double
    var period: BudgetPeriod
    var startDate: Date
    var endDate: Date
    var spent: Double
    var createdAt: Date
    var updatedAt: Date
    
    enum BudgetPeriod: String, CaseIterable, Codable {
        case daily = "daily"
        case weekly = "weekly"
        case monthly = "monthly"
        case yearly = "yearly"
        
        var displayName: String {
            switch self {
            case .daily:
                return "Daily"
            case .weekly:
                return "Weekly"
            case .monthly:
                return "Monthly"
            case .yearly:
                return "Yearly"
            }
        }
    }
    
    var remainingAmount: Double {
        return max(0, amount - spent)
    }
    
    var progressPercentage: Double {
        return amount > 0 ? min(1.0, spent / amount) : 0
    }
    
    var isOverBudget: Bool {
        return spent > amount
    }
    
    init(userId: String, categoryId: String, categoryName: String, amount: Double, period: BudgetPeriod, startDate: Date, endDate: Date, spent: Double = 0) {
        self.userId = userId
        self.categoryId = categoryId
        self.categoryName = categoryName
        self.amount = amount
        self.period = period
        self.startDate = startDate
        self.endDate = endDate
        self.spent = spent
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

enum StatisticsPeriod: String, CaseIterable, Codable {
    case day = "day"
    case week = "week"
    case month = "month"
    case year = "year"
    
    var displayName: String {
        switch self {
        case .day:
            return "Today"
        case .week:
            return "This Week"
        case .month:
            return "This Month"
        case .year:
            return "This Year"
        }
    }
}

// MARK: - Statistics Model
public struct TransactionStatistics: Codable {
    var totalIncome: Double
    var totalExpense: Double
    var netAmount: Double
    var transactionCount: Int
    var categoryBreakdown: [CategoryStatistic]
    var monthlyTrend: [MonthlyStatistic]
    var period: StatisticsPeriod
    
    var balance: Double {
        return totalIncome - totalExpense
    }
}

struct CategoryStatistic: Codable, Identifiable {
    var id = UUID()
    var categoryId: String
    var categoryName: String
    var categoryIcon: String
    var categoryColor: String
    var amount: Double
    var percentage: Double
    var transactionCount: Int
    var type: Transaction.TransactionType
}

struct MonthlyStatistic: Codable, Identifiable {
    var id = UUID()
    var month: String
    var income: Double
    var expense: Double
    var net: Double
    var date: Date
}

// MARK: - Notification Extensions
extension Notification.Name {
    static let transactionAdded = Notification.Name("transactionAdded")
    static let transactionUpdated = Notification.Name("transactionUpdated")
    static let transactionDeleted = Notification.Name("transactionDeleted")
    static let categoriesUpdated = Notification.Name("categoriesUpdated")
    static let merchantsUpdated = Notification.Name("merchantsUpdated")
    static let budgetUpdated = Notification.Name("budgetUpdated")
}

extension Transaction {
    var displayCategoryName: String {
        DisplayText.category(categoryName)
    }

    var displayMerchantName: String {
        guard let merchantName, !merchantName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "Unknown merchant"
        }
        return merchantName
    }
}

extension RecentTransaction {
    var displayCategoryName: String {
        DisplayText.category(categoryName)
    }
}

extension Merchant {
    var displayCategoryName: String {
        DisplayText.merchantCategory(note.category)
    }
}

extension CategoryStatistic {
    var displayCategoryName: String {
        DisplayText.category(categoryName)
    }
}

enum DisplayText {
    static let englishLocale = Locale(identifier: "en_US")

    private static let englishMap: [String: String] = [
        "\u{6536}\u{5165}": "Income",
        "\u{652F}\u{51FA}": "Expense",
        "\u{9910}\u{996E}": "Dining",
        "\u{4EA4}\u{901A}": "Transport",
        "\u{8D2D}\u{7269}": "Shopping",
        "\u{5A31}\u{4E50}": "Entertainment",
        "\u{533B}\u{7597}": "Healthcare",
        "\u{6559}\u{80B2}": "Education",
        "\u{4F4F}\u{623F}": "Housing",
        "\u{5DE5}\u{8D44}": "Salary",
        "\u{5956}\u{91D1}": "Bonus",
        "\u{6295}\u{8D44}": "Investments",
        "\u{517C}\u{804C}": "Part-time",
        "\u{8F6C}\u{8D26}": "Transfer",
        "\u{793C}\u{54C1}": "Gifts",
        "\u{5176}\u{4ED6}": "Other",
        "\u{63A8}\u{8350}": "Recommended",
        "\u{4E2D}\u{6027}": "Neutral",
        "\u{907F}\u{514D}": "Avoid",
        "\u{6BCF}\u{65E5}": "Daily",
        "\u{6BCF}\u{5468}": "Weekly",
        "\u{6BCF}\u{6708}": "Monthly",
        "\u{6BCF}\u{5E74}": "Yearly",
        "\u{4ECA}\u{65E5}": "Today",
        "\u{672C}\u{5468}": "This Week",
        "\u{672C}\u{6708}": "This Month",
        "\u{672C}\u{5E74}": "This Year",
        "\u{672A}\u{5206}\u{7C7B}": "Uncategorized",
        "\u{672A}\u{8BBE}\u{7F6E}": "Not set",
        "\u{672A}\u{77E5}": "Unknown",
        "\u{672A}\u{77E5}\u{5546}\u{5BB6}": "Unknown merchant",
        "\u{7528}\u{6237}": "User"
    ]

    static func english(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return value }
        return englishMap[trimmed] ?? trimmed
    }

    static func category(_ value: String?, fallback: String = "Other") -> String {
        guard let value else { return fallback }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return fallback }
        return english(trimmed)
    }

    static func merchantCategory(_ value: String?) -> String {
        category(value, fallback: "Uncategorized")
    }

    static func profileValue(_ value: String?) -> String {
        guard let value else { return "Not set" }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "Not set" }
        return english(trimmed)
    }
}
