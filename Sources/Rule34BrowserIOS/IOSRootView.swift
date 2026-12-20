import AVKit
import Photos
import SwiftUI
import UIKit

struct IOSRootView: View {
    @ObservedObject var searchModel: SearchModel
    @ObservedObject var apiSettings: APISettings
    @Binding var adultUseConfirmed: Bool

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var tagInput = ""
    @State private var selectedPost: Rule34Post?
    @State private var showingAPISettings = false
    @State private var alertMessage: String?

    private var gridColumns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 12),
            count: horizontalSizeClass == .compact ? 2 : 3
        )
    }

    var body: some View {
        Group {
            if adultUseConfirmed {
                browser
            } else {
                ageConfirmation
            }
        }
        .preferredColorScheme(.dark)
        .sheet(item: $selectedPost) { post in
            IOSPostDetailView(post: post, posts: searchModel.posts)
        }
        .sheet(isPresented: $showingAPISettings) {
            IOSAPISettingsView(settings: apiSettings)
        }
        .alert("Rule34 Browser", isPresented: alertPresented) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var browser: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    searchPanel
                    results
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .background {
                LinearGradient(
                    colors: [Color(red: 0.11, green: 0.08, blue: 0.15), .black],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            }
            .navigationTitle("Rule34 Browser")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAPISettings = true
                    } label: {
                        Label("API Access", systemImage: "key")
                    }
                    .accessibilityLabel("API Access")
                }
            }
            .onChange(of: searchModel.errorMessage) { _, error in
                if searchModel.posts.isEmpty, let error {
                    alertMessage = error
                }
            }
        }
    }

    private var searchPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Search posts")
                .font(.title2.weight(.bold))
            Text("Use multiple tags separated by spaces or commas.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Tags", text: $tagInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit(runSearch)
                    .accessibilityLabel("Search tags")
                if !tagInput.isEmpty {
                    Button {
                        tagInput = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))

            Button(action: runSearch) {
                HStack {
                    if searchModel.isLoading && searchModel.posts.isEmpty {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "arrow.right")
                        Text("Search")
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
            }
            .buttonStyle(.borderedProminent)
            .tint(.pink)
            .disabled(searchModel.isLoading)
        }
        .padding(18)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20))
    }

    @ViewBuilder
    private var results: some View {
        if searchModel.isLoading && searchModel.posts.isEmpty {
            emptyState(
                title: "Searching…",
                description: "Loading matching posts.",
                symbol: "magnifyingglass"
            ) {
                ProgressView()
            }
        } else if !searchModel.hasSearched {
            emptyState(
                title: "Find something to explore",
                description: "Enter multiple tags to narrow your search.",
                symbol: "tag"
            )
        } else if searchModel.posts.isEmpty {
            emptyState(
                title: "No posts found",
                description: searchModel.errorMessage ?? "Try a different combination of tags.",
                symbol: "photo.on.rectangle.angled"
            )
        } else {
            LazyVGrid(columns: gridColumns, spacing: 12) {
                ForEach(searchModel.posts) { post in
                    Button {
                        selectedPost = post
                    } label: {
                        IOSPostCard(post: post)
                    }
                    .buttonStyle(.plain)
                    .onAppear {
                        if post.id == searchModel.posts.last?.id {
                            Task { await searchModel.loadMore() }
                        }
                    }
                }
            }

            if searchModel.isLoading {
                HStack {
                    Spacer()
                    ProgressView("Loading more…")
                    Spacer()
                }
                .padding(.vertical, 12)
            }
        }
    }

    private func emptyState<Accessory: View>(
        title: String,
        description: String,
        symbol: String,
        @ViewBuilder accessory: () -> Accessory = { EmptyView() }
    ) -> some View {
        VStack(spacing: 14) {
            accessory()
            Image(systemName: symbol)
                .font(.system(size: 42))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            Text(description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if !apiSettings.isConfigured && searchModel.hasSearched {
                Button("Set Up API Access") {
                    showingAPISettings = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 230)
        .padding(20)
    }

    private var ageConfirmation: some View {
        VStack(spacing: 22) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 58))
                .foregroundStyle(.orange.gradient)
            Text("Adults only")
                .font(.largeTitle.bold())
            Text("This app connects to Rule34, which may contain sexually explicit adult material. You must be 18 or older to continue.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("I am 18 or older") {
                adultUseConfirmed = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.pink)
        }
        .padding(30)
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

private struct IOSPostCard: View {
    let post: Rule34Post

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            AsyncImage(url: post.sampleURL ?? post.previewURL) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .scaledToFit()
                } else if case .failure = phase {
                    placeholder("photo")
                } else {
                    placeholder("photo")
                        .overlay { ProgressView() }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 150)
            .background(.black)
            .clipped()
            .overlay(alignment: .topTrailing) {
                if post.isVideo {
                    Image(systemName: "play.fill")
                        .font(.caption.weight(.bold))
                        .padding(8)
                        .background(.black.opacity(0.7), in: Circle())
                        .padding(8)
                }
            }

            HStack {
                Text("#\(post.id)")
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let score = post.score {
                    Label(score, systemImage: "arrow.up")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 9)
        }
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 15))
        .clipShape(RoundedRectangle(cornerRadius: 15))
        .contentShape(RoundedRectangle(cornerRadius: 15))
    }

    private func placeholder(_ symbol: String) -> some View {
        Rectangle()
            .fill(.white.opacity(0.07))
            .overlay {
                Image(systemName: symbol)
                    .foregroundStyle(.secondary)
            }
    }
}

