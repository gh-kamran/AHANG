import SwiftUI

@main struct MyApp: App {
    @State private var store = RoundStore()

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
                .fontDesign(.rounded)
                .foregroundStyle(Theme.ink)
        }
    }
}
