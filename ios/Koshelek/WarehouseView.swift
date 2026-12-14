import SwiftUI

struct WarehouseView: View {
    @EnvironmentObject var store: Store
    @State private var search = ""
    @State private var showNewProduct = false

    private var products: [Product] {
        let all = store.data.products.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        let q = search.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? all : all.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    let value = store.data.products.reduce(0) { $0 + store.stockValue($1.id) }
                    let low = store.data.products.filter(store.isLow).count
                    HStack(spacing: 10) {
                        StatTile(title: tr("Товаров"), value: "\(store.data.products.count)", color: Theme.accentSoft)
                        StatTile(title: tr("Мало"), value: "\(low)", color: low > 0 ? Theme.amber : Theme.textDim)
                    }
                    StatTile(title: tr("Стоимость склада (по закупке)"),
                             value: Fmt.money(value, store.data.currency), color: Theme.teal)
                }
.glassRow()

                Section(tr("Остатки")) {
                    if products.isEmpty {
                        Text(search.isEmpty ? tr("Склад пуст. Нажмите «+», чтобы добавить товар.") : tr("Ничего не найдено"))
                            .foregroundColor(.secondary)
                    }
                    ForEach(products) { p in
                        NavigationLink(value: p.id) {
                            ProductRow(product: p)
                        }
                    }
                }
.glassRow()
            }
.appListStyle()
.tabBarSpace()
            .searchable(text: $search, prompt: tr("Поиск товара"))
            .navigationTitle(tr("Склад"))
            .navigationDestination(for: UUID.self) { id in
                ProductDetailView(productId: id)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showNewProduct = true } label: {
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showNewProduct) {
                ProductEditor(product: nil).environmentObject(store)
            }
        }
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundColor(Theme.textDim)
            Text(value).font(.title3.bold()).foregroundColor(color).lineLimit(1).minimumScaleFactor(0.6)
                .shadow(color: color.opacity(0.5), radius: 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .glass(16, fill: Theme.glassStrong)
    }
}

struct ProductRow: View {
    @EnvironmentObject var store: Store
    let product: Product

    var body: some View {
        let qty = store.stock(product.id)
        let low = store.isLow(product)
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(product.name).font(.headline)
                if low {
                    Label(tr("Мало на складе"), systemImage: "exclamationmark.triangle.fill")
                        .font(.caption).foregroundColor(.orange)
                }
            }
            Spacer()
            Text("\(Fmt.qty(qty)) \(product.unit.label)")
                .font(.title3.bold())
                .foregroundColor(qty < 0 ? .red : (low ? .orange : .primary))
        }
        .padding(.vertical, 2)
    }
}

