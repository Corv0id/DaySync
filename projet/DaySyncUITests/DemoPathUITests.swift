import XCTest

/// Automated version of the demo path (docs/screens.md) and of the manual scenarios MS1-MS4.
/// Each test starts from the deterministic demo data (`-seedDemoData`) and saves screenshots as attachments.
@MainActor
final class DemoPathUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-seedDemoData"]
        app.launch()
        resetFocusDefaults()
        tab("Today").tap()
    }

    // MS2 / M5: empty and duplicate titles are rejected with a visible message; a valid task is added.
    func testAddTaskShowsValidationErrorsThenSaves() {
        app.buttons["Add task"].tap()
        let form = app.navigationBars["New task"]
        XCTAssertTrue(form.waitForExistence(timeout: 5))

        form.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Title can't be empty."].waitForExistence(timeout: 3))
        XCTAssertTrue(form.exists, "the sheet must stay open after an error")
        snapshot("02-empty-title-error")

        let title = app.textFields["Title"]
        title.tap()
        title.typeText("Gym")
        form.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["A task with this title already exists on this day."].waitForExistence(timeout: 3))

        title.tap()
        title.typeText(" session")
        app.buttons["High"].tap()
        form.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Gym session"].waitForExistence(timeout: 5))
        XCTAssertFalse(form.exists)
        snapshot("01-today")
    }

    // MS4 + MS3: detail → "Focus on this task" → timer paused → full close → relaunch keeps task and timer.
    func testFocusHandoffAndTimerSurviveRelaunch() {
        app.staticTexts["Revise algorithms"].tap()
        XCTAssertTrue(app.buttons["Focus on this task"].waitForExistence(timeout: 5))
        app.buttons["Focus on this task"].tap()

        XCTAssertTrue(app.navigationBars["Focus"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Revise algorithms"].exists, "the focus tab shows the task from the detail screen")
        app.buttons["Start"].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 3))
        app.buttons["Pause"].tap()
        XCTAssertTrue(app.staticTexts["Focus (paused)"].waitForExistence(timeout: 3))
        snapshot("03-focus-paused")

        app.terminate()
        app.launchArguments = []
        app.launch()

        XCTAssertTrue(app.staticTexts["Revise algorithms"].waitForExistence(timeout: 5), "saved tasks survive a full close")
        tab("Focus").tap()
        XCTAssertTrue(app.staticTexts["Focus (paused)"].waitForExistence(timeout: 5), "the paused timer is restored")
        XCTAssertTrue(app.buttons["Resume"].exists)
        XCTAssertTrue(app.staticTexts["Revise algorithms"].exists, "the task link is restored")
        app.buttons["Reset"].tap()
    }

    // M5: a daily goal of 0 is rejected with a visible message; a valid goal is saved and shown.
    func testGoalOutOfRangeIsRejectedThenValidGoalSaves() {
        openGoalEditor()
        let form = app.navigationBars["Daily goal"]
        let field = app.textFields["Tasks to complete"]
        replaceText(in: field, with: "0")
        form.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Daily goal must be between 1 and 20 tasks."].waitForExistence(timeout: 3))
        XCTAssertTrue(form.exists, "the sheet must stay open after an error")

        replaceText(in: field, with: "5")
        form.buttons["Save"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["0 of 5 tasks done"].waitForExistence(timeout: 3))
    }

    // First launch / empty app: after "Delete all data" every screen shows its empty state and nothing crashes.
    func testEmptyStatesAfterDeletingAllData() {
        tab("Insights").tap()
        app.buttons["Settings"].tap()
        app.buttons["Delete all data"].tap()
        app.buttons["Delete everything"].tap()
        XCTAssertTrue(app.staticTexts["All data deleted."].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()

        XCTAssertTrue(app.staticTexts["Keep logging"].waitForExistence(timeout: 5), "fallback recommendation R0")
        XCTAssertTrue(element(showing: "0 of 0").exists, "no tasks planned this week")
        tab("Today").tap()
        XCTAssertTrue(app.staticTexts["No tasks"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["No daily goal set"].exists)
        tab("Sleep").tap()
        XCTAssertTrue(app.staticTexts["No nights logged"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Not enough data: log at least 3 nights to see your regularity score."].exists)
        tab("Focus").tap()
        XCTAssertTrue(app.staticTexts["No task linked. Open a task and tap \"Focus on this task\"."].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Start"].exists)
    }

    // M5: the same night cannot be logged twice.
    func testDuplicateNightIsRejected() {
        tab("Sleep").tap()
        for attempt in 1...2 {
            app.navigationBars["Sleep"].buttons["Log a night"].tap()
            let form = app.navigationBars["Log a night"]
            XCTAssertTrue(form.waitForExistence(timeout: 5))
            form.buttons["Save"].tap()
            if attempt == 1 {
                XCTAssertTrue(form.waitForNonExistence(timeout: 5))
            } else {
                XCTAssertTrue(app.staticTexts["A night ending on this day is already recorded."].waitForExistence(timeout: 3))
                XCTAssertTrue(form.exists)
            }
        }
    }

    // Editing: saving without renaming is not a duplicate; renaming to another task's title is.
    func testEditingATaskChecksDuplicatesAgainstOtherTasksOnly() {
        app.staticTexts["Gym"].tap()
        app.buttons["Edit"].tap()
        let form = app.navigationBars["Edit task"]
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        form.buttons["Save"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "unchanged title must save")

        app.buttons["Edit"].tap()
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        replaceText(in: app.textFields["Title"], with: "Revise algorithms")
        form.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["A task with this title already exists on this day."].waitForExistence(timeout: 3))
        form.buttons["Cancel"].tap()
    }

    // Deleting from the detail screen asks first, returns to the list and removes the task.
    func testDeletingATaskFromItsDetail() {
        app.staticTexts["Gym"].tap()
        app.buttons["Delete task"].tap()
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.navigationBars["Today"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Revise algorithms"].exists)
        XCTAssertFalse(app.staticTexts["Gym"].exists)
    }

    // M5 (permission refused): denying notifications switches the reminder back off and explains how to enable it.
    func testBedtimeReminderDeniedShowsMessage() {
        tab("Insights").tap()
        app.buttons["Settings"].tap()
        let toggle = app.switches["Remind me before bed"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.switches.firstMatch.tap()

        let dontAllow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Don’t Allow"]
        if dontAllow.waitForExistence(timeout: 5) { dontAllow.tap() }

        XCTAssertTrue(app.staticTexts["Notifications are disabled. Enable them in Settings to get reminders."].waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "0", "the switch goes back off")
        XCTAssertTrue(app.descendants(matching: .any)["Open Settings"].exists)
        snapshot("08-reminder-denied")
    }

    // Optional Health import with fictional data (-mockHealthData): imports, then skips duplicates on a second run.
    func testHealthImportWithMockData() {
        app.terminate()
        app.launchArguments = ["-seedDemoData", "-mockHealthData"]
        app.launch()
        tab("Insights").tap()
        app.buttons["Settings"].tap()
        app.buttons["Delete all data"].tap()
        app.buttons["Delete everything"].tap()
        app.buttons["Done"].tap()

        tab("Sleep").tap()
        let importButton = app.buttons["Import from Apple Health"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 5))
        importButton.tap()
        XCTAssertTrue(app.staticTexts["Imported 3 nights (1 skipped)."].waitForExistence(timeout: 5))
        XCTAssertTrue(element(showing: "regular").waitForExistence(timeout: 3), "3 nights are enough for a score")
        snapshot("09-health-import")
        importButton.tap()
        XCTAssertTrue(app.staticTexts["Imported 0 nights (4 skipped)."].waitForExistence(timeout: 5))
    }

    // Swipe right marks a task done; swipe left still deletes.
    func testSwipeActionsCompleteAndDelete() {
        XCTAssertTrue(app.staticTexts["0 of 3 tasks done"].waitForExistence(timeout: 5))
        app.cells.containing(.staticText, identifier: "Gym").firstMatch.swipeRight()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["1 of 3 tasks done"].waitForExistence(timeout: 3))

        app.cells.containing(.staticText, identifier: "Revise algorithms").firstMatch.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.staticTexts["Revise algorithms"].waitForNonExistence(timeout: 3))
    }

    // Editing a night: tapping a row opens it prefilled; saving it unchanged is not a duplicate of itself.
    func testEditingANightSavesWithoutDuplicateError() {
        tab("Sleep").tap()
        let firstNight = app.buttons.matching(NSPredicate(format: "label CONTAINS 'bedtime'")).firstMatch
        XCTAssertTrue(firstNight.waitForExistence(timeout: 5))
        firstNight.tap()
        let form = app.navigationBars["Edit night"]
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        form.buttons["Save"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "an unchanged night must save")
    }

    // First launch: the welcome sheet offers demo data; it does not come back after a relaunch.
    func testOnboardingLoadsDemoDataAndShowsOnce() {
        app.terminate()
        app.launchArguments = ["-showOnboarding"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Welcome to DaySync"].waitForExistence(timeout: 5))
        snapshot("10-onboarding")
        app.buttons["Load demo data"].tap()
        XCTAssertTrue(app.staticTexts["Welcome to DaySync"].waitForNonExistence(timeout: 5))
        tab("Today").tap()
        XCTAssertTrue(app.staticTexts["Gym"].waitForExistence(timeout: 5))

        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.staticTexts["Gym"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Welcome to DaySync"].exists)
    }

    // Custom focus length: presets and a custom value, bad values are rejected, the choice survives a relaunch.
    func testCustomFocusLengthValidatesAndSurvivesRelaunch() {
        tab("Focus").tap()
        let lengthMenu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Length:'")).firstMatch
        XCTAssertTrue(lengthMenu.waitForExistence(timeout: 5))
        XCTAssertEqual(lengthMenu.label, "Length: 25 / 5 min")

        lengthMenu.tap()
        app.buttons["Custom length…"].tap()
        let form = app.navigationBars["Custom length"]
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        replaceText(in: app.textFields["Focus (minutes)"], with: "0")
        form.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Focus length must be between 5 and 120 minutes."].waitForExistence(timeout: 3))
        XCTAssertTrue(form.exists, "the sheet must stay open after an error")

        replaceText(in: app.textFields["Focus (minutes)"], with: "40")
        replaceText(in: app.textFields["Break (minutes)"], with: "31")
        form.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Break length must be between 1 and 30 minutes."].waitForExistence(timeout: 3))

        replaceText(in: app.textFields["Break (minutes)"], with: "8")
        form.buttons["Save"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Length: 40 / 8 min"].waitForExistence(timeout: 3))
        XCTAssertTrue(element(showing: "40 minutes").exists, "the idle timer shows the new length")
        snapshot("11-custom-focus-length")

        app.terminate()
        app.launchArguments = []
        app.launch()
        tab("Focus").tap()
        XCTAssertTrue(app.buttons["Length: 40 / 8 min"].waitForExistence(timeout: 5), "the length survives a full close")
        app.buttons["Length: 40 / 8 min"].tap()
        app.buttons["50 min focus, 10 min break"].tap()
        XCTAssertTrue(app.buttons["Length: 50 / 10 min"].waitForExistence(timeout: 3))
    }

    // A running block keeps its length: the length menu is only offered while idle.
    func testLengthMenuIsHiddenWhileTheTimerRuns() {
        tab("Focus").tap()
        app.buttons["Start"].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Length:'")).firstMatch.exists)
        app.buttons["Reset"].tap()
    }

    // Streak: the demo has 3 days in a row ending yesterday; completing a task today makes it 4.
    func testStreakGrowsWhenATaskIsCompletedToday() {
        XCTAssertTrue(element(showing: "3 days in a row").waitForExistence(timeout: 5))
        XCTAssertTrue(element(showing: "Best: 4 days.").exists)
        XCTAssertTrue(element(showing: "Complete a task today to keep it going.").exists)
        snapshot("12-streak")
        app.buttons["Mark done"].firstMatch.tap()
        XCTAssertTrue(element(showing: "4 days in a row").waitForExistence(timeout: 3))
    }

    // Empty app: no streak and a hint to start one.
    func testNoStreakWhenThereAreNoCompletedTasks() {
        tab("Insights").tap()
        app.buttons["Settings"].tap()
        app.buttons["Delete all data"].tap()
        app.buttons["Delete everything"].tap()
        app.buttons["Done"].tap()
        tab("Today").tap()
        XCTAssertTrue(element(showing: "No streak yet").waitForExistence(timeout: 5))
        XCTAssertTrue(element(showing: "Complete a task today to start a streak.").exists)
    }

    // Action 1: ticking a task updates the goal progress.
    func testMarkingATaskDoneUpdatesGoal() {
        XCTAssertTrue(app.staticTexts["0 of 3 tasks done"].waitForExistence(timeout: 5))
        app.buttons["Mark done"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["1 of 3 tasks done"].waitForExistence(timeout: 3))
    }

    // Action 2: logging last night with the default times (23:00 → 07:00, or now if earlier) saves it and closes the sheet.
    func testLoggingANightSaves() {
        tab("Sleep").tap()
        app.navigationBars["Sleep"].buttons["Log a night"].tap()
        let form = app.navigationBars["Log a night"]
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        form.buttons["Save"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "a valid night closes the sheet")
        XCTAssertTrue(app.navigationBars["Sleep"].exists)
    }

    // Action 4 + M2: a recommendation is passed to its detail screen, which shows the reason.
    func testInsightsRecommendationDetail() {
        tab("Insights").tap()
        let recommendation = app.staticTexts["Plan deep work in the morning"]
        XCTAssertTrue(recommendation.waitForExistence(timeout: 5))
        snapshot("04-insights")
        recommendation.tap()
        XCTAssertTrue(app.staticTexts["Why you see this"].waitForExistence(timeout: 5) ||
                      app.staticTexts["WHY YOU SEE THIS"].exists)
        snapshot("05-recommendation-detail")
    }

    // Action 2: the sleep tab shows the regularity score from the demo nights.
    func testSleepShowsRegularity() {
        tab("Sleep").tap()
        XCTAssertTrue(element(showing: "regular").waitForExistence(timeout: 5), "score label from the demo nights")
        snapshot("06-sleep")
    }

    // M6 / accessibility: VoiceOver gets real words for the timer, the goal bar and the weekly bars.
    func testVoiceOverLabelsDescribeValues() {
        XCTAssertTrue(app.descendants(matching: .any)["Daily goal progress"].waitForExistence(timeout: 5))
        tab("Focus").tap()
        let timer = app.staticTexts["Time remaining"]
        XCTAssertTrue(timer.waitForExistence(timeout: 5))
        XCTAssertTrue((timer.value as? String ?? "").contains("minute"), "the timer value is spoken in words")
        tab("Insights").tap()
        XCTAssertTrue(element(showing: "Monday").waitForExistence(timeout: 5), "bars are named by weekday")
        XCTAssertTrue(element(showing: ", today:").exists, "today's bar is announced as today")
        XCTAssertTrue(element(showing: "This week · ").exists, "the header shows the dates of the week")
    }

    // Apple's automatic accessibility audit on every tab: tap-target size, missing descriptions, traits, clipped text.
    // Contrast and Dynamic Type are checked by screenshots instead: the audit measures rows under the translucent
    // tab bar against the blur and reports Apple's own secondary colours, which iOS darkens with Increase Contrast.
    func testAccessibilityAuditOnEveryTab() throws {
        let checks: XCUIAccessibilityAuditType = [.hitRegion, .sufficientElementDescription, .elementDetection, .trait, .textClipped]
        for name in ["Today", "Sleep", "Focus", "Insights"] {
            tab(name).tap()
            XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5))
            try app.performAccessibilityAudit(for: checks)
        }
    }

    // M6/M7: rotation keeps the list and the selected tab.
    func testRotationKeepsScreen() {
        tab("Sleep").tap()
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.navigationBars["Sleep"].waitForExistence(timeout: 5))
        snapshot("07-sleep-landscape")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.navigationBars["Sleep"].waitForExistence(timeout: 5))
    }

    /// "Daily goal" is a secondary toolbar action, so iOS may put it in the overflow ("More") menu.
    private func openGoalEditor() {
        let direct = app.buttons["Daily goal"]
        if !direct.waitForExistence(timeout: 2) {
            app.navigationBars["Today"].buttons["More"].tap()
        }
        XCTAssertTrue(direct.waitForExistence(timeout: 3))
        direct.tap()
        XCTAssertTrue(app.navigationBars["Daily goal"].waitForExistence(timeout: 5))
    }

    private func replaceText(in field: XCUIElement, with text: String) {
        field.tap()
        let current = field.value as? String ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count) + text)
    }

    /// A `LabeledContent` row is one accessibility element whose value holds the number, so match label or value.
    private func element(showing text: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)).firstMatch
    }

    private func tab(_ name: String) -> XCUIElement {
        app.tabBars.buttons[name]
    }

    /// The timer and its length live in UserDefaults, which seeding does not clear, so a previous run may have
    /// left it running or on another length.
    private func resetFocusDefaults() {
        tab("Focus").tap()
        if app.buttons["Reset"].waitForExistence(timeout: 2) { app.buttons["Reset"].tap() }
        let lengthMenu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Length:'")).firstMatch
        if lengthMenu.waitForExistence(timeout: 2), !lengthMenu.label.contains("25 / 5") {
            lengthMenu.tap()
            app.buttons["25 min focus, 5 min break"].tap()
        }
    }

    private func snapshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
