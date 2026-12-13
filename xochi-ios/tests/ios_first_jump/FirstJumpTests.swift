import XCTest
import UIKit
import Vision

@MainActor
final class FirstJumpTests: XCTestCase {
    func words(_ shot: XCUIScreenshot, clockOnly: Bool = false) throws -> [(String, CGVector)] {
        let source = shot.image
        let upright = UIGraphicsImageRenderer(size: source.size).image { _ in
            source.draw(in: CGRect(origin: .zero, size: source.size))
        }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US", "es-ES"]
        if clockOnly {
            // Avoid recognizing the entire painted canal in a timed jump window.
            request.regionOfInterest = CGRect(x: 0, y: 0.83, width: 0.22, height: 0.17)
            request.usesLanguageCorrection = false
        }
        guard let cg = upright.cgImage else { return [] }
        try VNImageRequestHandler(cgImage: cg).perform([request])
        return (request.results ?? []).compactMap { candidate in
            guard let text = candidate.topCandidates(1).first?.string.lowercased() else { return nil }
            let box = candidate.boundingBox
            return (text, CGVector(dx: box.midX, dy: 1 - box.midY))
        }
    }

    func attach(_ name: String, snapshot: XCUIScreenshot? = nil) {
        let image = XCTAttachment(screenshot: snapshot ?? XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    func waitForStartingQuay() throws {
        // The simulator may be compiling shaders on the first install.
        // Log the actual wait separately from the functional-test timeout.
        let start = Date()
        let end = start.addingTimeInterval(120)
        var observed = ""
        repeat {
            let entries = try words(XCUIScreen.main.screenshot())
            observed = entries.map(\.0).joined(separator: " | ")
            let boat = entries.contains { text, at in
                text.replacingOccurrences(of: " ", with: "").contains("lafiesta") &&
                    (0.19...0.64).contains(at.dy) && (0.2...0.7).contains(at.dx)
            }
            if boat {
                print("XOCHI_OS opening visible after launch returned", Date().timeIntervalSince(start))
                XCTAssertFalse(entries.contains { text, at in
                    text == "salta" && at.dx > 0.75 && at.dy > 0.65
                }, "A fresh install should open in one-hand mode")
                return
            }
            Thread.sleep(forTimeInterval: 0.15)
        } while Date() < end
        throw NSError(domain: "XochiFirstJump", code: 1, userInfo: [NSLocalizedDescriptionKey:
            "Expected La Fiesta's nameboard in the canal, saw " + observed])
    }

    func clockSeconds(from snapshot: XCUIScreenshot? = nil) throws -> Double? {
        let entries = try words(snapshot ?? XCUIScreen.main.screenshot(), clockOnly: true)
        let regex = try NSRegularExpression(pattern: #"(\d{1,2})[.,](\d)\s*s?"#)
        for (text, _) in entries {
            let normalized = text.replacingOccurrences(of: ",", with: ".")
            let ns = normalized as NSString
            if let m = regex.firstMatch(in: normalized, range: NSRange(location: 0, length: ns.length)) {
                return Double(ns.substring(with: m.range(at: 1)) + "." + ns.substring(with: m.range(at: 2)))
            }
        }
        return nil
    }

    func findCaption(_ text: String) throws -> CGVector {
        let deadline = Date().addingTimeInterval(35)
        var seen = ""
        repeat {
            let entries = try words(XCUIScreen.main.screenshot())
            if let match = entries.first(where: { $0.0.contains(text) }) { return match.1 }
            seen = entries.map(\.0).joined(separator: " | ")
            Thread.sleep(forTimeInterval: 0.15)
        } while Date() < deadline
        throw NSError(domain: "XochiJadeRun", code: 1, userInfo: [NSLocalizedDescriptionKey:
            "Expected " + text + ", saw " + seen])
    }

    func testJadeRunFromStagePicker() throws {
        continueAfterFailure = false
        let bundle = try XCTUnwrap(ProcessInfo.processInfo.environment["XOCHI_TEST_GAME_BUNDLE"])
        let game = XCUIApplication(bundleIdentifier: bundle)
        game.launch()
        try waitForStartingQuay()
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.895, dy: 0.08)).tap()
        game.coordinate(withNormalizedOffset: try findCaption("canal stages")).tap()
        game.coordinate(withNormalizedOffset: try findCaption("jade run")).tap()
        _ = try findCaption("amor")
        XCTAssertEqual(try clockSeconds(), 0.0)
        let camera = game.coordinate(withNormalizedOffset: try findCaption("side view"))
        camera.tap()
        _ = try findCaption("canal view")
        XCTAssertEqual(try clockSeconds(), 0.0, "Choosing a view keeps the florist clock at zero")
        attach("Jade Run side view before launch")
        let thumb = game.coordinate(withNormalizedOffset: CGVector(dx: 0.67, dy: 0.72))
        let launch = ProcessInfo.processInfo.systemUptime
        func atLaunchTime(_ seconds: Double) {
            let remaining = launch + seconds - ProcessInfo.processInfo.systemUptime
            if remaining > 0 { Thread.sleep(forTimeInterval: remaining) }
        }
        // In the side view a single thumb starts Jade Run. Xochi lines up the
        // nearby decks herself. Every jump below uses the same straight upward flick.
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.36)).tap()
        atLaunchTime(2.98)
        thumb.press(forDuration: 0.03, thenDragTo: thumb.withOffset(CGVector(dx: 0, dy: -54)),
                    withVelocity: .fast, thenHoldForDuration: 0)
        atLaunchTime(5.75)
        let carrying = XCUIScreen.main.screenshot()
        // Cross La Palma, Lucero and Nube, then clear the water after Azucena.
        // Dispatch relative to the starting tap. Full-frame Vision recognition
        // can take several seconds on a busy simulator, so read the saved
        // screenshot only after the last landing.
        for cue in [9.74, 14.74, 18.62, 23.45] {
            atLaunchTime(cue)
            thumb.press(forDuration: 0.03, thenDragTo: thumb.withOffset(CGVector(dx: 0, dy: -56)),
                        withVelocity: .fast, thenHoldForDuration: 0)
        }
        // Let this jump land. XCTest's wait-for-idle after a flick can last
        // long enough for a second command to start a new jump at the basket.
        let replay = try findCaption("race again")
        attach("Dahlias delivered and the fiesta still visible")
        let carryingWords = try words(carrying).map(\.0)
        XCTAssertTrue(carryingWords.contains { $0.contains("carry the dahlias") })
        XCTAssertTrue(carryingWords.contains { $0.contains("canal view") }, "The flower pickup survived the side view")
        attach("Dahlias carried through Mercado in side view", snapshot: carrying)
        game.coordinate(withNormalizedOffset: replay).tap()
        Thread.sleep(forTimeInterval: 0.4)
        let restarted = XCUIScreen.main.screenshot()
        XCTAssertGreaterThan(try XCTUnwrap(clockSeconds(from: restarted)), 0.0)
        attach("Race again starts the next run in one tap", snapshot: restarted)
    }

    func testTrenzaAutoRunFromStagePicker() throws {
        continueAfterFailure = false
        let bundle = try XCTUnwrap(ProcessInfo.processInfo.environment["XOCHI_TEST_GAME_BUNDLE"])
        let game = XCUIApplication(bundleIdentifier: bundle)
        game.launch()
        try waitForStartingQuay()
        func openTrenza() throws {
            game.coordinate(withNormalizedOffset: CGVector(dx: 0.895, dy: 0.08)).tap()
            game.coordinate(withNormalizedOffset: try findCaption("canal stages")).tap()
            game.coordinate(withNormalizedOffset: try findCaption("trenza")).tap()
            // Trenza's La Fiesta has no bow sign. Wait for the live HUD.
            _ = try findCaption("side view")
            XCTAssertEqual(try clockSeconds(), 36.0)
        }

        let auto = game.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.36))
        let thumb = game.coordinate(withNormalizedOffset: CGVector(dx: 0.67, dy: 0.72))
        // On a cold simulator XCTest can wait for the first boarding frame
        // to settle for longer than the whole jump window. Warm it once,
        // then reopen the route on a fresh clock for the timed run.
        try openTrenza()
        auto.tap()
        _ = try findCaption("florist")
        attach("Trenza first boarding")
        try openTrenza()
        attach("Trenza opening quay")

        // Auto starts on release. XCTest waits for idle after that tap,
        // so allow for that delay before issuing the first touch-down.
        auto.tap()
        let start = ProcessInfo.processInfo.systemUptime - 0.40
        func waitUntil(_ cue: Double) {
            let remaining = start + cue - ProcessInfo.processInfo.systemUptime
            if remaining > 0 { Thread.sleep(forTimeInterval: remaining) }
        }
        // Jump from La Fiesta, the florist, El Sol and Amor. Give the bridge
        // one extra beat, then jump across Luna and Cielo to the mariachis.
        // The simulator video records each landing without delaying taps.
        for cue in [1.37, 2.30, 3.23, 4.17, 5.57, 6.50, 7.43] {
            waitUntil(cue)
            thumb.tap()
        }
        waitUntil(8.75)
        attach("Trenza after seven taps")
        // The last footfall and the results card can be in adjacent frames.
        _ = try findCaption("both bouquets delivered")
        attach("Trenza both bouquets delivered")
        XCTAssertEqual(game.state, .runningForeground)
    }

    func testHighWaterFromStagePicker() throws {
        continueAfterFailure = false
        let bundle = try XCTUnwrap(ProcessInfo.processInfo.environment["XOCHI_TEST_GAME_BUNDLE"])
        let game = XCUIApplication(bundleIdentifier: bundle)
        game.launch()
        try waitForStartingQuay()
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.895, dy: 0.08)).tap()
        game.coordinate(withNormalizedOffset: try findCaption("canal stages")).tap()
        game.coordinate(withNormalizedOffset: try findCaption("high water")).tap()
        _ = try findCaption("amor")
        _ = try findCaption("canal view")
        XCTAssertEqual(try clockSeconds(), 0.0)
        attach("High Water opens in side view")

        let thumb = game.coordinate(withNormalizedOffset: CGVector(dx: 0.67, dy: 0.72))
        let end = thumb.withOffset(CGVector(dx: 0, dy: -56))
        let auto = game.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.36))
        let launch = ProcessInfo.processInfo.systemUptime
        auto.tap()
        // One flick for Amor and Lucero. Flick again near the apex off La Palma,
        // the chinampa, Nube and Azucena. Keep Vision out of those short windows.
        for cue in [3.34, 9.48, 10.13, 12.22, 12.87, 14.82, 18.60, 19.25, 22.70, 23.35] {
            let remaining = launch + cue - ProcessInfo.processInfo.systemUptime
            if remaining > 0 { Thread.sleep(forTimeInterval: remaining) }
            thumb.press(forDuration: 0.01, thenDragTo: end,
                        withVelocity: XCUIGestureVelocity(rawValue: 1500), thenHoldForDuration: 0)
        }
        _ = try findCaption("high water cleared")
        attach("High Water delivery and finish time")
    }

    func testAscentFromStagePicker() throws {
        continueAfterFailure = false
        let bundle = try XCTUnwrap(ProcessInfo.processInfo.environment["XOCHI_TEST_GAME_BUNDLE"])
        let game = XCUIApplication(bundleIdentifier: bundle)
        game.launch()
        try waitForStartingQuay()
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.895, dy: 0.08)).tap()
        game.coordinate(withNormalizedOffset: try findCaption("canal stages")).tap()
        let ascent = try findCaption("sube")
        attach("Ascent in Canal stages")
        game.coordinate(withNormalizedOffset: ascent).tap()
        _ = try findCaption("tap to jump")
        attach("Ascent before takeoff")

        // Release after one tap. Save the jump before running Vision again.
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.67, dy: 0.72)).tap()
        let jump = XCUIScreen.main.screenshot()
        Thread.sleep(forTimeInterval: 1.0)
        attach("Ascent after release")
        attach("Ascent first jump", snapshot: jump)
        XCTAssertEqual(game.state, .runningForeground)
        XCTAssertFalse(try words(jump).contains { $0.0.contains("sube") },
                       "The starting title should disappear on takeoff")
    }

    func testAscentFlyingFoeFromStagePicker() throws {
        continueAfterFailure = false
        let bundle = try XCTUnwrap(ProcessInfo.processInfo.environment["XOCHI_TEST_GAME_BUNDLE"])
        let game = XCUIApplication(bundleIdentifier: bundle)
        game.launch()
        try waitForStartingQuay()
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.895, dy: 0.08)).tap()
        game.coordinate(withNormalizedOffset: try findCaption("canal stages")).tap()
        game.coordinate(withNormalizedOffset: try findCaption("sube")).tap()
        _ = try findCaption("tap to jump")

        let thumb = game.coordinate(withNormalizedOffset: CGVector(dx: 0.67, dy: 0.72))
        // XCTest's first tap can take longer to dispatch. Measure these rests
        // from each completed tap so the next touch doesn't spend an air jump.
        for _ in 0..<2 {
            thumb.tap()
            Thread.sleep(forTimeInterval: 0.80)
        }
        let takeoff = ProcessInfo.processInfo.systemUptime
        func waitUntil(_ time: Double) {
            let remaining = takeoff + time - ProcessInfo.processInfo.systemUptime
            if remaining > 0 { Thread.sleep(forTimeInterval: remaining) }
        }
        // Kick in midair on the first tall gap. Defer Vision until the landing.
        thumb.tap()
        waitUntil(0.50)
        thumb.tap()
        let approach = XCUIScreen.main.screenshot()
        // Foot contact can precede the HUD update by a frame. Preserve the
        // brief warning before the crow dives, then run Vision on those frames.
        var frames: [XCUIScreenshot] = []
        waitUntil(1.65)
        repeat {
            frames.append(XCUIScreen.main.screenshot())
            Thread.sleep(forTimeInterval: 0.15)
        } while ProcessInfo.processInfo.systemUptime < takeoff + 3.45
        attach("Ascent double jump", snapshot: approach)
        XCTAssertEqual(game.state, .runningForeground)
        var observations: [String] = []
        let warning = try frames.first { frame in
            let labels = try words(frame)
            observations.append(labels.map(\.0).joined(separator: " | "))
            let hud = labels.filter { $0.1.dy < 0.2 }.map(\.0).joined()
            return hud.replacingOccurrences(of: " ", with: "").contains("3/18")
                && labels.contains { $0.0.contains("crowquistador") }
        }
        let landing = try XCTUnwrap(warning, "Expected 3/18 with Crowquistador, saw \(observations)")
        attach("Ascent flying foe on the third landing", snapshot: landing)

        // Let the flood catch Xochi, then check she can jump again from the start.
        _ = try findCaption("sube")
        attach("Ascent ready after the first miss")
        thumb.tap()
        let retry = XCUIScreen.main.screenshot()
        attach("Ascent retry after the flood", snapshot: retry)
        XCTAssertFalse(try words(retry).contains { $0.0.contains("sube") })
    }

    func testFreshQuayJumpAndSteer() throws {
        continueAfterFailure = false
        let bundle = try XCTUnwrap(ProcessInfo.processInfo.environment["XOCHI_TEST_GAME_BUNDLE"])
        let game = XCUIApplication(bundleIdentifier: bundle)
        print("XOCHI_OS launching at", Date().timeIntervalSince1970)
        game.launch()
        try waitForStartingQuay()
        XCTAssertEqual(try clockSeconds(), 32.0)
        let camera = game.coordinate(withNormalizedOffset: try findCaption("side view"))
        // Let the first down and up span separate frames on a cold simulator.
        camera.press(forDuration: 0.12)
        _ = try findCaption("canal view")
        XCTAssertEqual(try clockSeconds(), 32.0, "Changing the view must leave the waiting delivery alone")
        attach("Flower Run side view at the quay")
        camera.tap()
        _ = try findCaption("side view")
        attach("Before native jump")
        let thumb = game.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.68))
        print("XOCHI_OS open-water upward flick at", Date().timeIntervalSince1970)
        thumb.press(forDuration: 0.035, thenDragTo: thumb.withOffset(CGVector(dx: 0, dy: -65)),
                    withVelocity: .fast, thenHoldForDuration: 0)
        // The video captures the full jump and landing independently of the input driver.
        Thread.sleep(forTimeInterval: 1.3)
        attach("Back on starting quay")

        // Begin the steering check at rest even if the flick carried Xochi over the line.
        game.terminate()
        game.launch()
        try waitForStartingQuay()
        XCTAssertEqual(try clockSeconds(), 32.0)
        let relaunchedCamera = game.coordinate(withNormalizedOffset: try findCaption("side view"))
        relaunchedCamera.press(forDuration: 0.12)
        _ = try findCaption("canal view")
        let steer = game.coordinate(withNormalizedOffset: CGVector(dx: 0.39, dy: 0.75))
        let forward = steer.withOffset(CGVector(dx: 52, dy: 0))
        print("XOCHI_OS one-thumb slow drag at", Date().timeIntervalSince1970)
        steer.press(forDuration: 0.05, thenDragTo: forward, withVelocity: XCUIGestureVelocity(rawValue: 110),
                    thenHoldForDuration: 1.35)
        let seconds = try XCTUnwrap(clockSeconds())
        XCTAssertGreaterThan(seconds, 0.0)
        XCTAssertLessThan(seconds, 32.0)
        _ = try findCaption("florist")
        attach("Near row boarding and marigold pickup")
        relaunchedCamera.tap()
        _ = try findCaption("side view")
        _ = try findCaption("florist")
        print("XOCHI_OS clock after steer", seconds)
    }

    // The running switch is marigold. A manual switch is dark green.
    // Average its face near the label to ignore antialiasing and the knob.
    func switchIsGold(_ shot: XCUIScreenshot, _ at: CGVector) throws -> Bool {
        let image = shot.image
        let size = image.size
        let imageUp = UIGraphicsImageRenderer(size: size).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        let source = try XCTUnwrap(imageUp.cgImage)
        let w = CGFloat(source.width), h = CGFloat(source.height)
        let band = CGRect(x: (at.dx - 0.014) * w, y: (at.dy - 0.025) * h,
                          width: w * 0.028, height: h * 0.05)
        let patch = try XCTUnwrap(source.cropping(to: band))
        let ctx = try XCTUnwrap(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8,
            bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.interpolationQuality = .high
        ctx.draw(patch, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let pixel = try XCTUnwrap(ctx.data).assumingMemoryBound(to: UInt8.self)
        return Int(pixel[0]) - Int(pixel[2]) > 45
    }

    func testOneTapBoardAndDeactivate() throws {
        continueAfterFailure = false
        let bundle = try XCTUnwrap(ProcessInfo.processInfo.environment["XOCHI_TEST_GAME_BUNDLE"])
        let game = XCUIApplication(bundleIdentifier: bundle)
        game.launch()
        try waitForStartingQuay()
        attach("One tap to start auto-run")
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: 0.36)).tap()
        _ = try findCaption("florist")
        // Let the first unattended water crossing finish. At the quay
        // Auto should be off, with time still running and flowers on the sash.
        Thread.sleep(forTimeInterval: 3.0)
        let recovered = XCUIScreen.main.screenshot()
        attach("First bouquet without a steering touch", snapshot: recovered)
        let label = try XCTUnwrap(try words(recovered).first { $0.0.contains("auto") && $0.1.dy < 0.2 })
        let toggle = game.coordinate(withNormalizedOffset: label.1)
        toggle.tap()
        let active = XCUIScreen.main.screenshot()
        toggle.tap()
        let manual = XCUIScreen.main.screenshot()
        attach("Auto-run restored after the splash", snapshot: active)
        attach("Back to manual movement on the same clock", snapshot: manual)
        XCTAssertFalse(try switchIsGold(recovered, label.1))
        XCTAssertTrue(try switchIsGold(active, label.1))
        XCTAssertFalse(try switchIsGold(manual, label.1))
        let remaining = try XCTUnwrap(clockSeconds(from: manual))
        XCTAssertGreaterThan(remaining, 0.0)
        XCTAssertLessThan(remaining, try XCTUnwrap(clockSeconds(from: active)))
        XCTAssertTrue(try words(manual).contains { $0.0.contains("florist") || $0.0.contains("basket") })
    }
}
