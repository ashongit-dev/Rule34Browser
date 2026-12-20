import SwiftUI

@main
struct Rule34BrowserTVApp: App {
    @StateObject private var searchModel = SearchModel()
    @StateObject private var apiSettings = APISettings()
    @StateObject private var downloads = TVDownloadStore()
    @AppStorage("adultUseConfirmed") private var adultUseConfirmed = false

    var body: some Scene {
        WindowGroup {
            TVRootView(
                searchModel: searchModel,
                apiSettings: apiSettings,
                downloads: downloads,
                adultUseConfirmed: $adultUseConfirmed
            )
            .preferredColorScheme(.dark)
        }
    }
}
