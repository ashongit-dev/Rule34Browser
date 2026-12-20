import AVKit
import SwiftUI

struct TVRootView: View {
    @ObservedObject var searchModel: SearchModel
    @ObservedObject var apiSettings: APISettings
    @ObservedObject var downloads: TVDownloadStore
    @Binding var adultUseConfirmed: Bool

    @State private var tagInput = ""
    @State private var selectedPost: Rule34Post?
    @State private var showingAPISettings = false
    @State private var alertMessage: String?
    @FocusState private var isSearchFieldFocused: Bool

    var body: some View {
        Group {
            if adultUseConfirmed {
                NavigationStack {
                    browser
                }
            } else {
                ageConfirmation
            }
        }
        .preferredColorScheme(.dark)
        .sheet(item: $selectedPost) { post in
            TVPostDetailView(
                post: post,
                posts: searchModel.posts,
                downloads: downloads
            )
        }
        .sheet(isPresented: $showingAPISettings) {
            TVAPISettingsView(settings: apiSettings)
        }
        .alert("Rule34 Browser", isPresented: alertPresented) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var browser: some View {
        VStack(alignment: .leading, spacing: 28) {
            header
            searchBar
            results
        }
        .padding(.horizontal, 72)
        .padding(.top, 44)
        .padding(.bottom, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            LinearGradient(
                colors: [Color(red: 0.11, green: 0.08, blue: 0.15), .black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
        .onChange(of: searchModel.errorMessage) { _, error in
            if searchModel.posts.isEmpty, let error {
                alertMessage = error
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 22) {
            Image(systemName: "sparkle.magnifyingglass")
                .font(.system(size: 54, weight: .medium))
                .foregroundStyle(.pink.gradient)
                .frame(width: 92, height: 92)
                .background(.pink.opacity(0.13), in: RoundedRectangle(cornerRadius: 24))

            VStack(alignment: .leading, spacing: 8) {
                Text("Rule34 Browser")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                Text("Search posts by one or more tags")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            NavigationLink {
                TVSavedMediaView(downloads: downloads)
            } label: {
                Label("Saved \(downloads.files.count)", systemImage: "square.and.arrow.down")
            }
            .buttonStyle(.bordered)

            Button {
                showingAPISettings = true
            } label: {
                Label("API Access", systemImage: "key")
            }
            .buttonStyle(.bordered)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 18) {
            Image(systemName: "magnifyingglass")
                .font(.title2)
                .foregroundStyle(.secondary)

            TextField("Tags separated by spaces or commas", text: $tagInput)
                .font(.title3)
                .submitLabel(.search)
                .onSubmit(runSearch)
                .accessibilityLabel("Search tags")
                .focused($isSearchFieldFocused)

            if !tagInput.isEmpty {
                Button {
                    tagInput = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }

            Button(action: runSearch) {
                if searchModel.isLoading && searchModel.posts.isEmpty {
                    ProgressView()
                } else {
                    Label("Search", systemImage: "arrow.right")
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.pink)
            .disabled(searchModel.isLoading)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder
    private var results: some View {
        if searchModel.isLoading && searchModel.posts.isEmpty {
            TVEmptyState(
                title: "Searching Rule34…",
                description: "Loading matching posts.",
                systemImage: "magnifyingglass"
            ) {
                ProgressView()
            }
        } else if !searchModel.hasSearched {
            TVEmptyState(
                title: "Find something to explore",
                description: "Enter multiple tags to narrow your search.",
                systemImage: "tag"
            )
        } else if searchModel.posts.isEmpty {
            TVEmptyState(
                title: "No posts found",
                description: searchModel.errorMessage ?? "Try a different combination of tags.",
                systemImage: "photo.on.rectangle.angled"
            ) {
                if !apiSettings.isConfigured {
                    Button("Set Up API Access") {
                        showingAPISettings = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.pink)
                }
            }
        } else {
            TVPostGrid(
                posts: searchModel.posts,
                loadMore: { Task { await searchModel.loadMore() } }
            ) { post in
                selectedPost = post
            }
        }
    }

    private var ageConfirmation: some View {
        VStack(spacing: 26) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 76))
                .foregroundStyle(.orange.gradient)
            Text("Adults only")
                .font(.system(size: 48, weight: .bold, design: .rounded))
            Text("This app connects to Rule34, which may contain sexually explicit adult material. You must be 18 or older to continue.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 1000)
            Button("I am 18 or older") {
                adultUseConfirmed = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.pink)
        }
        .padding(72)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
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
}

private struct TVPostGrid: View {
    let posts: [Rule34Post]
    let loadMore: () -> Void
    let select: (Rule34Post) -> Void

    @FocusState private var focusedPostID: String?
    private let columns = [GridItem(.adaptive(minimum: 320, maximum: 430), spacing: 34)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, alignment: .leading, spacing: 34) {
                ForEach(posts) { post in
                    Button {
                        select(post)
                    } label: {
                        TVPostCard(post: post, isFocused: focusedPostID == post.id)
                    }
                    .buttonStyle(.plain)
                    .focused($focusedPostID, equals: post.id)
                    .zIndex(focusedPostID == post.id ? 1 : 0)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 20)

            if posts.count >= 100 {
                Button("Load More") {
                    loadMore()
                }
                .buttonStyle(.bordered)
                .padding(.bottom, 28)
            }
        }
        .accessibilityLabel("Search results")
    }
}

private struct TVPostCard: View {
    let post: Rule34Post
    let isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                AsyncImage(url: post.previewURL ?? post.sampleURL ?? post.fileURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    case .failure:
                        placeholder("photo")
                    case .empty:
                        placeholder("arrow.down.circle")
                            .overlay { ProgressView() }
                    @unknown default:
                        placeholder("photo")
                    }
                }
                .frame(height: 220)
                .frame(maxWidth: .infinity)
                .clipped()
                .background(.white.opacity(0.06))

                if post.isVideo {
                    Label("VIDEO", systemImage: "play.fill")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.black.opacity(0.8), in: Capsule())
                        .padding(12)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))

            Text(post.tags.isEmpty ? "Post #\(post.id)" : post.tags)
                .font(.callout)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            HStack(spacing: 14) {
                if let rating = post.rating {
                    Text(rating.uppercased())
                }
                if let score = post.score {
                    Label(score, systemImage: "heart.fill")
                }
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(
            isFocused ? Color.white.opacity(0.17) : Color.white.opacity(0.06),
            in: RoundedRectangle(cornerRadius: 26)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 26)
                .strokeBorder(isFocused ? Color.pink.opacity(0.9) : .clear, lineWidth: 3)
        }
        .scaleEffect(isFocused ? 1.06 : 1)
        .animation(.easeOut(duration: 0.16), value: isFocused)
    }

    private func placeholder(_ symbol: String) -> some View {
        Rectangle()
            .fill(.white.opacity(0.06))
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
            }
    }
}

private struct TVPostDetailView: View {
    let posts: [Rule34Post]
    @ObservedObject var downloads: TVDownloadStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedIndex: Int
    @State private var isSaving = false
    @State private var alertMessage: String?
    @State private var savedMessage: String?
    @State private var player: AVPlayer?

    init(post: Rule34Post, posts: [Rule34Post], downloads: TVDownloadStore) {
        self.posts = posts
        self.downloads = downloads
        _selectedIndex = State(initialValue: posts.firstIndex(where: { $0.id == post.id }) ?? 0)
    }

    private var post: Rule34Post { posts[selectedIndex] }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 24) {
                Button {
                    movePost(by: -1)
                } label: {
                    Label("Previous", systemImage: "chevron.left")
                }
                .disabled(selectedIndex == 0)

                VStack(alignment: .leading, spacing: 5) {
                    Text("Post #\(post.id)")
                        .font(.title2.weight(.semibold))
                    Text("\(selectedIndex + 1) of \(posts.count) · \(post.rating?.uppercased() ?? "RATING UNKNOWN")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Button {
                    movePost(by: 1)
                } label: {
                    Label("Next", systemImage: "chevron.right")
                }
                .disabled(selectedIndex == posts.count - 1)

                Spacer()

                Button {
                    Task { await savePost() }
                } label: {
                    if isSaving {
                        ProgressView()
                    } else {
                        Label("Save to Apple TV", systemImage: "arrow.down.to.line")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
                .disabled(isSaving || post.fileURL == nil)

                Button("Done") { dismiss() }
            }
            .padding(.horizontal, 54)
            .padding(.vertical, 26)

            media
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.black)

            HStack(alignment: .top, spacing: 18) {
                Text("TAGS")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(post.tags.isEmpty ? "No tags provided" : post.tags)
                    .font(.callout)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let savedMessage {
                    Label(savedMessage, systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }
            .padding(.horizontal, 54)
            .padding(.vertical, 22)
        }
        .background(Color.black.ignoresSafeArea())
        .onChange(of: post.id) { _, _ in
            preparePlayer()
            savedMessage = nil
        }
        .onDisappear {
            player?.pause()
        }
        .alert("Couldn't save media", isPresented: alertPresented) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
        .onAppear(perform: preparePlayer)
    }

    @ViewBuilder
    private var media: some View {
        if post.isNativePreviewableVideo, let player {
            VideoPlayer(player: player)
                .onDisappear { player.pause() }
        } else if post.isVideo {
            VStack(spacing: 20) {
                previewImage
                Label("\(post.fileURL?.pathExtension.uppercased() ?? "VIDEO") video", systemImage: "film")
                    .font(.title3)
                Text("This format can't be played here, but you can save the original file to Apple TV.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 800)
            }
        } else {
            AsyncImage(url: post.sampleURL ?? post.fileURL) { phase in
                if let image = phase.image {
                    image.resizable().aspectRatio(contentMode: .fit)
                } else if case .failure = phase {
                    TVEmptyState(
                        title: "Preview unavailable",
                        description: "Try saving the original file.",
                        systemImage: "photo"
                    )
                } else {
                    ProgressView("Loading preview…")
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 20)
        }
    }

    @ViewBuilder
    private var previewImage: some View {
        AsyncImage(url: post.sampleURL ?? post.previewURL) { phase in
            if let image = phase.image {
                image.resizable().aspectRatio(contentMode: .fit)
            } else {
                Image(systemName: "film")
                    .font(.system(size: 72))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxHeight: 420)
    }

    private var alertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    private func preparePlayer() {
        guard post.isNativePreviewableVideo, let url = post.fileURL else {
            player?.pause()
            player = nil
            return
        }
        player?.pause()
        let nextPlayer = AVPlayer(url: url)
        player = nextPlayer
        nextPlayer.play()
    }

    private func savePost() async {
        isSaving = true
        defer { isSaving = false }
        do {
            let destination = try await downloads.save(post)
            savedMessage = "Saved as \(destination.lastPathComponent)"
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    private func movePost(by offset: Int) {
        guard let nextIndex = PostNavigation.adjacentIndex(
            currentIndex: selectedIndex,
            itemCount: posts.count,
            offset: offset
        ) else { return }
        selectedIndex = nextIndex
    }
}

private struct TVSavedMediaView: View {
    @ObservedObject var downloads: TVDownloadStore
    @State private var alertMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            Text("Saved on Apple TV")
                .font(.largeTitle.bold())
            Text("Downloads are kept in this app's private storage. tvOS doesn't provide a user-selectable download folder.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 1000, alignment: .leading)

            if downloads.files.isEmpty {
                TVEmptyState(
                    title: "No saved media yet",
                    description: "Save a post to keep a local copy in this app.",
                    systemImage: "square.and.arrow.down"
                )
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 360), spacing: 24)], spacing: 24) {
                        ForEach(downloads.files, id: \.lastPathComponent) { file in
                            HStack(spacing: 18) {
                                Image(systemName: Self.isVideo(file) ? "film" : "photo")
                                    .font(.system(size: 34))
                                    .foregroundStyle(.pink)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(file.lastPathComponent)
                                        .font(.headline)
                                        .lineLimit(1)
                                    Text(Self.isVideo(file) ? "Video" : "Image")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button(role: .destructive) {
                                    do {
                                        try downloads.remove(file)
                                    } catch {
                                        alertMessage = error.localizedDescription
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .padding(20)
                            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 72)
        .padding(.vertical, 44)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.black.ignoresSafeArea())
        .alert("Couldn't delete file", isPresented: alertPresented) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
        .onAppear { downloads.refresh() }
    }

    private static func isVideo(_ file: URL) -> Bool {
        ["mp4", "webm", "mov", "m4v", "avi", "mkv", "ogv"]
            .contains(file.pathExtension.lowercased())
    }

    private var alertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }
}

private struct TVAPISettingsView: View {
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
        NavigationStack {
            Form {
                Section("Rule34 API credentials") {
                    TextField("User ID", text: $userID)
                    SecureField("API key", text: $apiKey)
                    Link(
                        "Get credentials from Rule34",
                        destination: URL(string: "https://rule34.xxx/index.php?page=account&s=options")!
                    )
                }

                Section("Privacy") {
                    Text("Your API key is stored in Apple TV Keychain and sent to api.rule34.xxx with each search. Follow the site's API terms; API clients may not display ads or use paywalls.")
                    if let keychainError = settings.keychainError {
                        Text(keychainError)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Button("Save Credentials") {
                        do {
                            try settings.save(userID: userID, apiKey: apiKey)
                            dismiss()
                        } catch {
                            alertMessage = error.localizedDescription
                        }
                    }
                    .tint(.pink)
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
            .navigationTitle("API Access")
            .alert("Couldn't Save Credentials", isPresented: alertPresented) {
                Button("OK", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private var alertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }
}

private struct TVEmptyState<Accessory: View>: View {
    let title: String
    let description: String
    let systemImage: String
    @ViewBuilder var accessory: Accessory

    init(
        title: String,
        description: String,
        systemImage: String,
        @ViewBuilder accessory: () -> Accessory = { EmptyView() }
    ) {
        self.title = title
        self.description = description
        self.systemImage = systemImage
        self.accessory = accessory()
    }

    var body: some View {
        VStack(spacing: 18) {
            accessory
            Image(systemName: systemImage)
                .font(.system(size: 54))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.title2.weight(.semibold))
            Text(description)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 900)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

