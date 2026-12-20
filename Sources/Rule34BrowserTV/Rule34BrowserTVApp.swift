import SwiftUI

@main
struct Rule34BrowserTVApp: App {
    @StateObject private var searchModel = SearchModel()
    @StateObject private var apiSettings = APISettings()
    @AppStorage("adultUseConfirmed") private var adultUseConfirmed = false

    var body: some Scene {
        WindowGroup {
            TVRootView(
                searchModel: searchModel,
                apiSettings: apiSettings,
                adultUseConfirmed: $adultUseConfirmed
            )
            .preferredColorScheme(.dark)
        }
    }
}
