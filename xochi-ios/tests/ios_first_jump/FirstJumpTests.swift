import XCTest
import UIKit
import Vision

@MainActor
final class FirstJumpTests: XCTestCase {
    func words(_ shot: XCUIScreenshot) throws -> [(String, CGVector)] {
        let source = shot.image
        let upright = UIGraphicsImageRenderer(size: source.size).image { _ in
            source.draw(in: CGRect(origin: .zero, size: source.size))
        }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US", "es-ES"]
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
        let end = Date().addingTimeInterval(40)
        var observed = ""
        repeat {
            let entries = try words(XCUIScreen.main.screenshot())
            observed = entries.map(\.0).joined(separator: " | ")
            let boat = entries.contains { text, at in
                text.replacingOccurrences(of: " ", with: "").contains("lafiesta") &&
                    (0.19...0.64).contains(at.dy) && (0.2...0.7).contains(at.dx)
            }
            if boat {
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
        let entries = try words(snapshot ?? XCUIScreen.main.screenshot())
        let regex = try NSRegularExpression(pattern: #"(\d{1,2})[.,](\d)\s*s?"#)
        for (text, at) in entries where at.dx < 0.3 && at.dy < 0.16 {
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
        attach("Jade Run waits for the player")
        let thumb = game.coordinate(withNormalizedOffset: CGVector(dx: 0.67, dy: 0.72))
        // One horizontal nudge, then hands off. The old approach splashed
        // and reset the race clock by the time this deck reaches the rider.
        thumb.press(forDuration: 0.03, thenDragTo: thumb.withOffset(CGVector(dx: 47, dy: 0)),
                    withVelocity: .fast, thenHoldForDuration: 0.40)
        Thread.sleep(forTimeInterval: 1.35)
        let crossing = XCUIScreen.main.screenshot()
        // Send the roof gesture while the boats are still approaching. OCR
        // runs after the input so its latency cannot change takeoff timing.
        Thread.sleep(forTimeInterval: 0.70)
        thumb.press(forDuration: 0.03, thenDragTo: thumb.withOffset(CGVector(dx: -26, dy: -54)),
                    withVelocity: .fast, thenHoldForDuration: 0.37)
        attach("Jade Run riding the moving boats after one sideways steer", snapshot: crossing)
        XCTAssertGreaterThanOrEqual(try XCTUnwrap(clockSeconds(from: crossing)), 1.7)
        let replay = try findCaption("race again")
        attach("Dahlias delivered and the fiesta still visible")
        game.coordinate(withNormalizedOffset: replay).tap()
        Thread.sleep(forTimeInterval: 0.4)
        let restarted = XCUIScreen.main.screenshot()
        XCTAssertGreaterThan(try XCTUnwrap(clockSeconds(from: restarted)), 0.0)
        attach("Race again starts the next run in one tap", snapshot: restarted)
    }

    func testFreshQuayJumpAndSteer() throws {
        continueAfterFailure = false
        let bundle = try XCTUnwrap(ProcessInfo.processInfo.environment["XOCHI_TEST_GAME_BUNDLE"])
        let game = XCUIApplication(bundleIdentifier: bundle)
        print("XOCHI_OS launching at", Date().timeIntervalSince1970)
        game.launch()
        try waitForStartingQuay()
        XCTAssertEqual(try clockSeconds(), 32.0)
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
        let steer = game.coordinate(withNormalizedOffset: CGVector(dx: 0.39, dy: 0.75))
        let forward = steer.withOffset(CGVector(dx: -12, dy: -48))
        print("XOCHI_OS one-thumb slow drag at", Date().timeIntervalSince1970)
        steer.press(forDuration: 0.05, thenDragTo: forward, withVelocity: XCUIGestureVelocity(rawValue: 110),
                    thenHoldForDuration: 1.35)
        let seconds = try XCTUnwrap(clockSeconds())
        XCTAssertGreaterThan(seconds, 0.0)
        XCTAssertLessThan(seconds, 32.0)
        _ = try findCaption("florist")
        attach("One steady drag boarded La Fiesta and picked up marigolds")
        print("XOCHI_OS clock after steer", seconds)
    }
}
