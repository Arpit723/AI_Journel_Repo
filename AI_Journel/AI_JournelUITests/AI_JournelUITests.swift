//
//  AI_JournelUITests.swift
//  AI_JournelUITests
//
//  Created by Arpit Parekh on 06/07/26.
//

import NaturalLanguage
import XCTest

final class AI_JournelUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testExample() throws {
        // UI tests must launch the application that they test.
        let app = XCUIApplication()
        app.launch()

        // Use XCTAssert and related functions to verify your tests produce the correct results.
    }

    @MainActor
    func testSemanticSearchResultsAppearInApp() throws {
        try XCTSkipIf(Self.sentenceEmbeddingIsUnavailable, skipWithoutEmbeddingModel)
        let app = XCUIApplication()
        app.launch()
        addEntry("Feeling stressed about the big presentation at work this week.", in: app)

        openSemanticSearch(in: app)

        // The journal list behind the sheet still exposes the entry's text, so the
        // search result is the extra copy that appears after running a search.
        let matches = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "big presentation"))
        let copiesBeforeSearch = matches.count

        let queryField = app.textFields.firstMatch
        queryField.tap()
        queryField.typeText("stressful week at work")
        app.buttons["Run Search"].firstMatch.tap()

        XCTAssertTrue(waitUntil { matches.count > copiesBeforeSearch }, "Semantic search results should appear in the app")
    }

    @MainActor
    func testTappingSemanticSearchResultOpensEntry() throws {
        try XCTSkipIf(Self.sentenceEmbeddingIsUnavailable, skipWithoutEmbeddingModel)
        let app = XCUIApplication()
        app.launch()
        addEntry("Went for a long run by the river to clear my head.", in: app)

        openSemanticSearch(in: app)
        let queryField = app.textFields.firstMatch
        queryField.tap()
        queryField.typeText("exercise to clear my head\n")

        // Only the search result can be tapped; the copy in the journal list behind
        // the sheet is covered by it.
        let matches = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "long run by the river"))
        XCTAssertTrue(waitUntil { tappable(in: matches) != nil }, "Semantic search results should appear in the app")
        tappable(in: matches)?.tap()
        XCTAssertTrue(app.navigationBars["Entry"].waitForExistence(timeout: 5), "Tapping a result should open the entry")
    }

    @MainActor
    func testSemanticSearchReportsWhenModelIsUnavailable() throws {
        try XCTSkipUnless(Self.sentenceEmbeddingIsUnavailable, "The sentence-embedding model is installed here, so this can only run elsewhere")
        let app = XCUIApplication()
        app.launch()
        addEntry("Feeling stressed about the big presentation at work this week.", in: app)

        openSemanticSearch(in: app)
        let queryField = app.textFields.firstMatch
        queryField.tap()
        queryField.typeText("stressful week at work\n")

        let message = app.staticTexts["Semantic search isn't available — the on-device language model couldn't be loaded."]
        XCTAssertTrue(message.waitForExistence(timeout: 10), "The screen should say the search couldn't run rather than imply nothing matched")
    }

    private let skipWithoutEmbeddingModel = "The sentence-embedding model isn't installed on this simulator, so semantic search can't find anything"

    // The first lookup of the embedding model can come back empty in a cold process
    // even where the model is installed, so give it time before deciding.
    private static let sentenceEmbeddingIsUnavailable: Bool = {
        let deadline = Date().addingTimeInterval(10)
        while NLEmbedding.sentenceEmbedding(for: .english) == nil, Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        }
        return NLEmbedding.sentenceEmbedding(for: .english) == nil
    }()

    private func tappable(in query: XCUIElementQuery) -> XCUIElement? {
        query.allElementsBoundByIndex.first { $0.exists && !$0.frame.isEmpty && $0.isHittable }
    }

    private func waitUntil(timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return condition()
    }

    private func addEntry(_ text: String, in app: XCUIApplication) {
        app.buttons["Add Entry"].firstMatch.tap()
        let editor = app.textViews.firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        editor.typeText(text)
        app.buttons["Done"].firstMatch.tap()
    }

    private func openSemanticSearch(in app: XCUIApplication) {
        app.buttons["Debug"].firstMatch.tap()
        let menuItem = app.buttons["Semantic Search Test…"].firstMatch
        XCTAssertTrue(menuItem.waitForExistence(timeout: 5))
        menuItem.tap()
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
