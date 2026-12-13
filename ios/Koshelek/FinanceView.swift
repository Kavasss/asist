import SwiftUI

private struct DayGroup: Identifiable {
    let id: Date
    let items: [MoneyEntry]
}

struct FinanceView: View {
    @EnvironmentObject var store: Store
    let scope: Scope

    @State private var period = Period.current
    @State private var mode = 0
    @State private var breakdownKind: Kind = .expense
    @State private var editing: MoneyEntry?
    @State private var newKind: Kind?

    private var entries: [MoneyEntry] {
        store.data.entries
            .filter { $0.scope == scope && period.contains($0.date) }
            .sorted { $0.date > $1.date }
    }

    private func sum(_ list: [MoneyEntry], _ kind: Kind) -> Double {
        list.filter { $0.kind == kind }.reduce(0) { $0 + $1.amount }
    }

    private var days: [DayGroup] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: entries) { cal.startOfDay(for: $0.date) }
        return grouped.keys.sorted(by: >).map { DayGroup(id: $0, items: grouped[$0] ?? []) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    PeriodBar(period: $period)
                    summary
                    HStack(spacing: 12) {
                        addButton(.expense)
                        addButton(.income)
                    }
                    .listRowSeparator(.hidden)
                }
.glassRow()

                Section {
                    Picker("Вид", selection: $mode) {
                        Text("Операции").tag(0)
                        Text("По категориям").tag(1)
                    }
                    .pickerStyle(.segmented)
                }
.glassRow()

                if mode == 0 {
                    operations
                } else {
                    breakdown
                }
            }
.appListStyle()
            .navigationTitle(scope == .personal ? "Личные финансы" : "Бизнес")
            .sheet(item: $editing) { entry in
                EntryEditor(scope: scope, entry: entry, initialKind: entry.kind)
                    .environmentObject(store)
            }
            .sheet(item: $newKind) { kind in
                EntryEditor(scope: scope, entry: nil, initialKind: kind)
                    .environmentObject(store)
            }
        }
    }

    private func addButton(_ kind: Kind) -> some View {
        Button {
            newKind = kind
        } label: {
            Label(kind == .expense ? "Расход" : "Доход",
                  systemImage: kind == .expense ? "minus.circle.fill" : "plus.circle.fill")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(GlowButtonStyle(colors: kind == .expense
                                     ? [Theme.accent, Theme.accentMid]
                                     : [Color(hex: 0x10B981), Theme.teal]))
    }

    private var summary: some View {
        let income = sum(entries, .income)
        let expense = sum(entries, .expense)
        let all = store.data.entries.filter { $0.scope == scope }
        let balance = sum(all, .income) - sum(all, .expense)
        let cur = store.data.currency
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                SummaryCard(title: "Доходы", value: Fmt.money(income, cur), color: .income)
                SummaryCard(title: "Расходы", value: Fmt.money(expense, cur), color: .expense)
            }
            SummaryCard(
                title: scope == .business ? "Прибыль за период" : "Итог за период",
                value: (income - expense >= 0 ? "+" : "−") + Fmt.money(abs(income - expense), cur),
                color: income - expense >= 0 ? .income : .expense
            )
            HStack {
                Text(scope == .business ? "Деньги в бизнесе (всего)" : "Баланс за всё время")
                    .foregroundColor(.secondary)
                Spacer()
                Text(Fmt.money(balance, cur)).bold()
            }
            .font(.subheadline)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder private var operations: some View {
        if entries.isEmpty {
            Section {
                Text("Пока нет записей. Нажмите «Расход» или «Доход», чтобы добавить.")
                    .foregroundColor(.secondary)
            }
.glassRow()
        } else {
            ForEach(days) { day in
                Section {
                    ForEach(day.items) { entry in
                        Button { editing = entry } label: {
                            EntryRow(entry: entry)
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        offsets.map { day.items[$0].id }.forEach(store.deleteEntry)
                    }
                } header: {
                    let total = sum(day.items, .income) - sum(day.items, .expense)
                    HStack {
                        Text(Fmt.dayTitle.string(from: day.id))
                        Spacer()
                        Text((total >= 0 ? "+" : "−") + Fmt.money(abs(total), store.data.currency))
                    }
                }
.glassRow()
            }
        }
    }

    @ViewBuilder private var breakdown: some View {
        let list = entries.filter { $0.kind == breakdownKind }
        let total = list.reduce(0) { $0 + $1.amount }
        let rows = Dictionary(grouping: list, by: \.categoryId)
            .mapValues { $0.reduce(0) { $0 + $1.amount } }
            .sorted { $0.value > $1.value }
        Section {
            Picker("Тип", selection: $breakdownKind) {
                Text(scope == .business ? "Куда ушли деньги" : "Куда потратил").tag(Kind.expense)
                Text(scope == .business ? "Откуда пришли" : "Откуда пришло").tag(Kind.income)
            }
            .pickerStyle(.segmented)
            if rows.isEmpty {
                Text("Нет данных за этот период").foregroundColor(.secondary)
            }
            ForEach(rows, id: \.key) { row in
                let cat = store.category(row.key)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(cat.icon)
                        Text(cat.name)
                        Spacer()
                        Text(Fmt.money(row.value, store.data.currency)).bold()
                        Text("\(Int((row.value / max(total, 0.0001) * 100).rounded()))%")
                            .foregroundColor(.secondary)
                            .frame(width: 44, alignment: .trailing)
                    }
                    GlowBar(fraction: row.value / max(total, 0.0001),
                            colors: breakdownKind == .income ? Theme.incomeBar : Theme.expenseBar)
                }
                .padding(.vertical, 2)
            }
        } footer: {
            if total > 0 {
                Text("Всего: \(Fmt.money(total, store.data.currency))")
            }
        }
.glassRow()
    }
}

