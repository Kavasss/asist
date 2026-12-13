import Foundation

enum Scope: String, Codable, CaseIterable {
    case personal, business
}

enum Kind: String, Codable, CaseIterable {
    case income, expense

    var title: String { self == .income ? tr("Доход") : tr("Расход") }
}

struct Category: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var icon: String
    var scope: Scope
    var kind: Kind

    static let unknown = Category(id: "?", name: "Без категории", icon: "❔", scope: .personal, kind: .expense)
}

/// Одна запись дохода или расхода.
struct MoneyEntry: Identifiable, Codable, Hashable {
    var id = UUID()
    var scope: Scope
    var kind: Kind
    var amount: Double
    var categoryId: String
    var date: Date
    var note: String
    /// Если запись создана движением товара на складе.
    var movementId: UUID?
}

enum StockUnit: String, Codable, CaseIterable {
    case kg = "кг"
    case pcs = "шт"

    var label: String { tr(rawValue) }
}

struct Product: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var unit: StockUnit
    var minStock: Double
    var created = Date()
}

enum MoveType: String, Codable, CaseIterable, Identifiable {
    case incoming, sale, writeoff

    var id: String { rawValue }
    var title: String {
        switch self {
        case .incoming: return tr("Приход")
        case .sale: return tr("Продажа")
        case .writeoff: return tr("Списание")
        }
    }
    var icon: String {
        switch self {
        case .incoming: return "arrow.down.circle.fill"
        case .sale: return "arrow.up.circle.fill"
        case .writeoff: return "trash.circle.fill"
        }
    }
    var sign: Double { self == .incoming ? 1 : -1 }
}

struct Movement: Identifiable, Codable, Hashable {
    var id = UUID()
    var productId: UUID
    var type: MoveType
    var qty: Double
    /// Цена за единицу (закупки — для прихода, продажи — для продажи). 0 = не указана.
    var price: Double
    var date: Date
    var note: String
    var entryId: UUID?

    var total: Double { qty * price }
}

struct AppData: Codable {
    var currency: String = "zł"
    var categories: [Category] = AppData.defaultCategories
    var entries: [MoneyEntry] = []
    var products: [Product] = []
    var movements: [Movement] = []

    static let saleCategoryId = "b_sale"
    static let purchaseCategoryId = "b_buy"

    static var defaultCategories: [Category] {
        func make(_ scope: Scope, _ kind: Kind, _ list: [(String, String, String)]) -> [Category] {
            list.map { Category(id: $0.0, name: $0.2, icon: $0.1, scope: scope, kind: kind) }
        }
        return make(.personal, .expense, [
            ("p_food", "🛒", "Продукты"),
            ("p_cafe", "🍽️", "Кафе и рестораны"),
            ("p_home", "🏠", "Жильё и ЖКХ"),
            ("p_transport", "🚌", "Транспорт"),
            ("p_car", "⛽", "Авто и бензин"),
            ("p_phone", "📱", "Связь и интернет"),
            ("p_health", "💊", "Здоровье"),
            ("p_clothes", "👕", "Одежда и обувь"),
            ("p_beauty", "💇", "Красота и уход"),
            ("p_fun", "🎉", "Развлечения"),
            ("p_subs", "🧾", "Подписки"),
            ("p_gifts", "🎁", "Подарки"),
            ("p_edu", "📚", "Образование"),
            ("p_kids", "🧸", "Дети"),
            ("p_pets", "🐾", "Питомцы"),
            ("p_travel", "✈️", "Путешествия"),
            ("p_credit", "💳", "Кредиты и долги"),
            ("p_other_out", "📦", "Другое"),
        ]) + make(.personal, .income, [
            ("p_salary", "💼", "Зарплата"),
            ("p_side", "🧑‍💻", "Подработка"),
            ("p_frombiz", "🏢", "Из бизнеса"),
            ("p_gift_in", "🎁", "Подарки"),
            ("p_interest", "📈", "Проценты и вклады"),
            ("p_debt_back", "↩️", "Вернули долг"),
            ("p_cashback", "💸", "Кэшбэк"),
            ("p_social", "🏛️", "Пособия и выплаты"),
            ("p_other_in", "📦", "Другое"),
        ]) + make(.business, .income, [
            (saleCategoryId, "🛍️", "Продажа товара"),
            ("b_services", "🛠️", "Услуги"),
            ("b_prepay", "💵", "Предоплата"),
            ("b_invest", "🤝", "Вложения в бизнес"),
            ("b_refund", "↩️", "Возврат от поставщика"),
            ("b_other_in", "📦", "Другое"),
        ]) + make(.business, .expense, [
            (purchaseCategoryId, "📥", "Закупка товара"),
            ("b_rent", "🏬", "Аренда"),
            ("b_staff", "👷", "Зарплата сотрудникам"),
            ("b_delivery", "🚚", "Доставка и логистика"),
            ("b_ads", "📣", "Реклама"),
            ("b_tax", "🏛️", "Налоги и сборы"),
            ("b_utilities", "💡", "Коммунальные"),
            ("b_equipment", "🧰", "Оборудование"),
            ("b_pack", "🎀", "Упаковка"),
            ("b_bank", "🏦", "Банк и комиссии"),
            ("b_owner", "👤", "Вывод себе"),
            ("b_other_out", "📦", "Другое"),
        ])
    }
}
