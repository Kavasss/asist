import SwiftUI

/// Тёмная тема в стиле «стеклянной» панели: почти чёрный фон, синее и бирюзовое свечение,
/// полупрозрачные карточки с тонкой рамкой и яркий синий акцент.
/// Цветовая тема приложения. Меняется в «Ещё» → «Оформление».
struct Palette: Identifiable, Equatable {
    let id: String
    let name: String
    let bg: Color
    let deep: Color
    let accent: Color
    let accentMid: Color
    let accentSoft: Color
    let glow: Color

    static let all: [Palette] = [
        Palette(id: "blue", name: "Синяя",
                bg: Color(hex: 0x05070E), deep: Color(hex: 0x0A1233),
                accent: Color(hex: 0x3D6BFF), accentMid: Color(hex: 0x5B82FF), accentSoft: Color(hex: 0x7EA0FF),
                glow: Color(hex: 0x2DD4BF)),
        Palette(id: "green", name: "Зелёная",
                bg: Color(hex: 0x030A07), deep: Color(hex: 0x06291D),
                accent: Color(hex: 0x10B981), accentMid: Color(hex: 0x22C55E), accentSoft: Color(hex: 0x6EE7B7),
                glow: Color(hex: 0xA3E635)),
        Palette(id: "black", name: "Чёрная",
                bg: Color(hex: 0x000000), deep: Color(hex: 0x141416),
                accent: Color(hex: 0x3F3F46), accentMid: Color(hex: 0x52525B), accentSoft: Color(hex: 0xD4D4D8),
                glow: Color(hex: 0x71717A)),
        Palette(id: "red", name: "Красная",
                bg: Color(hex: 0x0B0405), deep: Color(hex: 0x2A080D),
                accent: Color(hex: 0xE5383B), accentMid: Color(hex: 0xF25C54), accentSoft: Color(hex: 0xFCA5A5),
                glow: Color(hex: 0xF97316)),
        Palette(id: "purple", name: "Фиолетовая",
                bg: Color(hex: 0x07050F), deep: Color(hex: 0x1A0F3A),
                accent: Color(hex: 0x8B5CF6), accentMid: Color(hex: 0xA78BFA), accentSoft: Color(hex: 0xC4B5FD),
                glow: Color(hex: 0xEC4899)),
    ]

    static func named(_ id: String) -> Palette {
        all.first { $0.id == id } ?? all[0]
    }
}

enum Theme {
    /// Текущая тема; выставляется корневым экраном из настроек.
    static var palette = Palette.all[0]

    static var bg: Color { palette.bg }
    static var bgDeep: Color { palette.deep }
    static var accent: Color { palette.accent }
    static var accentMid: Color { palette.accentMid }
    static var accentSoft: Color { palette.accentSoft }
    static var glow: Color { palette.glow }

    static let teal = Color(hex: 0x2DD4BF)
    static let green = Color(hex: 0x34D399)
    static let pink = Color(hex: 0xFF5C7A)
    static let amber = Color(hex: 0xFFB547)
    static let glass = Color.white.opacity(0.055)
    static let glassStrong = Color.white.opacity(0.09)
    static let stroke = Color.white.opacity(0.09)
    static let textDim = Color.white.opacity(0.55)

    static var incomeBar: [Color] { [green, teal] }
    static var expenseBar: [Color] { [accent, accentSoft] }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// Фон всех экранов: тёмная база и мягкие пятна света.
struct AppBackground: View {
    var body: some View {
        ZStack {
            Theme.bg
            RadialGradient(colors: [Theme.accent.opacity(0.38), .clear],
                           center: UnitPoint(x: 0.05, y: 0.0), startRadius: 0, endRadius: 460)
            RadialGradient(colors: [Theme.bgDeep.opacity(0.9), .clear],
                           center: UnitPoint(x: 0.9, y: 0.25), startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Theme.glow.opacity(0.16), .clear],
                           center: UnitPoint(x: 0.95, y: 1.0), startRadius: 0, endRadius: 420)
        }
        .ignoresSafeArea()
    }
}

struct GlassCard: ViewModifier {
    var radius: CGFloat = 16
    var fill: Color = Theme.glass

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }
}

extension View {
    func glass(_ radius: CGFloat = 16, fill: Color = Theme.glass) -> some View {
        modifier(GlassCard(radius: radius, fill: fill))
    }

    /// Прозрачный список/форма поверх фона приложения.
    func appListStyle() -> some View {
        scrollContentBackground(.hidden)
            .background(AppBackground())
    }

    /// Место внизу списка под плавающую панель вкладок, чтобы она не закрывала последние строки.
    func tabBarSpace() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: GlassTabBar.height)
        }
    }

    /// Стеклянный фон строк секции.
    func glassRow() -> some View {
        listRowBackground(Theme.glass)
            .listRowSeparatorTint(Theme.stroke)
    }
}

/// Тонкая полоска прогресса с градиентом и свечением.
struct GlowBar: View {
    let fraction: Double
    let colors: [Color]

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(4, geo.size.width * min(1, max(0, fraction))))
                    .shadow(color: (colors.last ?? .clear).opacity(0.6), radius: 6)
            }
        }
        .frame(height: 6)
    }
}

/// Главная кнопка: синий градиент со свечением.
struct GlowButtonStyle: ButtonStyle {
    var colors: [Color] = [Theme.accent, Theme.accentMid]

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
            .shadow(color: (colors.first ?? .clear).opacity(configuration.isPressed ? 0.2 : 0.45), radius: 12, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Нижняя панель со скользящей подсветкой

enum AppTab: Int, CaseIterable, Identifiable {
    case personal, business, stock, more

    var id: Int { rawValue }
    var title: String {
        switch self {
        case .personal: return tr("Личное")
        case .business: return tr("Бизнес")
        case .stock: return tr("Склад")
        case .more: return tr("Ещё")
        }
    }
    var icon: String {
        switch self {
        case .personal: return "person.crop.circle"
        case .business: return "briefcase"
        case .stock: return "shippingbox"
        case .more: return "gearshape"
        }
    }
}

struct GlassTabBar: View {
    /// Высота панели с отступами (для запаса под ней в списках).
    static let height: CGFloat = 84

    @Binding var selection: AppTab
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                let active = tab == selection
                Button {
                    guard tab != selection else { return }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) { selection = tab }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: active ? tab.icon + ".fill" : tab.icon)
                            .font(.system(size: 18, weight: .semibold))
                        Text(tab.title).font(.caption2.weight(.semibold))
                    }
                    .foregroundColor(active ? .white : Theme.textDim)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if active {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(LinearGradient(colors: [Theme.accent.opacity(0.55), Theme.accent.opacity(0.25)],
                                                     startPoint: .top, endPoint: .bottom))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Theme.accentSoft.opacity(0.5), lineWidth: 1))
                                .shadow(color: Theme.accent.opacity(0.55), radius: 10)
                                .matchedGeometryEffect(id: "pill", in: pill)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.bg.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 8)
        .padding(.horizontal, 14)
        .padding(.bottom, 2)
    }
}
