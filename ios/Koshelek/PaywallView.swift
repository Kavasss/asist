import StoreKit
import SwiftUI

struct PaywallView: View {
    @EnvironmentObject var purchases: Purchases
    @Environment(\.dismiss) private var dismiss

    @State private var selectedId = Purchases.yearlyId
    @State private var trialEligible: Set<String> = []

    private var selected: StoreKit.Product? {
        purchases.products.first { $0.id == selectedId } ?? purchases.products.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    header
                    features
                    plans
                    buyButton
                    legal
                }
                .padding(20)
            }
            .background(AppBackground())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.secondary) }
                }
            }
            .task { await checkTrials() }
            .onChange(of: purchases.isPro) { pro in
                if pro { dismiss() }
            }
            .alert(purchases.errorMessage ?? "",
                   isPresented: Binding(get: { purchases.errorMessage != nil },
                                        set: { if !$0 { purchases.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "crown.fill")
                .font(.system(size: 48))
                .foregroundStyle(.yellow)
                .padding(.top, 8)
            Text("Кошелёк Pro").font(.largeTitle.bold())
            Text("Полный учёт бизнеса и склада в одном приложении")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 14) {
            feature("briefcase.fill", "Бизнес", "Приходы, расходы и прибыль по категориям")
            feature("shippingbox.fill", "Склад в кг и шт", "Приход, продажа, списание и остатки")
            feature("arrow.triangle.2.circlepath", "Всё связано", "Продажи и закупки сразу попадают в финансы")
            feature("exclamationmark.triangle.fill", "Контроль остатков", "Подсветка товаров, которых мало")
            feature("tablecells.fill", "Выгрузка в Excel", "Все записи и склад одним файлом")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.glassStrong))
    }

    private func feature(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).bold()
                Text(text).font(.subheadline).foregroundColor(.secondary)
            }
        }
    }

    @ViewBuilder private var plans: some View {
        if purchases.products.isEmpty {
            VStack(spacing: 10) {
                if purchases.loadFailed {
                    Text("Не удалось загрузить цены. Проверьте интернет.")
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Повторить") { Task { await purchases.loadProducts() } }
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, minHeight: 100)
        } else {
            VStack(spacing: 10) {
                ForEach(purchases.products) { product in
                    planCard(product)
                }
            }
        }
    }

    private func planCard(_ product: StoreKit.Product) -> some View {
        let isSelected = selected?.id == product.id
        let isYearly = product.id == Purchases.yearlyId
        return Button { selectedId = product.id } label: {
            HStack {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isSelected ? .accentColor : .secondary)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(isYearly ? "Год" : "Месяц").font(.headline)
                        if isYearly, let saving = yearlySaving {
                            Text("−\(saving)%")
                                .font(.caption.bold())
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Capsule().fill(Color.green))
                                .foregroundColor(.white)
                        }
                    }
                    if trialEligible.contains(product.id),
                       let period = product.subscription?.introductoryOffer?.period {
                        Text("\(period.russian) бесплатно").font(.caption).foregroundColor(.green)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(product.displayPrice).font(.headline)
                    Text(isYearly ? "в год" : "в месяц").font(.caption).foregroundColor(.secondary)
                    if isYearly {
                        Text(monthlyEquivalent(product) + " / мес").font(.caption2).foregroundColor(.secondary)
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.glassStrong))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(isSelected ? Color.accentColor : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private var yearlySaving: Int? {
        guard let m = purchases.monthly, let y = purchases.yearly else { return nil }
        let full = NSDecimalNumber(decimal: m.price * 12).doubleValue
        let year = NSDecimalNumber(decimal: y.price).doubleValue
        guard full > 0, year < full else { return nil }
        return Int(((full - year) / full * 100).rounded())
    }

    private func monthlyEquivalent(_ product: StoreKit.Product) -> String {
        let perMonth = product.price / 12
        return perMonth.formatted(product.priceFormatStyle)
    }

    private var buyButton: some View {
        VStack(spacing: 10) {
            Button {
                guard let product = selected else { return }
                Task { await purchases.buy(product) }
            } label: {
                ZStack {
                    if purchases.isBusy {
                        ProgressView().tint(.white)
                    } else {
                        Text(buyTitle).font(.headline)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 28)
                .padding(.vertical, 14)
            }
            .buttonStyle(GlowButtonStyle())
            .disabled(selected == nil || purchases.isBusy)

            if let product = selected {
                Text(priceLine(product))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button("Восстановить покупки") { Task { await purchases.restore() } }
                .font(.subheadline)
                .disabled(purchases.isBusy)
        }
    }

    private var buyTitle: String {
        guard let product = selected else { return "Оформить подписку" }
        return trialEligible.contains(product.id) ? "Попробовать бесплатно" : "Оформить подписку"
    }

    private func priceLine(_ product: StoreKit.Product) -> String {
        let per = product.id == Purchases.yearlyId ? "в год" : "в месяц"
        if trialEligible.contains(product.id), let period = product.subscription?.introductoryOffer?.period {
            return "\(period.russian) бесплатно, затем \(product.displayPrice) \(per). Отменить можно в любой момент."
        }
        return "\(product.displayPrice) \(per). Отменить можно в любой момент."
    }

    private var legal: some View {
        VStack(spacing: 8) {
            Text("Подписка продлевается автоматически, если не отменить её как минимум за 24 часа до конца текущего периода. Оплата списывается с вашего Apple ID при подтверждении покупки. Управлять подпиской и отменить её можно в настройках Apple ID.")
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 16) {
                Link("Конфиденциальность", destination: Purchases.privacyURL)
                Link("Условия использования", destination: Purchases.termsURL)
            }
            .font(.caption)
        }
    }

    private func checkTrials() async {
        var set: Set<String> = []
        for product in purchases.products where await purchases.isEligibleForTrial(product) {
            set.insert(product.id)
        }
        trialEligible = set
    }
}

/// Показывает содержимое только с подпиской, иначе — экран с предложением Pro.
struct ProGate<Content: View>: View {
    @EnvironmentObject var purchases: Purchases
    let title: String
    let icon: String
    let text: String
    @ViewBuilder let content: () -> Content

    @State private var showPaywall = false

    var body: some View {
        if purchases.isPro {
            content()
        } else {
            NavigationStack {
                VStack(spacing: 16) {
                    Spacer()
                    Image(systemName: icon)
                        .font(.system(size: 56))
                        .foregroundStyle(LinearGradient(colors: [Theme.accentSoft, Theme.teal], startPoint: .top, endPoint: .bottom))
                        .shadow(color: Theme.accent.opacity(0.7), radius: 18)
                    Text(title).font(.title.bold())
                    Text(text)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 32)
                    Button {
                        showPaywall = true
                    } label: {
                        Label("Открыть с Pro", systemImage: "crown.fill")
                            .frame(maxWidth: 260)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(GlowButtonStyle())
                    .padding(.top, 8)
                    Spacer()
                    Spacer()
                }
                .frame(maxWidth: .infinity)
                .background(AppBackground())
                .navigationTitle(title)
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView().environmentObject(purchases)
            }
        }
    }
}
