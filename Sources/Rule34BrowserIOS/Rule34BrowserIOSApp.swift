import SwiftUI

@main
struct Rule34BrowserIOSApp: App {
    @StateObject private var searchModel = SearchModel()
    @StateObject private var apiSettings = APISettings()
    @AppStorage("adultUseConfirmed") private var adultUseConfirmed = false

    var body: some Scene {
        WindowGroup {
            IOSRootView(
                searchModel: searchModel,
                apiSettings: apiSettings,
                adultUseConfirmed: $adultUseConfirmed
            )
            .preferredColorScheme(.dark)
        }
    }
}
