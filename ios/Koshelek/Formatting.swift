import Foundation
import SwiftUI

enum Fmt {
    static var ru: Locale { L10n.lang.locale }

    /// Вызывается при смене языка: даты и числа форматируются по-новому.
    static func applyLocale(_ l: Locale) {
        for f in [moneyFormatter, qtyFormatter] { f.locale = l }
        for f in [monthYear, dayTitle, shortDate] { f.locale = l }
    }

    fileprivate static let moneyFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = ru
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 2
        return f
    }()

    fileprivate static let qtyFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = ru
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 3
        return f
    }()

    static func money(_ value: Double, _ currency: String) -> String {
        (moneyFormatter.string(from: NSNumber(value: value)) ?? "\(value)") + " " + currency
    }

    static func signed(_ value: Double, _ kind: Kind, _ currency: String) -> String {
        (kind == .income ? "+" : "−") + money(value, currency)
    }

    static func qty(_ value: Double) -> String {
        qtyFormatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    /// Понимает и запятую, и точку: «12,5» и «12.5».
    static func parse(_ text: String) -> Double? {
        let cleaned = text
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{00A0}", with: "")
        return Double(cleaned)
    }

    static func number(_ value: Double) -> String {
        value == 0 ? "" : qty(value).replacingOccurrences(of: "\u{00A0}", with: "")
    }

    static let monthYear: DateFormatter = {
        let f = DateFormatter()
        f.locale = ru
        f.dateFormat = "LLLL yyyy"
        return f
    }()

    static let dayTitle: DateFormatter = {
        let f = DateFormatter()
        f.locale = ru
        f.dateFormat = "d MMMM, EEEE"
        return f
    }()

    static let shortDate: DateFormatter = {
        let f = DateFormatter()
        f.locale = ru
        f.dateFormat = "d MMM yyyy"
        return f
    }()

    static let fileDate: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static let csvDate: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd.MM.yyyy"
        return f
    }()
}

/// Выбранный период: конкретный месяц или всё время.
struct Period: Equatable {
    var month: Date?

    static var current: Period {
        Period(month: Calendar.current.dateInterval(of: .month, for: Date())?.start)
    }

    func contains(_ date: Date) -> Bool {
        guard let month else { return true }
        return Calendar.current.isDate(date, equalTo: month, toGranularity: .month)
    }

    var title: String {
        guard let month else { return tr("За всё время") }
        return Fmt.monthYear.string(from: month).capitalized(with: Fmt.ru)
    }

    func shifted(_ n: Int) -> Period {
        let base = month ?? Period.current.month ?? Date()
        return Period(month: Calendar.current.date(byAdding: .month, value: n, to: base))
    }
}

extension Color {
    static let income = Theme.green
    static let expense = Theme.pink
}
