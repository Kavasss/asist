import StoreKit
import SwiftUI

struct PaywallView: View {
    @EnvironmentObject var purchases: Purchases
    @Environment(\.dismiss) private var dismiss

    /// Какой уровень нужен для экрана, с которого открыли оплату.
    var required: Tier = .personal
    /// Можно ли закрыть экран (нельзя, если без подписки приложением не пользоваться).
    var closable = true

    @State private var tier: Tier = .pro
    @State private var yearly = true
    @State private var didSetup = false

    private var selected: StoreKit.Product? { purchases.product(tier, yearly: yearly) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    tierPicker
                    features
                    periodPicker
                    buyButton
                    legal
                }
                .padding(20)
            }
            .background(AppBackground())
            .toolbar {
                if closable {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").foregroundColor(Theme.textDim) }
                    }
                }
            }
            .onAppear {
                guard !didSetup else { return }
                didSetup = true
                tier = required == .pro || purchases.tier == .personal ? .pro : .personal
            }
            .onChange(of: purchases.tier) { _ in
                if purchases.has(required) && closable { dismiss() }
            }
            .alert(purchases.errorMessage ?? "",
                   isPresented: Binding(get: { purchases.errorMessage != nil },
                                        set: { if !$0 { purchases.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
        .interactiveDismissDisabled(!closable)
        // Лист открывается отдельно от главного окна — явно держим тёмную тему, иначе текст становится чёрным.
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "crown.fill")
                .font(.system(size: 46))
                .foregroundStyle(LinearGradient(colors: [Theme.amber, Theme.accentSoft], startPoint: .top, endPoint: .bottom))
                .shadow(color: Theme.amber.opacity(0.5), radius: 16)
                .padding(.top, 8)
            Text(purchases.trialAvailable ? tr("7 дней бесплатно") : tr("Кошелёк Pro"))
                .font(.largeTitle.bold())
            Text(purchases.trialAvailable
                 ? tr("Попробуйте всё бесплатно. Отменить можно в любой момент до конца пробного периода.")
                 : tr("Выберите подписку, чтобы продолжить"))
                .multilineTextAlignment(.center)
                .foregroundColor(Theme.textDim)
        }
    }

    private var tierPicker: some View {
        HStack(spacing: 10) {
            ForEach(Tier.allCases) { t in
                let active = t == tier
                let disabled = t < required
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { tier = t }
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(t.title).font(.headline)
                            Spacer(minLength: 0)
                            Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(active ? Theme.accentSoft : Theme.textDim)
                        }
                        Text(t.subtitle).font(.caption).foregroundColor(Theme.textDim)
                            .fixedSize(horizontal: false, vertical: true)
                        if let p = purchases.product(t, yearly: false) {
                            Text(tr("от %@/мес", "\(p.displayPrice)")).font(.subheadline.bold())
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .glass(16, fill: active ? Theme.accent.opacity(0.22) : Theme.glass)
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(active ? Theme.accentSoft : .clear, lineWidth: 2))
                    .opacity(disabled ? 0.4 : 1)
                }
                .buttonStyle(.plain)
                .disabled(disabled)
            }
        }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 12) {
            feature("person.crop.circle.fill", tr("Личные финансы"), tr("Доходы и расходы по категориям, сводка за месяц"), included: true)
            feature("briefcase.fill", tr("Бизнес"), tr("Приходы, расходы и прибыль"), included: tier == .pro)
            feature("shippingbox.fill", tr("Склад в кг и шт"), tr("Приход, продажа, списание и остатки"), included: tier == .pro)
            feature("tablecells.fill", tr("Выгрузка в Excel"), tr("Все записи и склад одним файлом"), included: tier == .pro)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glass(16)
        .animation(.easeInOut(duration: 0.2), value: tier)
    }

    private func feature(_ icon: String, _ title: String, _ text: String, included: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(included ? Theme.accentSoft : Theme.textDim)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).bold().foregroundColor(.white)
                Text(text).font(.subheadline).foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: included ? "checkmark" : "xmark")
                .font(.footnote.bold())
                .foregroundColor(included ? Theme.green : Theme.textDim)
        }
        .opacity(included ? 1 : 0.5)
    }

    @ViewBuilder private var periodPicker: some View {
        if purchases.products.isEmpty {
            VStack(spacing: 10) {
                if purchases.loadFailed {
                    Text(tr("Не удалось загрузить цены. Проверьте интернет."))
                        .foregroundColor(Theme.textDim)
                        .multilineTextAlignment(.center)
                    Button(tr("Повторить")) { Task { await purchases.loadProducts() } }
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, minHeight: 100)
        } else {
            VStack(spacing: 10) {
                periodCard(yearly: true)
                periodCard(yearly: false)
            }
        }
    }

    private func periodCard(yearly isYearly: Bool) -> some View {
        let product = purchases.product(tier, yearly: isYearly)
        let active = yearly == isYearly
        return Button { yearly = isYearly } label: {
            HStack {
                Image(systemName: active ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(active ? Theme.accentSoft : Theme.textDim)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(isYearly ? tr("Год") : tr("Месяц")).font(.headline)
                        if isYearly, let saving = saving {
                            Text("−\(saving)%")
                                .font(.caption.bold())
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Capsule().fill(Theme.green))
                                .foregroundColor(.black)
                        }
                    }
                    if isYearly, let product {
                        Text(tr("%@ в месяц", monthlyEquivalent(product))).font(.caption).foregroundColor(Theme.textDim)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(product?.displayPrice ?? "—").font(.headline)
                    Text(isYearly ? tr("в год") : tr("в месяц")).font(.caption).foregroundColor(Theme.textDim)
                }
            }
            .padding(14)
            .glass(14, fill: active ? Theme.glassStrong : Theme.glass)
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(active ? Theme.accentSoft : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private var saving: Int? {
        guard let m = purchases.product(tier, yearly: false), let y = purchases.product(tier, yearly: true) else { return nil }
        let full = NSDecimalNumber(decimal: m.price * 12).doubleValue
        let year = NSDecimalNumber(decimal: y.price).doubleValue
        guard full > 0, year < full else { return nil }
        return Int(((full - year) / full * 100).rounded())
    }

    private func monthlyEquivalent(_ product: StoreKit.Product) -> String {
        (product.price / 12).formatted(product.priceFormatStyle)
    }

    private var isCurrent: Bool { selected?.id == purchases.activeProductId }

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
            .disabled(selected == nil || purchases.isBusy || isCurrent)

            if let product = selected {
                Text(priceLine(product))
                    .font(.caption)
                    .foregroundColor(Theme.textDim)
                    .multilineTextAlignment(.center)
            }

            Button(tr("Восстановить покупки")) { Task { await purchases.restore() } }
                .font(.subheadline)
                .disabled(purchases.isBusy)
        }
    }

    private var buyTitle: String {
        if isCurrent { return tr("Это ваша подписка") }
        if purchases.tier == .personal && tier == .pro { return tr("Перейти на «Всё включено»") }
        return purchases.trialAvailable ? tr("Начать 7 дней бесплатно") : tr("Оформить подписку")
    }

    private func priceLine(_ product: StoreKit.Product) -> String {
        let per = yearly ? tr("в год") : tr("в месяц")
        if purchases.trialAvailable, let period = product.subscription?.introductoryOffer?.period {
            return tr("%@ бесплатно, затем %@ %@. Отменить можно в любой момент.", "\(period.localized)", "\(product.displayPrice)", "\(per)")
        }
        return tr("%@ %@. Отменить можно в любой момент.", "\(product.displayPrice)", "\(per)")
    }

    private var legal: some View {
        VStack(spacing: 8) {
            Text(tr("Подписка продлевается автоматически, если не отменить её как минимум за 24 часа до конца текущего периода, включая пробный. Оплата списывается с вашего Apple ID. Управлять подпиской и отменить её можно в настройках Apple ID."))
                .font(.caption2)
                .foregroundColor(Theme.textDim)
                .multilineTextAlignment(.center)
            HStack(spacing: 16) {
                Link(tr("Конфиденциальность"), destination: Purchases.privacyURL)
                Link(tr("Условия использования"), destination: Purchases.termsURL)
            }
            .font(.caption)
        }
    }
}

