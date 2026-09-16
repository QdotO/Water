import XCTest

final class TideGlassPrototypeTests: XCTestCase {
    @MainActor
    func testReservoirControlsAndBackgroundGuides() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--tide-glass-prototype"]
        app.launch()
        XCTAssertTrue(app.staticTexts["32 oz left"].waitForExistence(timeout: 10))
        capture("half-soft")
        app.buttons["tide.log"].tap()
        XCTAssertTrue(app.staticTexts["24 oz left"].waitForExistence(timeout: 3))
        capture("drained-24")
        app.buttons["tide.undo"].tap()
        XCTAssertTrue(app.staticTexts["32 oz left"].waitForExistence(timeout: 3))

        let guide = app.segmentedControls["tide.guide"]
        guide.buttons["Clear"].tap()
        XCTAssertTrue(guide.buttons["Clear"].isSelected)
        capture("half-clear")
        guide.buttons["Hidden"].tap()
        XCTAssertTrue(guide.buttons["Hidden"].isSelected)
        capture("half-hidden")
        guide.buttons["Soft"].tap()
        XCTAssertTrue(guide.buttons["Soft"].isSelected)

        app.buttons["tide.full"].tap()
        XCTAssertTrue(app.staticTexts["64 oz left"].waitForExistence(timeout: 3))
        capture("full")
        app.buttons["tide.empty"].tap()
        XCTAssertTrue(app.staticTexts["Goal reached"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["tide.log"].isEnabled)
        capture("complete")
        app.buttons["tide.half"].tap()
        app.buttons["tide.goal"].tap()
        app.buttons["96 oz"].tap()
        XCTAssertTrue(app.staticTexts["64 oz left"].waitForExistence(timeout: 3))
        capture("custom-goal")
    }

    @MainActor
    func testNearEmptyFinishesWithoutNegativeRemaining() {
        let app = XCUIApplication()
        app.launchArguments = ["--tide-glass-prototype", "--tide-glass-near-empty"]
        app.launch()
        XCTAssertTrue(app.staticTexts["1 oz left"].waitForExistence(timeout: 10))
        capture("near-empty")
        app.buttons["tide.log"].tap()
        XCTAssertTrue(app.staticTexts["Goal reached"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["tide.log"].isEnabled)
        capture("near-empty-complete")
    }

    @MainActor
    func testReducedMotionLaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["--tide-glass-prototype", "--tide-glass-reduce-motion"]
        app.launch()
        XCTAssertTrue(app.staticTexts["32 oz left"].waitForExistence(timeout: 10))
        app.swipeUp()
        XCTAssertEqual(app.switches["tide.still"].value as? String, "1")
        capture("still-water")
    }

    @MainActor
    private func capture(_ name: String) {
        // Let the deliberate 0.85-second drain transition settle before evidence.
        Thread.sleep(forTimeInterval: 1.2)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "tide-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
