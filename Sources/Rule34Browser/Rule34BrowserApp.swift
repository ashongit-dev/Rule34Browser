import SwiftUI

@main
struct Rule34BrowserApp: App {
    @StateObject private var searchModel = SearchModel()
    @StateObject private var downloadFolder = DownloadFolderStore()
    @StateObject private var apiSettings = APISettings()
    @AppStorage("adultUseConfirmed") private var adultUseConfirmed = false

    var body: some Scene {
        WindowGroup {
            ContentView(
                searchModel: searchModel,
                downloadFolder: downloadFolder,
                apiSettings: apiSettings,
                adultUseConfirmed: $adultUseConfirmed
            )
            .frame(minWidth: 760, minHeight: 560)
        }
        .defaultSize(width: 1120, height: 780)
    }
}
