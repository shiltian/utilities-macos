import Foundation
import Testing
@testable import Utilities

@MainActor
final class AppSettingsTests {
    private let suiteName = "AppSettingsTests-\(UUID().uuidString)"
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suiteName))
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }

    private var llvmToolID: String { LLVMEncodingTool.descriptor.id }

    @Test func remembersInputUnlessTurnedOff() {
        let settings = AppSettings(defaults: defaults)
        #expect(settings.remembersInput)

        settings.remembersInput = false
        #expect(!AppSettings(defaults: defaults).remembersInput)
    }

    @Test func hidesRarelyNeededToolsAtFirst() {
        let settings = AppSettings(defaults: defaults)
        #expect(settings.visibleTools.map(\.id) == ["markdown-preview", "text-wrap", "normalize-text"])
    }

    @Test func remembersTheToolLayout() {
        let settings = AppSettings(defaults: defaults)
        settings.toolLayout.order = ["text-wrap"]
        settings.toolLayout.visibility["markdown-preview"] = false

        #expect(AppSettings(defaults: defaults).visibleTools.map(\.id) == ["text-wrap", "normalize-text"])
    }

    @Test func keepsExperimentalToolsShownForPeopleWhoTurnedThemOn() {
        defaults.set(true, forKey: "enableExperimentalFeatures")

        #expect(AppSettings(defaults: defaults).visibleTools.map(\.id).contains(llvmToolID))
        #expect(defaults.object(forKey: "enableExperimentalFeatures") == nil)
        #expect(AppSettings(defaults: defaults).visibleTools.map(\.id).contains(llvmToolID))
    }

    @Test func keepsExperimentalToolsHiddenForPeopleWhoTurnedThemOff() {
        defaults.set(false, forKey: "enableExperimentalFeatures")

        #expect(!AppSettings(defaults: defaults).visibleTools.map(\.id).contains(llvmToolID))
        #expect(defaults.object(forKey: "enableExperimentalFeatures") == nil)
    }
}
