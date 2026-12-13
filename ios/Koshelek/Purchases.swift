import StoreKit
import SwiftUI

/// Уровни подписки. Обе подписки в одной группе Apple, поэтому между ними можно
/// переходить (апгрейд / даунгрейд), а бесплатная неделя даётся один раз.
enum Tier: Int, Comparable, CaseIterable, Identifiable {
    case personal = 1
    case pro = 2

    var id: Int { rawValue }
    var title: String { self == .personal ? "Личное" : "Всё включено" }
    var subtitle: String {
        self == .personal ? "Личные доходы и расходы" : "Личное, бизнес, склад и Excel"
    }

    static func < (a: Tier, b: Tier) -> Bool { a.rawValue < b.rawValue }
}

@MainActor
final class Purchases: ObservableObject {
    static let personalMonthly = "com.egorkasatkin.koshelek.personal.monthly"
    static let personalYearly = "com.egorkasatkin.koshelek.personal.yearly"
    static let proMonthly = "com.egorkasatkin.koshelek.pro.monthly"
    static let proYearly = "com.egorkasatkin.koshelek.pro.yearly"
    static let productIds = [personalMonthly, personalYearly, proMonthly, proYearly]

    static let privacyURL = URL(string: "https://claude.ai/artifact/WzS3Yny8Ur4nHuXkbDRwRb")!
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    static func id(_ tier: Tier, yearly: Bool) -> String {
        switch (tier, yearly) {
        case (.personal, false): return personalMonthly
        case (.personal, true): return personalYearly
        case (.pro, false): return proMonthly
        case (.pro, true): return proYearly
        }
    }

    static func tier(of productId: String) -> Tier? {
        if productId == proMonthly || productId == proYearly { return .pro }
        if productId == personalMonthly || productId == personalYearly { return .personal }
        return nil
    }

    @Published private(set) var products: [StoreKit.Product] = []
    /// Активный уровень подписки, nil — подписки нет.
    @Published private(set) var tier: Tier?
    @Published private(set) var activeProductId: String?
    @Published private(set) var expirationDate: Date?
    @Published private(set) var isTrial = false
    @Published private(set) var willRenew = true
    @Published private(set) var isBusy = false
    @Published private(set) var loadFailed = false
    @Published private(set) var trialAvailable = false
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

    func has(_ needed: Tier) -> Bool {
        guard let tier else { return false }
        return tier >= needed
    }

    var isPro: Bool { has(.pro) }

    func product(_ tier: Tier, yearly: Bool) -> StoreKit.Product? {
        let id = Self.id(tier, yearly: yearly)
        return products.first { $0.id == id }
    }

    func loadProducts() async {
        loadFailed = false
        do {
            let loaded = try await StoreKit.Product.products(for: Self.productIds)
            products = loaded
            loadFailed = loaded.isEmpty
            if let any = loaded.first, let sub = any.subscription, sub.introductoryOffer?.paymentMode == .freeTrial {
                trialAvailable = await sub.isEligibleForIntroOffer
            } else {
                trialAvailable = false
            }
        } catch {
            loadFailed = true
        }
    }

    func refresh() async {
        var best: Tier?
        var active: String?
        var expires: Date?
        var trial = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result,
                  let tier = Self.tier(of: t.productID),
                  t.revocationDate == nil else { continue }
            if let exp = t.expirationDate, exp < Date() { continue }
            if best == nil || tier > best! {
                best = tier
                active = t.productID
                expires = t.expirationDate
                trial = t.offerType == .introductory
            }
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
        tier = best
        activeProductId = active
        expirationDate = expires
        isTrial = trial
        willRenew = renew
        if let any = products.first, let sub = any.subscription {
            trialAvailable = sub.introductoryOffer?.paymentMode == .freeTrial ? await sub.isEligibleForIntroOffer : false
        }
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
        if tier == nil {
            errorMessage = "Активная подписка на этом Apple ID не найдена."
        }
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
