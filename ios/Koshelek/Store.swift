import Foundation
import SwiftUI

final class Store: ObservableObject {
    @Published var data: AppData {
        didSet { save() }
    }

    private let fileURL: URL

    init() {
        fileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("koshelek.json")
        if let raw = try? Data(contentsOf: fileURL),
           let decoded = try? Store.decoder.decode(AppData.self, from: raw) {
            data = decoded
        } else {
            data = AppData()
        }
    }

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private func save() {
        do {
            let raw = try Store.encoder.encode(data)
            try raw.write(to: fileURL, options: [.atomic, .completeFileProtection])
        } catch {
            print("Save failed: \(error)")
        }
    }

    // MARK: Categories

    func categories(_ scope: Scope, _ kind: Kind) -> [Category] {
        data.categories.filter { $0.scope == scope && $0.kind == kind }
    }

    func category(_ id: String) -> Category {
        data.categories.first { $0.id == id } ?? .unknown
    }

    // MARK: Entries

    func upsert(_ entry: MoneyEntry) {
        if let i = data.entries.firstIndex(where: { $0.id == entry.id }) {
            data.entries[i] = entry
        } else {
            data.entries.append(entry)
        }
    }

    func deleteEntry(_ id: UUID) {
        guard let entry = data.entries.first(where: { $0.id == id }) else { return }
        var d = data
        d.entries.removeAll { $0.id == id }
        if let mid = entry.movementId, let i = d.movements.firstIndex(where: { $0.id == mid }) {
            d.movements[i].entryId = nil
        }
        data = d
    }

    // MARK: Products & stock

    func product(_ id: UUID) -> Product? {
        data.products.first { $0.id == id }
    }

    func upsert(_ product: Product) {
        if let i = data.products.firstIndex(where: { $0.id == product.id }) {
            data.products[i] = product
        } else {
            data.products.append(product)
        }
    }

    /// Удаляет товар и всю его историю (записи в финансах остаются).
    func deleteProduct(_ id: UUID) {
        var d = data
        let moves = d.movements.filter { $0.productId == id }.map(\.id)
        d.movements.removeAll { $0.productId == id }
        for i in d.entries.indices {
            if let mid = d.entries[i].movementId, moves.contains(mid) {
                d.entries[i].movementId = nil
            }
        }
        d.products.removeAll { $0.id == id }
        data = d
    }

    func movements(of productId: UUID) -> [Movement] {
        data.movements.filter { $0.productId == productId }.sorted { $0.date > $1.date }
    }

    func stock(_ productId: UUID) -> Double {
        data.movements.filter { $0.productId == productId }.reduce(0) { $0 + $1.type.sign * $1.qty }
    }

    func totalQty(_ productId: UUID, _ type: MoveType) -> Double {
        data.movements.filter { $0.productId == productId && $0.type == type }.reduce(0) { $0 + $1.qty }
    }

    /// Средняя цена закупки по приходам, где цена указана.
    func averageCost(_ productId: UUID) -> Double {
        let ins = data.movements.filter { $0.productId == productId && $0.type == .incoming && $0.price > 0 }
        let q = ins.reduce(0) { $0 + $1.qty }
        guard q > 0 else { return 0 }
        return ins.reduce(0) { $0 + $1.total } / q
    }

    func stockValue(_ productId: UUID) -> Double {
        max(0, stock(productId)) * averageCost(productId)
    }

    func revenue(_ productId: UUID) -> Double {
        data.movements.filter { $0.productId == productId && $0.type == .sale }.reduce(0) { $0 + $1.total }
    }

    func isLow(_ product: Product) -> Bool {
        product.minStock > 0 && stock(product.id) <= product.minStock
    }

    /// Добавляет движение товара; при необходимости создаёт запись в финансах бизнеса.
    func addMovement(_ move: Movement, writeFinance: Bool) {
        var m = move
        var d = data
        if writeFinance, m.type != .writeoff, m.total > 0, let p = product(m.productId) {
            let entry = MoneyEntry(
                scope: .business,
                kind: m.type == .incoming ? .expense : .income,
                amount: m.total,
                categoryId: m.type == .incoming ? AppData.purchaseCategoryId : AppData.saleCategoryId,
                date: m.date,
                note: "\(p.name): \(Fmt.qty(m.qty)) \(p.unit.label)" + (m.note.isEmpty ? "" : " — \(m.note)"),
                movementId: m.id
            )
            m.entryId = entry.id
            d.entries.append(entry)
        }
        d.movements.append(m)
        data = d
    }

    /// Удаляет движение и связанную с ним запись в финансах.
    func deleteMovement(_ id: UUID) {
        var d = data
        if let m = d.movements.first(where: { $0.id == id }), let eid = m.entryId {
            d.entries.removeAll { $0.id == eid }
        }
        d.movements.removeAll { $0.id == id }
        data = d
    }

    // MARK: Backup

    func exportJSON() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("koshelek-\(Fmt.fileDate.string(from: Date())).json")
        try Store.encoder.encode(data).write(to: url, options: .atomic)
        return url
    }

    func exportCSV() throws -> URL {
        var lines = [tr("Дата;Раздел;Тип;Категория;Сумма;Комментарий")]
        for e in data.entries.sorted(by: { $0.date < $1.date }) {
            let cols = [
                Fmt.csvDate.string(from: e.date),
                e.scope == .personal ? tr("Личное") : tr("Бизнес"),
                e.kind.title,
                category(e.categoryId).name,
                String(format: "%.2f", e.amount).replacingOccurrences(of: ".", with: ","),
                e.note.replacingOccurrences(of: ";", with: ",").replacingOccurrences(of: "\n", with: " "),
            ]
            lines.append(cols.joined(separator: ";"))
        }
        lines.append("")
        lines.append(tr("Склад"))
        lines.append(tr("Товар;Ед.;Остаток;Средняя цена закупки;Стоимость остатка"))
        for p in data.products.sorted(by: { $0.name < $1.name }) {
            lines.append([
                p.name.replacingOccurrences(of: ";", with: ","),
                p.unit.label,
                Fmt.qty(stock(p.id)),
                String(format: "%.2f", averageCost(p.id)).replacingOccurrences(of: ".", with: ","),
                String(format: "%.2f", stockValue(p.id)).replacingOccurrences(of: ".", with: ","),
            ].joined(separator: ";"))
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("koshelek-\(Fmt.fileDate.string(from: Date())).csv")
        // BOM, чтобы Excel правильно открыл кириллицу
        try ("\u{FEFF}" + lines.joined(separator: "\n")).write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    func importJSON(from url: URL) throws {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let raw = try Data(contentsOf: url)
        data = try Store.decoder.decode(AppData.self, from: raw)
    }

    func resetAll() {
        data = AppData()
    }
}