private struct IOSPostDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let posts: [Rule34Post]
    @State private var selectedIndex: Int
    @State private var player: AVPlayer?
    @State private var isSharing = false
    @State private var isSavingPhoto = false
    @State private var shareFile: IOSShareFile?
    @State private var temporaryShareURL: URL?
    @State private var alertTitle = "Couldn't prepare media"
    @State private var alertMessage: String?

    init(post: Rule34Post, posts: [Rule34Post]) {
        self.posts = posts
        _selectedIndex = State(initialValue: posts.firstIndex(where: { $0.id == post.id }) ?? 0)
    }

    private var post: Rule34Post { posts[selectedIndex] }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    media
                        .frame(maxWidth: .infinity)
                        .frame(height: 340)
                        .background(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                    if !post.isVideo {
                        Button {
                            Task { await saveImageToPhotos() }
                        } label: {
                            if isSavingPhoto {
                                ProgressView()
                                    .frame(maxWidth: .infinity)
                            } else {
                                Label("Save to Photos", systemImage: "square.and.arrow.down")
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.pink)
                        .disabled(isSavingPhoto || isSharing || post.fileURL == nil)
                    }

                    HStack(spacing: 12) {
                        if let rating = post.rating {
                            Label(rating.uppercased(), systemImage: "eye")
                        }
                        if let score = post.score {
                            Label(score, systemImage: "arrow.up")
                        }
                        if post.isVideo {
                            Label(post.fileURL?.pathExtension.uppercased() ?? "VIDEO", systemImage: "film")
                        }
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                    Text("Tags")
                        .font(.headline)
                    Text(post.tags.isEmpty ? "No tags provided" : post.tags)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(16)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("#\(post.id)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        movePost(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .disabled(selectedIndex == 0)
                    .accessibilityLabel("Previous post")

                    Button {
                        movePost(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                    }
                    .disabled(selectedIndex == posts.count - 1)
                    .accessibilityLabel("Next post")

                    Button {
                        Task { await sharePost() }
                    } label: {
                        if isSharing {
                            ProgressView()
                        } else {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                    .disabled(isSharing || post.fileURL == nil)
                    .accessibilityLabel("Save or share original media")
                }
            }
            .onChange(of: post.id) { _, _ in preparePlayer() }
            .onAppear(perform: preparePlayer)
            .onDisappear {
                player?.pause()
            }
            .alert(alertTitle, isPresented: alertPresented) {
                Button("OK", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
        }
        .sheet(item: $shareFile, onDismiss: removeTemporaryShareFile) { file in
            IOSActivityView(activityItems: [file.url])
                .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var media: some View {
        if post.isNativePreviewableVideo, let player {
            VideoPlayer(player: player)
        } else if post.isVideo {
            VStack(spacing: 14) {
                previewImage
                Label("\(post.fileURL?.pathExtension.uppercased() ?? "VIDEO") video", systemImage: "film")
                    .font(.headline)
                Text("This format can't be played here. You can still share or save the original file.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(12)
        } else {
            AsyncImage(url: post.sampleURL ?? post.fileURL) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .scaledToFit()
                } else if case .failure = phase {
                    Image(systemName: "photo")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                } else {
                    ProgressView("Loading preview…")
                }
            }
        }
    }

    @ViewBuilder
    private var previewImage: some View {
        AsyncImage(url: post.sampleURL ?? post.previewURL) { phase in
            if let image = phase.image {
                image
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: "film")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxHeight: 240)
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

    private func movePost(by offset: Int) {
        guard let nextIndex = PostNavigation.adjacentIndex(
            currentIndex: selectedIndex,
            itemCount: posts.count,
            offset: offset
        ) else { return }
        selectedIndex = nextIndex
    }

    private func sharePost() async {
        isSharing = true
        defer { isSharing = false }

        do {
            let destination = try await downloadMedia()
            temporaryShareURL = destination
            shareFile = IOSShareFile(url: destination)
        } catch {
            alertTitle = "Couldn't share media"
            alertMessage = error.localizedDescription
        }
    }

    private func saveImageToPhotos() async {
        guard !post.isVideo, post.fileURL != nil else { return }
        isSavingPhoto = true
        defer { isSavingPhoto = false }

        let authorization = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard authorization == .authorized || authorization == .limited else {
            alertTitle = "Photo Access Needed"
            alertMessage = "Allow Rule34 Browser to add photos in Settings before saving images."
            return
        }

        do {
            let imageURL = try await downloadMedia()
            defer { removeTemporaryMedia(at: imageURL) }
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: imageURL)
            }
            alertTitle = "Saved to Photos"
            alertMessage = "The image was saved to your photo library."
        } catch {
            alertTitle = "Couldn't save image"
            alertMessage = error.localizedDescription
        }
    }

    private func downloadMedia() async throws -> URL {
        guard let sourceURL = post.fileURL else {
            throw URLError(.badURL)
        }
        let (downloadedURL, response) = try await URLSession.shared.download(from: sourceURL)
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let fileExtension = preferredExtension(from: httpResponse, sourceURL: sourceURL)
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("Rule34-\(UUID().uuidString).\(fileExtension)")
        try FileManager.default.moveItem(at: downloadedURL, to: destination)
        return destination
    }

    private func preferredExtension(from response: HTTPURLResponse, sourceURL: URL) -> String {
        let sourceExtension = sourceURL.pathExtension.lowercased()
        if !sourceExtension.isEmpty { return sourceExtension }

        switch response.mimeType?.lowercased() {
        case "image/jpeg": return "jpg"
        case "image/png": return "png"
        case "image/gif": return "gif"
        case "image/webp": return "webp"
        case "video/mp4": return "mp4"
        case "video/webm": return "webm"
        default: return "bin"
        }
    }

    private func removeTemporaryShareFile() {
        guard let temporaryShareURL else { return }
        self.temporaryShareURL = nil
        removeTemporaryMedia(at: temporaryShareURL)
    }

    private func removeTemporaryMedia(at url: URL) {
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            NSLog("Rule34 Browser couldn't remove temporary shared media: %@", error.localizedDescription)
        }
    }
}

private struct IOSShareFile: Identifiable {
    let id = UUID()
    let url: URL
}

private struct IOSActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

private struct IOSAPISettingsView: View {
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
                        .keyboardType(.numberPad)
                        .textContentType(.username)
                    SecureField("API key", text: $apiKey)
                        .textContentType(.password)
                    Link(
                        "Get credentials from Rule34",
                        destination: URL(string: "https://rule34.xxx/index.php?page=account&s=options")!
                    )
                }

                Section("Privacy") {
                    Text("Your API key is stored in iOS Keychain and sent to api.rule34.xxx with each search. Follow the site's API terms; API clients may not display ads or use paywalls.")
                    if let keychainError = settings.keychainError {
                        Text(keychainError)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("API Access")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try settings.save(userID: userID, apiKey: apiKey)
                            dismiss()
                        } catch {
                            alertMessage = error.localizedDescription
                        }
                    }
                }
            }
            .alert("Couldn't save credentials", isPresented: alertPresented) {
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
