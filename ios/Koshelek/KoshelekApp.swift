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
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            FinanceView(scope: .personal)
                .tabItem { Label("Личное", systemImage: "person.crop.circle") }
            ProGate(title: "Бизнес", icon: "briefcase.fill",
                    text: "Приходы и расходы бизнеса по категориям, прибыль за месяц и деньги в обороте.") {
                FinanceView(scope: .business)
            }
            .tabItem { Label("Бизнес", systemImage: "briefcase") }
            ProGate(title: "Склад", icon: "shippingbox.fill",
                    text: "Товары в кг и шт: приход, продажа, списание и остатки. Продажи сразу попадают в финансы бизнеса.") {
                WarehouseView()
            }
            .tabItem { Label("Склад", systemImage: "shippingbox") }
            SettingsView()
                .tabItem { Label("Ещё", systemImage: "gearshape") }
        }
    }
}
