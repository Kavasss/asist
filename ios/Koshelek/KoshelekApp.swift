import SwiftUI

@main
struct KoshelekApp: App {
    @StateObject private var store = Store()
    @StateObject private var purchases = Purchases()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(purchases)
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @State private var tab: AppTab = .personal
    @AppStorage("palette") private var paletteId = "blue"
    @AppStorage("lang") private var langId = L10n.systemDefault.rawValue

    var body: some View {
        let _ = (Theme.palette = Palette.named(paletteId))
        let _ = L10n.set(Lang(rawValue: langId) ?? .ru)
        ZStack {
            AppBackground()
            // Все вкладки живут одновременно, чтобы не терять прокрутку и открытые экраны.
            ForEach(AppTab.allCases) { t in
                page(t)
                    .opacity(t == tab ? 1 : 0)
                    .allowsHitTesting(t == tab)
                    .accessibilityHidden(t != tab)
            }
        }
        // Пересобираем экраны при смене темы или языка.
        .id(paletteId + langId)
        .environment(\.locale, L10n.lang.locale)
        .tint(Theme.accent)
        // Панель плавает поверх экранов; списки сами оставляют под ней место (tabBarSpace).
        .overlay(alignment: .bottom) {
            GlassTabBar(selection: $tab)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    @ViewBuilder private func page(_ t: AppTab) -> some View {
        switch t {
        case .personal:
            ProGate(required: .personal, title: tr("Личные финансы"), icon: "person.crop.circle.fill",
                    text: tr("Доходы и расходы по категориям, сводка за месяц и разбивка «куда потратил / откуда пришло».")) {
                FinanceView(scope: .personal)
            }
        case .business:
            ProGate(required: .pro, title: tr("Бизнес"), icon: "briefcase.fill",
                    text: tr("Приходы и расходы бизнеса по категориям, прибыль за месяц и деньги в обороте.")) {
                FinanceView(scope: .business)
            }
        case .stock:
            ProGate(required: .pro, title: tr("Склад"), icon: "shippingbox.fill",
                    text: tr("Товары в кг и шт: приход, продажа, списание и остатки. Продажи сразу попадают в финансы бизнеса.")) {
                WarehouseView()
            }
        case .more:
            SettingsView()
        }
    }
}