/// Показывает содержимое, только если подписка нужного уровня активна.
struct ProGate<Content: View>: View {
    @EnvironmentObject var purchases: Purchases
    let required: Tier
    let title: String
    let icon: String
    let text: String
    @ViewBuilder let content: () -> Content

    @State private var showPaywall = false

    var body: some View {
        if purchases.has(required) {
            content()
        } else {
            NavigationStack {
                VStack(spacing: 16) {
                    Spacer()
                    Image(systemName: icon)
                        .font(.system(size: 56))
                        .foregroundStyle(LinearGradient(colors: [Theme.accentSoft, Theme.glow], startPoint: .top, endPoint: .bottom))
                        .shadow(color: Theme.accent.opacity(0.7), radius: 18)
                    Text(title).font(.title.bold())
                    Text(text)
                        .multilineTextAlignment(.center)
                        .foregroundColor(Theme.textDim)
                        .padding(.horizontal, 32)
                    Button {
                        showPaywall = true
                    } label: {
                        Label(buttonTitle, systemImage: "crown.fill")
                            .frame(maxWidth: 280)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(GlowButtonStyle())
                    .padding(.top, 8)
                    if purchases.trialAvailable {
                        Text(tr("Потом от %@ в месяц", "\(purchases.product(required, yearly: false)?.displayPrice ?? "…")"))
                            .font(.caption)
                            .foregroundColor(Theme.textDim)
                    }
                    Spacer()
                    Spacer()
                    Color.clear.frame(height: GlassTabBar.height)
                }
                .frame(maxWidth: .infinity)
                .background(AppBackground())
                .navigationTitle(title)
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView(required: required).environmentObject(purchases)
            }
        }
    }

    private var buttonTitle: String {
        if purchases.tier == .personal { return tr("Перейти на «Всё включено»") }
        return purchases.trialAvailable ? tr("7 дней бесплатно") : tr("Оформить подписку")
    }
}