extension Kind: Identifiable {
    var id: String { rawValue }
}

struct PeriodBar: View {
    @Binding var period: Period

    var body: some View {
        HStack {
            Button { period = period.shifted(-1) } label: {
                Image(systemName: "chevron.left").padding(8)
            }
            .buttonStyle(.borderless)
            Spacer()
            Menu {
                Button("Текущий месяц") { period = .current }
                Button("За всё время") { period = Period(month: nil) }
            } label: {
                Text(period.title).font(.headline)
            }
            Spacer()
            Button { period = period.shifted(1) } label: {
                Image(systemName: "chevron.right").padding(8)
            }
            .buttonStyle(.borderless)
        }
    }
}

struct SummaryCard: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 6, height: 6).shadow(color: color, radius: 4)
                Text(title).font(.caption).foregroundColor(Theme.textDim)
            }
            Text(value)
                .font(.title3.bold())
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [color.opacity(0.16), Theme.glass], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(color.opacity(0.25), lineWidth: 1))
    }
}

struct EntryRow: View {
    @EnvironmentObject var store: Store
    let entry: MoneyEntry

    var body: some View {
        let cat = store.category(entry.categoryId)
        HStack(spacing: 12) {
            Text(cat.icon)
                .font(.title2)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Theme.glassStrong))
            VStack(alignment: .leading, spacing: 2) {
                Text(cat.name)
                if !entry.note.isEmpty {
                    Text(entry.note).font(.caption).foregroundColor(.secondary).lineLimit(2)
                }
            }
            Spacer()
            HStack(spacing: 4) {
                if entry.movementId != nil {
                    Image(systemName: "shippingbox").font(.caption).foregroundColor(.secondary)
                }
                Text(Fmt.signed(entry.amount, entry.kind, store.data.currency))
                    .bold()
                    .foregroundColor(entry.kind == .income ? .income : .primary)
            }
        }
        .contentShape(Rectangle())
    }
}
