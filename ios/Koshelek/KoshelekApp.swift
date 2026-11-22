import SwiftUI

@main
struct KoshelekApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            FinanceView(scope: .personal)
                .tabItem { Label("Личное", systemImage: "person.crop.circle") }
            FinanceView(scope: .business)
                .tabItem { Label("Бизнес", systemImage: "briefcase") }
            WarehouseView()
                .tabItem { Label("Склад", systemImage: "shippingbox") }
            SettingsView()
                .tabItem { Label("Ещё", systemImage: "gearshape") }
        }
    }
}
