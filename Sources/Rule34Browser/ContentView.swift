import AppKit
import AVKit
import SwiftUI

struct ContentView: View {
    @ObservedObject var searchModel: SearchModel
    @ObservedObject var downloadFolder: DownloadFolderStore
    @ObservedObject var apiSettings: APISettings
    @Binding var adultUseConfirmed: Bool

    @State private var tagInput = ""
    @State private var selectedPost: Rule34Post?
    @State private var showingAPISettings = false
    @State private var alertMessage: String?
    @FocusState private var searchFocused: Bool

    private let columns = [GridItem(.adaptive(minimum: 190), spacing: 16)]

    var body: some View {
        Group {
            if adultUseConfirmed {
                browser
            } else {
                ageConfirmation
            }
        }
        .preferredColorScheme(.dark)
        .alert("Rule34 Browser", isPresented: alertPresented) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
        .sheet(item: $selectedPost) { post in
            PostDetailView(
                post: post,
                posts: searchModel.posts,
                downloadFolder: downloadFolder
            )
        }
        .sheet(isPresented: $showingAPISettings) {
            APISettingsView(settings: apiSettings)
        }
    }

    private var browser: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.5)
            results
            footer
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button(action: chooseFolder) {
                    Label(folderButtonTitle, systemImage: "folder")
                }
                .help("Choose where downloaded media is saved")
            }
            ToolbarItem(placement: .automatic) {
                Button {
                    showingAPISettings = true
                } label: {
                    Label("API Access", systemImage: "key")
                }
                .help("Configure your Rule34 API credentials")
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 12) {
                Group {
                    if let image = AppMascot.image {
                        Image(nsImage: image)
                            .resizable()
                            .interpolation(.high)
                            .scaledToFit()
                    } else {
                        Image(systemName: "sparkle.magnifyingglass")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(.pink.gradient)
                    }
                }
                    .frame(width: 48, height: 48)
                    .background(.pink.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Rule34 Browser")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                    Text("Search posts by one or more tags")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Tags separated by spaces or commas", text: $tagInput)
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
                    .onSubmit { runSearch() }
                    .accessibilityLabel("Search tags")
                if !tagInput.isEmpty {
                    Button {
                        tagInput = ""
                        searchFocused = true
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                    .help("Clear search")
                }
                Button(action: runSearch) {
                    if searchModel.isLoading && searchModel.posts.isEmpty {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Search", systemImage: "arrow.right")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
                .keyboardShortcut(.return, modifiers: [])
                .disabled(searchModel.isLoading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 14))
        }
        .padding(.horizontal, 26)
        .padding(.top, 22)
        .padding(.bottom, 20)
    }

    private var results: some View {
        Group {
            if searchModel.isLoading && searchModel.posts.isEmpty {
                EmptyStateView(
                    title: "Searching Rule34…",
                    systemImage: "magnifyingglass",
                    description: "Loading matching posts."
                ) {
                    ProgressView()
                }
            } else if let error = searchModel.errorMessage, searchModel.posts.isEmpty {
                EmptyStateView(
                    title: "Couldn't load posts",
                    systemImage: "wifi.exclamationmark",
                    description: error
                ) {
                    if !apiSettings.isConfigured {
                        Button("Set Up API Access") {
                            showingAPISettings = true
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.pink)
                    }
                }
            } else if !searchModel.hasSearched {
                EmptyStateView(
                    title: "Find something to explore",
                    systemImage: "tag",
                    description: "Enter multiple tags to narrow your search."
                )
            } else if searchModel.posts.isEmpty {
                EmptyStateView(
                    title: "No posts found",
                    systemImage: "magnifyingglass",
                    description: "Try a different combination of tags."
                )
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(searchModel.posts) { post in
                            PostCard(post: post) {
                                selectedPost = post
                            }
                        }
                    }
                    .padding(22)

                    if let error = searchModel.errorMessage {
                        Text(error)
                            .font(.callout)
                            .foregroundStyle(.red)
                            .padding(.bottom, 12)
                    } else if searchModel.posts.count >= 100 {
                        Button {
                            Task { await searchModel.loadMore() }
                        } label: {
                            if searchModel.isLoading {
                                ProgressView().controlSize(.small)
                            } else {
                                Text("Load More")
                            }
                        }
                        .buttonStyle(.bordered)
                        .padding(.bottom, 22)
                        .disabled(searchModel.isLoading)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
            Text("Adults 18+ only")
            Spacer()
            if let folderURL = downloadFolder.folderURL {
                Image(systemName: "folder.fill")
                Text(folderURL.lastPathComponent)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(folderURL.path)
            } else {
                Text("Choose a folder to download media")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 24)
        .padding(.vertical, 11)
        .background(.bar)
    }

    private var ageConfirmation: some View {
        VStack(spacing: 18) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 42))
                .foregroundStyle(.orange.gradient)
            Text("Adults only")
                .font(.system(size: 28, weight: .semibold, design: .rounded))
            Text("This app connects to Rule34, which may contain sexually explicit adult material. You must be 18 or older to continue.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 440)
            HStack {
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.bordered)
                Button("I am 18 or older") {
                    adultUseConfirmed = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var folderButtonTitle: String {
        downloadFolder.folderURL?.lastPathComponent ?? "Choose Folder"
    }

    private var alertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    private func runSearch() {
        Task {
            await searchModel.search(
                tags: tagInput,
                credentials: apiSettings.credentials()
            )
        }
    }

    private func chooseFolder() {
        do {
            try downloadFolder.chooseFolder()
        } catch {
            alertMessage = error.localizedDescription
        }
    }
}

private enum AppMascot {
    static let image: NSImage? = {
        guard let url = Bundle.module.url(forResource: "Rule34Mascot", withExtension: "svg") else {
            return nil
        }
        return NSImage(contentsOf: url)
    }()
}

private struct APISettingsView: View {
    @ObservedObject var settings: APISettings
    @Environment(\.dismiss) private var dismiss

    @State private var userID: String
    @State private var apiKey: String
    @State private var alertMessage: String?

    init(settings: APISettings) {
        self.settings = settings
        _userID = State(initialValue: settings.userID)
        _apiKey = State(initialValue: settings.apiKey)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rule34 API Access")
                        .font(.title2.weight(.semibold))
                    Text("Required by Rule34 for API searches")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(22)

            Form {
                Section("Credentials") {
                    TextField("User ID", text: $userID)
                        .textFieldStyle(.roundedBorder)
                    SecureField("API key", text: $apiKey)
                        .textFieldStyle(.roundedBorder)
                    Link(
                        "Get your ID and API key from Rule34",
                        destination: URL(string: "https://rule34.xxx/index.php?page=account&s=options")!
                    )
                    .font(.callout)
                }

                Section {
                    Label("Your API key is stored in macOS Keychain.", systemImage: "lock.shield")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Text("The credentials are sent to api.rule34.xxx with each search. Follow the site's API terms; API clients may not display ads or use paywalls.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let keychainError = settings.keychainError {
                    Section {
                        Text(keychainError)
                            .font(.callout)
                            .foregroundStyle(.red)
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save Credentials") {
                    saveCredentials()
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
                .keyboardShortcut(.defaultAction)
            }
            .padding(20)
        }
        .frame(width: 520, height: 420)
        .background(Color(nsColor: .windowBackgroundColor))
        .alert("Couldn't Save Credentials", isPresented: alertPresented) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var alertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    private func saveCredentials() {
        do {
            try settings.save(userID: userID, apiKey: apiKey)
            dismiss()
        } catch {
            alertMessage = error.localizedDescription
        }
    }
}

private struct EmptyStateView<Accessory: View>: View {
    let title: String
    let systemImage: String
    let description: String
    @ViewBuilder var accessory: Accessory

    init(
        title: String,
        systemImage: String,
        description: String,
        @ViewBuilder accessory: () -> Accessory = { EmptyView() }
    ) {
        self.title = title
        self.systemImage = systemImage
        self.description = description
        self.accessory = accessory()
    }

    var body: some View {
        VStack(spacing: 10) {
            accessory
            Image(systemName: systemImage)
                .font(.system(size: 28))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            Text(description)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct PostCard: View {
    let post: Rule34Post
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 9) {
                ZStack(alignment: .bottomTrailing) {
                    AsyncImage(url: post.previewURL ?? post.sampleURL ?? post.fileURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        case .failure:
                            placeholder(systemName: "photo")
                        case .empty:
                            placeholder(systemName: "arrow.down.circle")
                                .overlay { ProgressView().controlSize(.small) }
                        @unknown default:
                            placeholder(systemName: "photo")
                        }
                    }
                    .frame(height: 154)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .background(.quaternary)

                    if post.isVideo {
                        Label("VIDEO", systemImage: "play.fill")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(.black.opacity(0.75), in: Capsule())
                            .padding(9)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Text(post.tags.isEmpty ? "Post #\(post.id)" : post.tags)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 7) {
                    if let rating = post.rating {
                        Text(rating.uppercased())
                    }
                    if let score = post.score {
                        Text("♥ \(score)")
                    }
                }
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
            }
            .padding(9)
            .background(.background.opacity(0.55), in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(.white.opacity(0.06))
            }
        }
        .buttonStyle(.plain)
        .help(post.tags.isEmpty ? "Open post #\(post.id)" : post.tags)
    }

    private func placeholder(systemName: String) -> some View {
        Rectangle()
            .fill(.quaternary)
            .overlay {
                Image(systemName: systemName)
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
    }
}

private struct PostDetailView: View {
    let posts: [Rule34Post]
    @ObservedObject var downloadFolder: DownloadFolderStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedIndex: Int
    @State private var isSaving = false
    @State private var alertMessage: String?
    @State private var savedPath: String?

    init(post: Rule34Post, posts: [Rule34Post], downloadFolder: DownloadFolderStore) {
        self.posts = posts
        self.downloadFolder = downloadFolder
        _selectedIndex = State(
            initialValue: posts.firstIndex(where: { $0.id == post.id }) ?? 0
        )
    }

    private var post: Rule34Post {
        posts[selectedIndex]
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    movePost(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.bordered)
                .disabled(selectedIndex == 0)
                .help("Previous image (Left Arrow)")
                .accessibilityLabel("Previous image")

                VStack(alignment: .leading, spacing: 3) {
                    Text("Post #\(post.id)")
                        .font(.title3.weight(.semibold))
                    Text(post.rating?.uppercased() ?? "RATING UNKNOWN")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text("\(selectedIndex + 1) of \(posts.count)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .frame(minWidth: 105, alignment: .leading)

                Button {
                    movePost(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                }
                .buttonStyle(.bordered)
                .disabled(selectedIndex == posts.count - 1)
                .help("Next image (Right Arrow)")
                .accessibilityLabel("Next image")

                Spacer(minLength: 12)
                Button {
                    Task { await savePost() }
                } label: {
                    if isSaving {
                        ProgressView().controlSize(.small)
                            .frame(width: 88)
                    } else {
                        Label("Save", systemImage: "arrow.down.to.line")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
                .disabled(isSaving || downloadFolder.folderURL == nil || post.fileURL == nil)
                .help(downloadFolder.folderURL == nil ? "Choose a download folder first" : "Save original media")
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(18)

            Divider()

            Group {
                if post.isNativePreviewableVideo, let url = post.fileURL {
                    NativeVideoPreview(url: url)
                        .id(post.id)
                } else if post.isVideo {
                    UnsupportedVideoPreview(
                        previewURL: post.sampleURL ?? post.previewURL,
                        fileExtension: post.fileURL?.pathExtension.uppercased() ?? "VIDEO"
                    )
                } else {
                    AsyncImage(url: post.sampleURL ?? post.fileURL) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().aspectRatio(contentMode: .fit)
                        case .failure:
                            VStack(spacing: 8) {
                                Image(systemName: "photo")
                                    .font(.largeTitle)
                                Text("Preview unavailable")
                            }
                            .foregroundStyle(.secondary)
                        case .empty:
                            ProgressView("Loading preview…")
                        @unknown default:
                            EmptyView()
                        }
                    }

                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.black.opacity(0.25))

            HStack(alignment: .top, spacing: 12) {
                Text("Tags")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(post.tags.isEmpty ? "No tags provided" : post.tags)
                    .font(.caption)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(18)

            if let savedPath {
                Label("Saved to \(savedPath)", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
                    .padding(.bottom, 14)
            }
        }
        .frame(minWidth: 560, minHeight: 420)
        .background(Color(nsColor: .windowBackgroundColor))
        .onMoveCommand { direction in
            switch direction {
            case .left:
                movePost(by: -1)
            case .right:
                movePost(by: 1)
            default:
                break
            }
        }
        .alert("Download failed", isPresented: alertPresented) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var alertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    private func savePost() async {
        isSaving = true
        defer { isSaving = false }
        do {
            let destination = try await downloadFolder.save(post)
            savedPath = destination.lastPathComponent
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    private func movePost(by offset: Int) {
        guard let nextIndex = PostNavigation.adjacentIndex(
            currentIndex: selectedIndex,
            itemCount: posts.count,
            offset: offset
        ) else {
            return
        }
        selectedIndex = nextIndex
        savedPath = nil
        alertMessage = nil
    }

    private struct NativeVideoPreview: View {
        @State private var player: AVPlayer

        init(url: URL) {
            _player = State(initialValue: AVPlayer(url: url))
        }

        var body: some View {
            AVPlayerViewRepresentable(player: player)
                .onDisappear {
                    player.pause()
                }
        }
    }

    private struct AVPlayerViewRepresentable: NSViewRepresentable {
        let player: AVPlayer

        func makeNSView(context: Context) -> AVPlayerView {
            let view = AVPlayerView()
            view.controlsStyle = .floating
            view.videoGravity = .resizeAspect
            view.showsFullScreenToggleButton = true
            view.player = player
            return view
        }

        func updateNSView(_ view: AVPlayerView, context: Context) {
            if view.player !== player {
                view.player = player
            }
        }

        static func dismantleNSView(_ view: AVPlayerView, coordinator: ()) {
            view.player?.pause()
            view.player = nil
        }
    }

    private struct UnsupportedVideoPreview: View {
        let previewURL: URL?
        let fileExtension: String

        var body: some View {
            VStack(spacing: 14) {
                if let previewURL {
                    AsyncImage(url: previewURL) { phase in
                        if let image = phase.image {
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                        } else {
                            Image(systemName: "film")
                                .font(.system(size: 48))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Image(systemName: "film")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 5) {
                    Text("\(fileExtension) video")
                        .font(.headline)
                    Text("This video format cannot be previewed in macOS. You can still save the original file.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)
                }
                .padding(.bottom, 20)
            }
            .padding(18)
        }
    }
}