struct ProductDetailView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let productId: UUID

    @State private var newMove: MoveType?
    @State private var editProduct = false
    @State private var confirmDelete = false

    var body: some View {
        if let product = store.product(productId) {
            content(product)
        } else {
            Text(tr("Товар удалён")).foregroundColor(.secondary)
        }
    }

    private func content(_ p: Product) -> some View {
        let cur = store.data.currency
        let unit = p.unit.label
        let qty = store.stock(p.id)
        return List {
            Section {
                VStack(spacing: 6) {
                    Text(tr("Остаток")).foregroundColor(.secondary)
                    Text("\(Fmt.qty(qty)) \(unit)")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundColor(qty < 0 ? .red : .primary)
                    if store.isLow(p) {
                        Label(tr("Мало на складе (минимум %@ %@)", "\(Fmt.qty(p.minStock))", "\(unit)"),
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote).foregroundColor(.orange)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)

                HStack(spacing: 8) {
                    moveButton(.incoming, Theme.green)
                    moveButton(.sale, Theme.accentSoft)
                    moveButton(.writeoff, Theme.textDim)
                }
            }
.glassRow()

            Section(tr("Сводка")) {
                LabeledContent(tr("Пришло всего"), value: "\(Fmt.qty(store.totalQty(p.id, .incoming))) \(unit)")
                LabeledContent(tr("Продано"), value: "\(Fmt.qty(store.totalQty(p.id, .sale))) \(unit)")
                LabeledContent(tr("Списано"), value: "\(Fmt.qty(store.totalQty(p.id, .writeoff))) \(unit)")
                LabeledContent(tr("Средняя цена закупки"), value: Fmt.money(store.averageCost(p.id), cur) + " / \(unit)")
                LabeledContent(tr("Стоимость остатка"), value: Fmt.money(store.stockValue(p.id), cur))
                LabeledContent(tr("Выручка от продаж"), value: Fmt.money(store.revenue(p.id), cur))
            }
.glassRow()

            Section(tr("История")) {
                let moves = store.movements(of: p.id)
                if moves.isEmpty {
                    Text(tr("Движений пока нет")).foregroundColor(.secondary)
                }
                ForEach(moves) { m in
                    MovementRow(move: m, unit: unit, currency: cur)
                }
                .onDelete { offsets in
                    offsets.map { moves[$0].id }.forEach(store.deleteMovement)
                }
            }
.glassRow()
        }
.appListStyle()
.tabBarSpace()
        .navigationTitle(p.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button { editProduct = true } label: { Label(tr("Изменить товар"), systemImage: "pencil") }
                    Button(role: .destructive) { confirmDelete = true } label: {
                        Label(tr("Удалить товар"), systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(item: $newMove) { type in
            MovementEditor(product: p, initialType: type).environmentObject(store)
        }
        .sheet(isPresented: $editProduct) {
            ProductEditor(product: p).environmentObject(store)
        }
        .confirmationDialog(tr("Удалить «%@» и всю историю движений?", "\(p.name)"),
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(tr("Удалить"), role: .destructive) {
                dismiss()
                store.deleteProduct(p.id)
            }
        } message: {
            Text(tr("Записи в финансах бизнеса останутся."))
        }
    }

    private func moveButton(_ type: MoveType, _ color: Color) -> some View {
        Button { newMove = type } label: {
            VStack(spacing: 4) {
                Image(systemName: type.icon).font(.title2)
                Text(type.title).font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .buttonStyle(.bordered)
        .tint(color)
    }
}

struct MovementRow: View {
    let move: Movement
    let unit: String
    let currency: String

    var body: some View {
        HStack {
            Image(systemName: move.type.icon)
                .foregroundColor(move.type == .incoming ? .green : (move.type == .sale ? .blue : .gray))
                .font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text(move.type.title)
                Text(Fmt.shortDate.string(from: move.date) + (move.note.isEmpty ? "" : " · " + tr(move.note)))
                    .font(.caption).foregroundColor(.secondary).lineLimit(2)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text((move.type == .incoming ? "+" : "−") + "\(Fmt.qty(move.qty)) \(unit)").bold()
                if move.price > 0 {
                    Text("\(Fmt.money(move.price, currency))/\(unit) = \(Fmt.money(move.total, currency))")
                        .font(.caption).foregroundColor(.secondary)
                }
            }
        }
    }
}

struct ProductEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let product: Product?

    @State private var name: String
    @State private var unit: StockUnit
    @State private var minText: String
    @State private var startQtyText = ""
    @State private var startPriceText = ""

    init(product: Product?) {
        self.product = product
        _name = State(initialValue: product?.name ?? "")
        _unit = State(initialValue: product?.unit ?? .kg)
        _minText = State(initialValue: product.map { Fmt.number($0.minStock) } ?? "")
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(tr("Название товара"), text: $name)
                    Picker(tr("Единица измерения"), selection: $unit) {
                        Text(tr("Килограммы (кг)")).tag(StockUnit.kg)
                        Text(tr("Штуки (шт)")).tag(StockUnit.pcs)
                    }
                }
.glassRow()
                Section {
                    HStack {
                        TextField(tr("Минимальный остаток"), text: $minText).keyboardType(.decimalPad)
                        Text(unit.label).foregroundColor(.secondary)
                    }
                } footer: {
                    Text(tr("Когда остаток опустится до этого значения, товар подсветится как «мало на складе». Можно оставить пустым."))
                }
.glassRow()
                if product == nil {
                    Section {
                        HStack {
                            TextField(tr("Начальный остаток"), text: $startQtyText).keyboardType(.decimalPad)
                            Text(unit.label).foregroundColor(.secondary)
                        }
                        HStack {
                            TextField(tr("Цена закупки за 1 %@", "\(unit.label)"), text: $startPriceText).keyboardType(.decimalPad)
                            Text(store.data.currency).foregroundColor(.secondary)
                        }
                    } header: {
                        Text(tr("Уже есть на складе?"))
                    } footer: {
                        Text(tr("Начальный остаток запишется как приход без записи в финансах."))
                    }
.glassRow()
                }
            }
.appListStyle()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(product == nil ? tr("Новый товар") : tr("Товар"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Отмена")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Сохранить"), action: save).disabled(trimmed.isEmpty)
                }
            }
        }
    }

    private func save() {
        var p = product ?? Product(name: trimmed, unit: unit, minStock: 0)
        p.name = trimmed
        p.unit = unit
        p.minStock = max(0, Fmt.parse(minText) ?? 0)
        store.upsert(p)
        if product == nil, let q = Fmt.parse(startQtyText), q > 0 {
            let price = max(0, Fmt.parse(startPriceText) ?? 0)
            store.addMovement(Movement(productId: p.id, type: .incoming, qty: q, price: price,
                                       date: Date(), note: "Начальный остаток"),
                              writeFinance: false)
        }
        dismiss()
    }
}

