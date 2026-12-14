import SwiftUI
import UniformTypeIdentifiers

private struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @State private var share: ShareItem?
    @State private var showPaywall = false
    @State private var manageSubscription = false
    @AppStorage("palette") private var paletteId = "blue"
    @State private var importing = false
    @State private var confirmReset = false
    @State private var message: String?

    @AppStorage("lang") private var langId = L10n.systemDefault.rawValue

    /// Символ и название валюты. Первые четыре — основные.
    private let currencies: [(String, String)] = [
        ("zł", "Польский злотый"), ("₽", "Российский рубль"), ("$", "Доллар США"), ("€", "Евро"),
        ("₴", "Украинская гривна"), ("₸", "Казахстанский тенге"), ("Br", "Белорусский рубль"),
        ("£", "Фунт стерлингов"), ("Kč", "Чешская крона"), ("₾", "Грузинский лари"),
    ]

    /// Список валют; если выбрана валюта не из списка (старая версия), показываем и её.
    private var currencyOptions: [(String, String)] {
        currencies.contains { $0.0 == store.data.currency }
            ? currencies
            : currencies + [(store.data.currency, store.data.currency)]
    }

    var body: some View {
        NavigationStack {
            Form {
                subscriptionSection

                Section(tr("Оформление")) {
                    PalettePicker(selection: $paletteId)
                }
                .glassRow()

                Section(tr("Язык и валюта")) {
                    Picker(selection: $langId) {
                        ForEach(Lang.allCases) { l in
                            Text("\(l.flag)  \(l.nativeName)").tag(l.rawValue)
                        }
                    } label: {
                        Label(tr("Язык"), systemImage: "globe")
                    }
                    Picker(selection: $store.data.currency) {
                        ForEach(currencyOptions, id: \.0) { c in
                            Text("\(tr(c.1)) (\(c.0))").tag(c.0)
                        }
                    } label: {
                        Label(tr("Валюта"), systemImage: "banknote")
                    }
                }
.glassRow()

                Section(tr("Категории")) {
                    NavigationLink(tr("Личное — расходы")) { CategoriesView(scope: .personal, kind: .expense) }
                    NavigationLink(tr("Личное — доходы")) { CategoriesView(scope: .personal, kind: .income) }
                    NavigationLink(tr("Бизнес — расходы")) { CategoriesView(scope: .business, kind: .expense) }
                    NavigationLink(tr("Бизнес — доходы")) { CategoriesView(scope: .business, kind: .income) }
                }
.glassRow()

                Section {
                    Button {
                        run { share = ShareItem(url: try store.exportJSON()) }
                    } label: {
                        Label(tr("Сохранить резервную копию"), systemImage: "square.and.arrow.up")
                    }
                    Button {
                        importing = true
                    } label: {
                        Label(tr("Восстановить из копии"), systemImage: "square.and.arrow.down")
                    }
                    Button {
                        if purchases.isPro {
                            run { share = ShareItem(url: try store.exportCSV()) }
                        } else {
                            showPaywall = true
                        }
                    } label: {
                        HStack {
                            Label(tr("Выгрузить в Excel (CSV)"), systemImage: "tablecells")
                            if !purchases.isPro {
                                Spacer()
                                Image(systemName: "crown.fill").foregroundColor(.yellow)
                            }
                        }
                    }
                } header: {
                    Text(tr("Данные"))
                } footer: {
                    Text(tr("Все данные хранятся только на этом iPhone. Делайте резервную копию (например, в «Файлы» → iCloud Drive), чтобы не потерять их при смене телефона."))
                }
.glassRow()

                Section {
                    Button(tr("Удалить все данные"), role: .destructive) { confirmReset = true }
                }
.glassRow()

                Section {
                    LabeledContent(tr("Записей"), value: "\(store.data.entries.count)")
                    LabeledContent(tr("Товаров"), value: "\(store.data.products.count)")
                    LabeledContent(tr("Версия"), value: appVersion)
                    Link(tr("Политика конфиденциальности"), destination: Purchases.privacyURL)
                    Link(tr("Условия использования"), destination: Purchases.termsURL)
                }
.glassRow()
            }
.appListStyle()
.tabBarSpace()
            .navigationTitle(tr("Ещё"))
            .sheet(isPresented: $showPaywall) {
                PaywallView(required: purchases.tier == .personal ? .pro : .personal).environmentObject(purchases)
            }
            .manageSubscriptionsSheet(isPresented: $manageSubscription)
            .alert(purchases.errorMessage ?? "",
                   isPresented: Binding(get: { purchases.errorMessage != nil && !showPaywall },
                                        set: { if !$0 { purchases.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            }
            .sheet(item: $share) { item in
                ActivityView(items: [item.url])
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    run {
                        try store.importJSON(from: url)
                        message = tr("Данные восстановлены")
                    }
                case .failure(let err):
                    message = err.localizedDescription
                }
            }
            .confirmationDialog(tr("Удалить все записи, товары и историю склада?"),
                                isPresented: $confirmReset, titleVisibility: .visible) {
                Button(tr("Удалить всё"), role: .destructive) { store.resetAll() }
            } message: {
                Text(tr("Это нельзя отменить. Сначала сохраните резервную копию."))
            }
            .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    @ViewBuilder private var subscriptionSection: some View {
        Section {
            if let tier = purchases.tier {
                HStack {
                    Image(systemName: "crown.fill").foregroundColor(Theme.amber)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tr("Подписка «%@»", "\(tier.title)") + (purchases.isTrial ? tr(" · пробный период") : "")).bold()
                        if let date = purchases.expirationDate {
                            Text(purchases.willRenew ? tr("Продлится %@", Fmt.shortDate.string(from: date)) : tr("Действует до %@", Fmt.shortDate.string(from: date)))
                                .font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
                if tier == .personal {
                    Button(tr("Перейти на «Всё включено» — бизнес и склад")) { showPaywall = true }
                }
                Button(tr("Управлять подпиской")) { manageSubscription = true }
            } else {
                Button {
                    showPaywall = true
                } label: {
                    HStack {
                        Image(systemName: "crown.fill").foregroundColor(.yellow)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(purchases.trialAvailable ? tr("7 дней бесплатно") : tr("Оформить подписку")).bold().foregroundColor(.primary)
                            Text(tr("Личное — или всё включено: бизнес, склад, Excel")).font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundColor(.secondary)
                    }
                }
                Button(tr("Восстановить покупки")) { Task { await purchases.restore() } }
            }
        } header: {
            Text(tr("Подписка"))
        }
.glassRow()
    }

    private func run(_ action: () throws -> Void) {
        do { try action() } catch { message = tr("Ошибка: %@", "\(error.localizedDescription)") }
    }
}

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

struct CategoriesView: View {
    @EnvironmentObject var store: Store
    let scope: Scope
    let kind: Kind

    @State private var newIcon = ""
    @State private var newName = ""

    private var list: [Category] { store.categories(scope, kind) }

    var body: some View {
        List {
            Section {
                ForEach(list) { cat in
                    HStack {
                        Text(cat.icon)
                        Text(tr(cat.name))
                        Spacer()
                        let used = store.data.entries.filter { $0.categoryId == cat.id }.count
                        if used > 0 {
                            Text("\(used)").foregroundColor(.secondary)
                        }
                    }
                }
                .onDelete(perform: delete)
                .onMove(perform: move)
            } footer: {
                Text(tr("Смахните влево, чтобы удалить. Записи удалённой категории останутся как «Без категории»."))
            }
.glassRow()

            Section(tr("Новая категория")) {
                HStack {
                    TextField("😀", text: $newIcon)
                        .frame(width: 44)
                        .multilineTextAlignment(.center)
                    TextField(tr("Название"), text: $newName)
                }
                Button(tr("Добавить"), action: add)
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
.glassRow()
        }
.appListStyle()
.tabBarSpace()
        .navigationTitle(scope == .personal
            ? (kind == .expense ? tr("Личное — расходы") : tr("Личное — доходы"))
            : (kind == .expense ? tr("Бизнес — расходы") : tr("Бизнес — доходы")))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
    }

    private func add() {
        let icon = newIcon.trimmingCharacters(in: .whitespaces)
        store.data.categories.append(Category(
            id: UUID().uuidString,
            name: newName.trimmingCharacters(in: .whitespaces),
            icon: icon.isEmpty ? "🏷️" : String(icon.prefix(2)),
            scope: scope, kind: kind))
        newIcon = ""
        newName = ""
    }

    private func delete(_ offsets: IndexSet) {
        let ids = Set(offsets.map { list[$0].id })
        store.data.categories.removeAll { ids.contains($0.id) }
    }

    private func move(_ from: IndexSet, _ to: Int) {
        var sub = list
        sub.move(fromOffsets: from, toOffset: to)
        let others = store.data.categories.filter { !($0.scope == scope && $0.kind == kind) }
        store.data.categories = others + sub
    }
}

/// Выбор цветовой темы: ряд кружков с градиентом.
struct PalettePicker: View {
    @Binding var selection: String

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Palette.all) { p in
                let active = p.id == selection
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    selection = p.id
                } label: {
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(RadialGradient(colors: [p.accentSoft, p.accent, p.deep],
                                                     center: .topLeading, startRadius: 2, endRadius: 40))
                                .frame(width: 42, height: 42)
                                .shadow(color: p.accent.opacity(active ? 0.8 : 0), radius: 10)
                            Circle()
                                .stroke(active ? Color.white : Color.white.opacity(0.15), lineWidth: active ? 2.5 : 1)
                                .frame(width: 48, height: 48)
                            if active {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        Text(tr(p.name))
                            .font(.caption2)
                            .foregroundColor(active ? .white : Theme.textDim)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 8)
    }
}
