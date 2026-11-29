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

    func attach(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    func openingControls() throws -> CGVector {
        let end = Date().addingTimeInterval(40)
        var observed = ""
        repeat {
            let entries = try words(XCUIScreen.main.screenshot())
            observed = entries.map(\.0).joined(separator: " | ")
            let boat = entries.contains { text, at in
                text.replacingOccurrences(of: " ", with: "").contains("lafiesta") &&
                    (0.19...0.64).contains(at.dy) && (0.2...0.7).contains(at.dx)
            }
            if boat, let button = entries.first(where: { text, at in
                text == "salta" && at.dx > 0.75 && at.dy > 0.65
            }) {
                return button.1
            }
            Thread.sleep(forTimeInterval: 0.15)
        } while Date() < end
        throw NSError(domain: "XochiFirstJump", code: 1, userInfo: [NSLocalizedDescriptionKey:
            "Expected a named boat in the canal and the jump button, saw " + observed])
    }

    func clockSeconds() throws -> Double? {
        let entries = try words(XCUIScreen.main.screenshot())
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

    func testFreshQuayJumpAndSteer() throws {
        continueAfterFailure = false
        let bundle = try XCTUnwrap(ProcessInfo.processInfo.environment["XOCHI_TEST_GAME_BUNDLE"])
        let game = XCUIApplication(bundleIdentifier: bundle)
        print("XOCHI_OS launching at", Date().timeIntervalSince1970)
        game.launch()
        let jump = try openingControls()
        XCTAssertEqual(try clockSeconds(), 32.0)
        attach("Before native jump")
        let control = game.coordinate(withNormalizedOffset: jump)
        print("XOCHI_OS tap Salta at", Date().timeIntervalSince1970, "position", jump)
        control.tap()
        // The external video catches the whole arc during the XCTest tap and settling.
        Thread.sleep(forTimeInterval: 1.3)
        attach("Back on starting quay")
        XCTAssertEqual(try clockSeconds(), 32.0)
        let thumb = game.coordinate(withNormalizedOffset: CGVector(dx: 0.138, dy: 0.81))
        let forward = thumb.withOffset(CGVector(dx: -8, dy: -29))
        print("XOCHI_OS steer at", Date().timeIntervalSince1970)
        thumb.press(forDuration: 0.06, thenDragTo: forward, withVelocity: .fast, thenHoldForDuration: 0.40)
        let seconds = try XCTUnwrap(clockSeconds())
        XCTAssertGreaterThan(seconds, 0.0)
        XCTAssertLessThan(seconds, 32.0)
        attach("Steering started the timer")
        print("XOCHI_OS clock after steer", seconds)
    }
}