struct MovementEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let product: Product

    @State private var type: MoveType
    @State private var qtyText = ""
    @State private var priceText = ""
    @State private var date = Date()
    @State private var note = ""
    @State private var writeFinance = true
    @FocusState private var qtyFocused: Bool

    init(product: Product, initialType: MoveType) {
        self.product = product
        _type = State(initialValue: initialType)
    }

    private var unit: String { product.unit.label }
    private var qty: Double? {
        guard let v = Fmt.parse(qtyText), v > 0 else { return nil }
        return v
    }
    private var price: Double { max(0, Fmt.parse(priceText) ?? 0) }
    private var available: Double { store.stock(product.id) }

    private var error: String? {
        guard let q = qty else { return nil }
        if product.unit == .pcs && q != q.rounded() {
            return tr("Для штучного товара укажите целое число")
        }
        if type != .incoming && q > available + 0.000_001 {
            return tr("На складе только %@ %@", "\(Fmt.qty(available))", "\(unit)")
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(tr("Операция"), selection: $type) {
                        ForEach(MoveType.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
.glassRow()

                Section {
                    HStack {
                        TextField(tr("Количество"), text: $qtyText)
                            .keyboardType(.decimalPad)
                            .font(.title2.bold())
                            .focused($qtyFocused)
                        Text(unit).foregroundColor(.secondary)
                    }
                    if type != .writeoff {
                        HStack {
                            TextField(type == .incoming ? tr("Цена закупки за 1 %@", "\(unit)") : tr("Цена продажи за 1 %@", "\(unit)"),
                                      text: $priceText)
                                .keyboardType(.decimalPad)
                            Text(store.data.currency).foregroundColor(.secondary)
                        }
                        if let q = qty, price > 0 {
                            LabeledContent(tr("Сумма"), value: Fmt.money(q * price, store.data.currency))
                                .font(.headline)
                        }
                    }
                    if let error {
                        Text(error).foregroundColor(.red)
                    }
                } header: {
                    Text(product.name)
                } footer: {
                    Text(tr("Сейчас на складе: %@ %@", "\(Fmt.qty(available))", "\(unit)"))
                }
.glassRow()

                if type != .writeoff {
                    Section {
                        Toggle(type == .incoming ? tr("Записать расход «Закупка товара»") : tr("Записать доход «Продажа товара»"),
                               isOn: $writeFinance)
                    } footer: {
                        Text(tr("Сумма автоматически попадёт во вкладку «Бизнес»."))
                    }
.glassRow()
                }

                Section {
                    DatePicker(tr("Дата"), selection: $date, displayedComponents: .date)
                    TextField(type == .writeoff ? tr("Причина (испорчен, брак…)") : tr("Комментарий (поставщик, клиент…)"),
                              text: $note, axis: .vertical)
                }
.glassRow()
            }
.appListStyle()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(type.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Отмена")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Сохранить"), action: save).disabled(qty == nil || error != nil)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(tr("Готово")) { qtyFocused = false; hideKeyboard() }
                }
            }
            .onAppear { qtyFocused = true }
        }
    }

    private func save() {
        guard let q = qty, error == nil else { return }
        let move = Movement(productId: product.id, type: type, qty: q,
                            price: type == .writeoff ? 0 : price, date: date,
                            note: note.trimmingCharacters(in: .whitespacesAndNewlines))
        store.addMovement(move, writeFinance: writeFinance)
        dismiss()
    }
}

func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
