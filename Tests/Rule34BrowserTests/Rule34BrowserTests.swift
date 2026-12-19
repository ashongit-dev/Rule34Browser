import XCTest
@testable import Rule34Browser

final class Rule34BrowserTests: XCTestCase {
    func testParseTagsSupportsWhitespaceCommasAndDeduplicatesCaseInsensitively() {
        XCTAssertEqual(
            SearchModel.parseTags("cat_girl, blue_hair  CAT_GIRL\nsolo"),
            ["cat_girl", "blue_hair", "solo"]
        )
    }

    func testPostDecodingAcceptsStringAndNumericAPIFields() throws {
        let data = Data(#"[{"id":123,"file_url":"https://example.test/clip.mp4","preview_url":"https://example.test/thumb.jpg","tags":"sample tag","score":7}]"#.utf8)
        let posts = try JSONDecoder().decode([Rule34Post].self, from: data)

        XCTAssertEqual(posts.first?.id, "123")
        XCTAssertEqual(posts.first?.score, "7")
        XCTAssertTrue(posts.first?.isVideo == true)
        XCTAssertTrue(posts.first?.isNativePreviewableVideo == true)
    }

    func testWebMIsRecognizedAsVideoButNotOpenedByAVFoundation() throws {
        let data = Data(#"[{"id":456,"file_url":"https://example.test/clip.webm"}]"#.utf8)
        let post = try XCTUnwrap(JSONDecoder().decode([Rule34Post].self, from: data).first)

        XCTAssertTrue(post.isVideo)
        XCTAssertFalse(post.isNativePreviewableVideo)
    }

    func testDownloadedFileIsCopiedToChosenFolderWithoutOverwriting() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("Rule34BrowserTests-\(UUID().uuidString)", isDirectory: true)
        let folder = root.appendingPathComponent("Downloads", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let temporaryFile = root.appendingPathComponent("URLSession-download.tmp")
        try Data("media".utf8).write(to: temporaryFile)
        let firstDestination = folder.appendingPathComponent("rule34-42.mp4")

        try DownloadFileInstaller.install(temporaryFile, to: firstDestination, in: folder)
        XCTAssertThrowsError(
            try DownloadFileInstaller.install(temporaryFile, to: firstDestination, in: folder)
        )

        XCTAssertEqual(try Data(contentsOf: firstDestination), Data("media".utf8))
    }

    func testPostNavigationMovesWithinResultsWithoutWrapping() {
        XCTAssertNil(PostNavigation.adjacentIndex(currentIndex: 0, itemCount: 3, offset: -1))
        XCTAssertEqual(PostNavigation.adjacentIndex(currentIndex: 0, itemCount: 3, offset: 1), 1)
        XCTAssertEqual(PostNavigation.adjacentIndex(currentIndex: 2, itemCount: 3, offset: -1), 1)
        XCTAssertNil(PostNavigation.adjacentIndex(currentIndex: 2, itemCount: 3, offset: 1))
        XCTAssertNil(PostNavigation.adjacentIndex(currentIndex: 0, itemCount: 0, offset: 1))
    }
}
