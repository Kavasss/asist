import SwiftUI

struct EntryEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    let scope: Scope
    let entry: MoneyEntry?

    @State private var kind: Kind
    @State private var amountText: String
    @State private var categoryId: String
    @State private var date: Date
    @State private var note: String
    @State private var confirmDelete = false
    @FocusState private var amountFocused: Bool

    init(scope: Scope, entry: MoneyEntry?, initialKind: Kind) {
        self.scope = scope
        self.entry = entry
        _kind = State(initialValue: entry?.kind ?? initialKind)
        _amountText = State(initialValue: entry.map { Fmt.number($0.amount) } ?? "")
        _categoryId = State(initialValue: entry?.categoryId ?? "")
        _date = State(initialValue: entry?.date ?? Date())
        _note = State(initialValue: entry?.note ?? "")
    }

    private var amount: Double? {
        guard let v = Fmt.parse(amountText), v > 0 else { return nil }
        return v
    }

    private var canSave: Bool { amount != nil && !categoryId.isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(tr("Тип"), selection: $kind) {
                        Text(tr("Расход")).tag(Kind.expense)
                        Text(tr("Доход")).tag(Kind.income)
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 34, weight: .bold))
                            .focused($amountFocused)
                        Text(store.data.currency).font(.title2).foregroundColor(.secondary)
                    }
                }
.glassRow()

                Section(kind == .expense ? tr("На что потрачено") : tr("Откуда пришло")) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 8)], spacing: 8) {
                        ForEach(store.categories(scope, kind)) { cat in
                            Button { categoryId = cat.id } label: {
                                VStack(spacing: 4) {
                                    Text(cat.icon).font(.title2)
                                    Text(tr(cat.name))
                                        .font(.caption2)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.center)
                                }
                                .frame(maxWidth: .infinity, minHeight: 66)
                                .padding(4)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(categoryId == cat.id ? Color.accentColor.opacity(0.2) : Theme.glassStrong)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(categoryId == cat.id ? Color.accentColor : .clear, lineWidth: 2)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
.glassRow()

                Section {
                    DatePicker(tr("Дата"), selection: $date, displayedComponents: .date)
                    TextField(tr("Комментарий"), text: $note, axis: .vertical)
                }
.glassRow()

                if entry != nil {
                    Section {
                        Button(tr("Удалить запись"), role: .destructive) { confirmDelete = true }
                    } footer: {
                        if entry?.movementId != nil {
                            Text(tr("Запись создана со склада. Удаление не меняет остаток товара."))
                        }
                    }
.glassRow()
                }
            }
.appListStyle()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(entry == nil ? (kind == .expense ? tr("Новый расход") : tr("Новый доход")) : tr("Запись"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr("Отмена")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Сохранить"), action: save).disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(tr("Готово")) { amountFocused = false }
                }
            }
            .onChange(of: kind) { _ in
                if !store.categories(scope, kind).contains(where: { $0.id == categoryId }) {
                    categoryId = ""
                }
            }
            .onAppear {
                if entry == nil { amountFocused = true }
            }
            .confirmationDialog(tr("Удалить запись?"), isPresented: $confirmDelete, titleVisibility: .visible) {
                Button(tr("Удалить"), role: .destructive) {
                    if let entry { store.deleteEntry(entry.id) }
                    dismiss()
                }
            }
        }
    }

    private func save() {
        guard let amount else { return }
        var e = entry ?? MoneyEntry(scope: scope, kind: kind, amount: amount, categoryId: categoryId, date: date, note: "")
        e.kind = kind
        e.amount = amount
        e.categoryId = categoryId
        e.date = date
        e.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        store.upsert(e)
        dismiss()
    }
}
