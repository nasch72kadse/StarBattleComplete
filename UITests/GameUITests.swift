import XCTest

final class GameUITests: XCTestCase {
    @MainActor
    func testHintInteractionAndPuzzleSelection() {
        let app = XCUIApplication()
        app.launch()

        app.buttons["Rätsel wählen"].tap()
        app.buttons["puzzle-polaris"].tap()
        if app.buttons["Rückgängig"].isEnabled {
            app.buttons["Weitere Aktionen"].tap()
            app.buttons["Rätsel neu starten"].tap()
            app.buttons["Rätsel zurücksetzen"].tap()
        }

        let first = app.buttons["cell-A1"]
        let knownStar = app.buttons["cell-A5"]
        XCTAssertEqual(first.value as? String, "Leer")
        first.tap()
        XCTAssertEqual(first.value as? String, "Stern")

        app.buttons["show-hint"].tap()
        XCTAssertTrue(app.staticTexts["hint-explanation"].exists)
        XCTAssertTrue((first.value as? String)?.contains("vom Hinweis markiert") == true)
        app.buttons["apply-hint"].tap()
        XCTAssertEqual(first.value as? String, "Leer")

        app.buttons["Rückgängig"].tap()
        XCTAssertEqual(first.value as? String, "Stern")
        app.buttons["mode-cross"].tap()
        first.tap()
        XCTAssertEqual(first.value as? String, "Ausgeschlossen")
        first.tap()
        XCTAssertEqual(first.value as? String, "Leer")

        app.buttons["mode-star"].tap()
        knownStar.tap()
        app.terminate()
        app.launch()
        XCTAssertEqual(knownStar.value as? String, "Stern")

        for coordinate in ["A8", "B1", "B3", "C5"] {
            app.buttons["cell-\(coordinate)"].tap()
        }
        app.buttons["mode-cross"].tap()
        for coordinate in ["A4", "B2", "B4"] {
            app.buttons["cell-\(coordinate)"].tap()
        }
        attachScreenshot("01-Spiel", in: app)
        app.buttons["show-hint"].tap()
        XCTAssertTrue(app.staticTexts["hint-explanation"].exists)
        attachScreenshot("02-Hinweis", in: app)

        app.buttons["Rätsel wählen"].tap()
        let antares = app.buttons["puzzle-antares"]
        antares.tap()
        XCTAssertTrue(antares.waitForNonExistence(timeout: 2))
        XCTAssertTrue(app.buttons["cell-J10"].exists)
        app.buttons["Spielregeln"].tap()
        XCTAssertTrue(app.staticTexts["Abstand halten"].exists)
    }

    @MainActor
    private func attachScreenshot(_ title: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = title
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
