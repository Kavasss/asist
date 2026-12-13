import StoreKit
import SwiftUI

/// Подписка «Кошелёк Pro» через StoreKit 2.
@MainActor
final class Purchases: ObservableObject {
    static let monthlyId = "com.egorkasatkin.koshelek.pro.monthly"
    static let yearlyId = "com.egorkasatkin.koshelek.pro.yearly"
    static let productIds = [monthlyId, yearlyId]

    static let privacyURL = URL(string: "https://claude.ai/artifact/WzS3Yny8Ur4nHuXkbDRwRb")!
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    @Published private(set) var products: [StoreKit.Product] = []
    @Published private(set) var isPro = false
    @Published private(set) var activeProductId: String?
    @Published private(set) var expirationDate: Date?
    @Published private(set) var willRenew = true
    @Published private(set) var isBusy = false
    @Published private(set) var loadFailed = false
    @Published var errorMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                }
                await self?.refresh()
            }
        }
        Task {
            await loadProducts()
            await refresh()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    var monthly: StoreKit.Product? { products.first { $0.id == Self.monthlyId } }
    var yearly: StoreKit.Product? { products.first { $0.id == Self.yearlyId } }

    func loadProducts() async {
        loadFailed = false
        do {
            let loaded = try await StoreKit.Product.products(for: Self.productIds)
            products = loaded.sorted { $0.price > $1.price }
            loadFailed = loaded.isEmpty
        } catch {
            loadFailed = true
        }
    }

    func refresh() async {
        var pro = false
        var active: String?
        var expires: Date?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result,
                  Self.productIds.contains(t.productID),
                  t.revocationDate == nil else { continue }
            if let exp = t.expirationDate, exp < Date() { continue }
            pro = true
            active = t.productID
            expires = t.expirationDate
        }
        var renew = true
        if let product = products.first(where: { $0.id == active }),
           let statuses = try? await product.subscription?.status {
            for status in statuses {
                if case .verified(let info) = status.renewalInfo, info.currentProductID == active {
                    renew = info.willAutoRenew
                }
            }
        }
        isPro = pro
        activeProductId = active
        expirationDate = expires
        willRenew = renew
    }

    @discardableResult
    func buy(_ product: StoreKit.Product) async -> Bool {
        isBusy = true
        defer { isBusy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    errorMessage = "Покупка не прошла проверку Apple. Попробуйте ещё раз."
                    return false
                }
                await transaction.finish()
                await refresh()
                return true
            case .pending:
                errorMessage = "Покупка ожидает подтверждения (например, «Попросить купить»)."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        return false
    }

    func restore() async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync()
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        await refresh()
        if !isPro {
            errorMessage = "Активная подписка на этом Apple ID не найдена."
        }
    }

    func isEligibleForTrial(_ product: StoreKit.Product) async -> Bool {
        guard let sub = product.subscription, sub.introductoryOffer?.paymentMode == .freeTrial else { return false }
        return await sub.isEligibleForIntroOffer
    }
}

extension StoreKit.Product.SubscriptionPeriod {
    /// «7 дней», «1 месяц», «1 год».
    var russian: String {
        let n = value
        func plural(_ one: String, _ few: String, _ many: String) -> String {
            let m10 = n % 10, m100 = n % 100
            if m10 == 1 && m100 != 11 { return one }
            if (2...4).contains(m10) && !(12...14).contains(m100) { return few }
            return many
        }
        switch unit {
        case .day: return "\(n) \(plural("день", "дня", "дней"))"
        case .week: return n == 1 ? "7 дней" : "\(n * 7) дней"
        case .month: return "\(n) \(plural("месяц", "месяца", "месяцев"))"
        case .year: return "\(n) \(plural("год", "года", "лет"))"
        @unknown default: return "\(n)"
        }
    }
}
