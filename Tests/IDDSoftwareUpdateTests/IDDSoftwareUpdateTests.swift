//
//  idd-softwareupdateTests.swift
//  IDDFolderScan
//
//  Created by Klajd Deda on 01/05/23.
//  Copyright (C) 1997-2026 id-design, inc. All rights reserved.
//

import Foundation
import Testing
import Log4swift
import IDDSwift
import ComposableArchitecture
@testable import IDDSoftwareUpdate

struct IDDSoftwareUpdateTests {
    static var testConfig: FileLogConfig? {
        @Dependency(\.context) var context
        switch context {
        case .live:
            let logRootURL = URL.home.appendingPathComponent("Library/Logs/IDDSoftwareUpdate")
            return try? .init(logRootURL: logRootURL, appPrefix: "IDDSoftwareUpdate", appSuffix: "", daysToKeep: 30)
        case .preview:
            return nil
        case .test:
            let logRootURL = URL.home.appendingPathComponent("Library/Logs/IDDSoftwareUpdate")
            return try? .init(logRootURL: logRootURL, appPrefix: "IDDSoftwareUpdate", appSuffix: "", daysToKeep: 30)
        }
    }

    init() {
        // Log4swift.configureCompactSettings()
        var domain = UserDefaults.standard.volatileDomain(forName: "NSArgumentDomain")

        domain["Log4swift.compactTimeStamp"] = "true"
        domain["Log4swift.hideProcessID"] = "true"
        domain["Log4swift.hideFileName"] = "false"

        domain["Log4swift.hideSwiftTypeName"] = "false"
        domain["Log4swift.hideFunctionName"] = "false"

        UserDefaults.standard.setVolatileDomain(domain, forName: "NSArgumentDomain")

        Log4swift.configure(fileLogConfig: Self.testConfig)
    }

    /**
     Emulate failing to fetch update
     */
    @MainActor
    @Test()
    func testFailedToFetchUpdate() async throws {
        prepareDependencies {
            $0.softwareUpdateConfig = .liveValue
            $0.softwareUpdateConfig.websiteURL = { _ in
                return URL(string: "https://test.whatsizemac.com")!
            }
            $0.softwareUpdateConfig.jsonPrefix = {[
                "software/whatsize8/release/update.json"
            ]}
            $0.softwareUpdateClient = .liveValue
        }
        let state: SoftwareUpdate.State = {
            var state = SoftwareUpdate.State()

            state.settings = .defaultItem
            return state
        }()
        let store = TestStore(initialState: state) {
            SoftwareUpdate()
        }

        store.exhaustivity = .off

        Log4swift[Self.self].info("Starting")
        await store.send(.checkForUpdates)
        try? await Task.sleep(nanoseconds: .nanoseconds(milliseconds: 1250))

        let expectedUpdate = UpdateInfo(
            buildNumber: 8240,
            datePublished: "2025-10-11 23:57:50 +0000".date(withFormat: "yyyy-MM-dd HH:mm:ss Z"),
            downloadByteCount: 19774639,
            downloadSHA256: "C72C312AC3DB237E-15D4594A7E-E2473B9470A9-6B0E81E76F57-302D9439E88898",
            downloadURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize8/whatsize_8.2.4.pkg"),
            releaseNotesURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize8/release/notes.html"),
            shortVersion: "8.2.4",
            requiredOSVersion: .currentOS,
            upgradeStringURL: "",
            signature: "5QB44zviZ8TdNr5xQTSORLl8gKXpgIZy39oQJp2RZnWYxegzLrVxrtA6gbI7PZ3NM13D1taGxv6jW0UMDlNqmQGnuPjnGIXnLpDheFsEYUSA49spoDiHuyW5O0Gj0zijtdjdJVoqbQhCqnHbpGLNC+2IARkl3IWGfJpvdMMPTSxadTYIZSV1DEgjXrJ/1oHIfcKBqKkX2w6JldnkmbaHG6Cg1jTA6ckwuLfH1/8FAu3mCxuDLcAu/iYfs8ii4ag1O0mXGWHyurtKFg1MFhr7/PYReDtK2BLQGk4ClGCaIfHvcWj9Jhn9QFaPIbGvqH+IeGAgKCLF/qZHv2jKoZfksS+AmMPjbF+2VUE4BmU2DgTSv8mp+oTixgsXclGdQgF2qXM5PNfWl46jmcWOJw+oPojJOIvumfyy8R6S7V5pVIN7LPO4i7scRyy/8jMNgVi3YR9BWXYx+CrpdFOYaPt2LIzUbvne+NaCm/U4Z/7lFAB1K8VpXcFM6hW4b8JIRkv3wfnMTyhoyDplpqzhfy7zehpsBfWNmYfjEq3Js2i5wBVTxlWYG/15HR0S97ipJfuPLF/2SXCup+/lAa9vyvfStKXU4Jw9CFdXOmCRbg=="
        )

        await store.receive(.checkForUpdatesDidEnd(expectedUpdate, isBackground: false)) { newState in
            newState.installStep = .uptoDate
        }
        Log4swift[Self.self].info("Completed")
    }

    /**
     Test checking for updates
     */
    @MainActor
    @Test()
    func testCheckForUpdates() async throws {
        await withDependencies {
            $0.softwareUpdateConfig = .liveValue
            $0.softwareUpdateConfig.websiteURL = { useTestServer in
                URL(string: useTestServer ? "https://test.whatsizemac.com" : "https://www.whatsizemac.com")!
            }
            $0.softwareUpdateConfig.jsonPrefix = {[
                "software/whatsize8/release/update.json",
                "software/whatsize9/release/update.json"
            ]}
            $0.softwareUpdateClient = .liveValue
        } operation: {
            let useTestServer = true
            let expectedUpdate = UpdateInfo(
                buildNumber: 9010,
                datePublished: "2026-12-02 16:22:20 +0000".date(withFormat: "yyyy-MM-dd HH:mm:ss Z"),
                downloadByteCount: 33189361,
                downloadSHA256: "CC7EB3925D24F4FA-979E0D0E69-623688A8C25E-BF6AB1F47731-13605773C1BA2F",
                downloadURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize9/whatsize_9.0.1.pkg"),
                releaseNotesURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize9/release/notes.html"),
                shortVersion: "9.0.1",
                requiredOSVersion: .macOS14,
                upgradeStringURL: "https://www.whatsizemac.com/software/whatsize9_upgrade",
                signature: "Dw12rdtEIWj2RfNOnWINSi5ZSjpHmOgqjQl7hMv2fgVnLtOb8MzqkzdcMnFaabLG992qMoPGy3KRsILnNBnNb1fKdlE34z+TeTDejhaJiH8WjXDMuFE+IQstx0RbLPi8/5eQck4D4BiuyUAWRaaK+C1VzgziSw7f/VRMyPu40R9B3T/UuOktHLB+ProvZ+lmofZefEa0lYFppsaZpSFwHvr9N85MjuofmDWvVa0QzvLfWX9wC+lu8jIekzSDRoQpwcXqK1s5gPDp1ItE9ssUeYXmE6gkTt/bcR1y/05rpITHAudcMEye14rkSw7t9ZtkgNn8ZZqxeMZd737vpa2MwGmbSzDr9mrpxNccyFigwsoxJCB9N88nOHImTrbSAsn4pTG+V5iUAEvtUjSyeQnkzuMR+g3gqjXIYJXsHnIi6tDVxCTjaTUZ79gsar4otx4G61iFAxqZCjfvHF7Kdvus+YmoUKw1e+AJxl6GD+83mtNWGCfY5EiLYrhwrlmuYmviw3t73UbJ1Nyx7s2BBOiyxecKZdZ1cyZnnb7DKeqcuyWJ65DFkNygKN79lSgJ4hCGb6iKSkE3FMUjLmaDF3AFjwCJ13bDs4dPGgwL1A+qoStjjCRxZRgj8L3yuMXn3gVZ9nUZIrlfPjA5pqcm6Ee/WLO+WHErgnsvvy+FfPRruLNkqT4pfYnRN/qUNj9/8x8uLYjMAVAgNM3rJTSP7HphUUmDf8LJ4IAQXPEjU0lLfcdIDtUBWErIbKgK6nf5",
            )

            @Dependency(\.softwareUpdateClient) var softwareUpdateClient
            let updates = await softwareUpdateClient.checkForUpdates(useTestServer)
            guard let update = updates.first
            else {
                Issue.record("Expected a valid update, got none ...")
                return
            }

            // Log4swift[Self.self].info("update: '\(update)'")
            #expect(update == expectedUpdate)
            #expect(expectedUpdate.supportsTheCurrentOS)
            Log4swift[Self.self].info("Completed")
        }
    }

    /**
     Test fetching an update
     */
    @MainActor
    @Test()
    func testDownloadUpdate() async throws {
        try await withDependencies {
            $0.softwareUpdateConfig = .liveValue
            $0.softwareUpdateConfig.websiteURL = { useTestServer in
                URL(string: useTestServer ? "https://test.whatsizemac.com" : "https://www.whatsizemac.com")!
            }
            $0.softwareUpdateConfig.jsonPrefix = {[
                "software/whatsize8/release/update.json",
                "software/whatsize9/release/update.json"
            ]}
            $0.softwareUpdateClient = .liveValue
        } operation: {
            let useTestServer = true
            let expectedUpdate1 = UpdateInfo(
                buildNumber: 9010,
                datePublished: "2026-12-02 16:22:20 +0000".date(withFormat: "yyyy-MM-dd HH:mm:ss Z"),
                downloadByteCount: 33189361,
                downloadSHA256: "CC7EB3925D24F4FA-979E0D0E69-623688A8C25E-BF6AB1F47731-13605773C1BA2F",
                downloadURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize9/whatsize_9.0.1.pkg"),
                releaseNotesURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize9/release/notes.html"),
                shortVersion: "9.0.1",
                requiredOSVersion: .macOS11,
                upgradeStringURL: "",
                signature: "Dw12rdtEIWj2RfNOnWINSi5ZSjpHmOgqjQl7hMv2fgVnLtOb8MzqkzdcMnFaabLG992qMoPGy3KRsILnNBnNb1fKdlE34z+TeTDejhaJiH8WjXDMuFE+IQstx0RbLPi8/5eQck4D4BiuyUAWRaaK+C1VzgziSw7f/VRMyPu40R9B3T/UuOktHLB+ProvZ+lmofZefEa0lYFppsaZpSFwHvr9N85MjuofmDWvVa0QzvLfWX9wC+lu8jIekzSDRoQpwcXqK1s5gPDp1ItE9ssUeYXmE6gkTt/bcR1y/05rpITHAudcMEye14rkSw7t9ZtkgNn8ZZqxeMZd737vpa2MwGmbSzDr9mrpxNccyFigwsoxJCB9N88nOHImTrbSAsn4pTG+V5iUAEvtUjSyeQnkzuMR+g3gqjXIYJXsHnIi6tDVxCTjaTUZ79gsar4otx4G61iFAxqZCjfvHF7Kdvus+YmoUKw1e+AJxl6GD+83mtNWGCfY5EiLYrhwrlmuYmviw3t73UbJ1Nyx7s2BBOiyxecKZdZ1cyZnnb7DKeqcuyWJ65DFkNygKN79lSgJ4hCGb6iKSkE3FMUjLmaDF3AFjwCJ13bDs4dPGgwL1A+qoStjjCRxZRgj8L3yuMXn3gVZ9nUZIrlfPjA5pqcm6Ee/WLO+WHErgnsvvy+FfPRruLNkqT4pfYnRN/qUNj9/8x8uLYjMAVAgNM3rJTSP7HphUUmDf8LJ4IAQXPEjU0lLfcdIDtUBWErIbKgK6nf5",
            )

            let expectedUpdate2 = UpdateInfo(
                buildNumber: 8310,
                datePublished: "2026-11-30 00:46:31 +0000".date(withFormat: "yyyy-MM-dd HH:mm:ss Z"),
                downloadByteCount: 33156087,
                downloadSHA256: "96777620736A4215-CE14F761D3-4A970D6B44FF-38879D47EB5B-23938D27F68546",
                downloadURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize8/whatsize_8.3.1.pkg"),
                releaseNotesURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize8/release/notes.html"),
                shortVersion: "8.3.1",
                requiredOSVersion: .macOS11,
                upgradeStringURL: "",
                signature: "KKgJUl5R9ghMkomKA2kMgTXMrO6RhBXnKmgRgt4qryjvmOtP1h2YSOF9Ow/xZMMU+lQIoh7PUvQwLGTYWtl6fCraddeUZMS0UnClE4obVxkpY4TXfWwTC8HVgn1Me9yYCDMSlEMN34M9ejZ2jdVo09A44HD8XxPcQLCIfL6A39PQ878A9b1TcQ9FJUKhMwv2MdXyloP4noKVRcLUqDdELpDycw/hx/omztTcGxqKYYZbvmAUaf3zOyc0puW8OZzPdvUCr7vJ9L38ABF6R8m1qpvaJ9kS3iUBaYbySkFBGEcQATo87EXMEAce9Lk7BA9w4HfrV27juLNqFRpkqioiIVSiuWylQczK9+dODLdyM2F9/4pJXteqWpHYOO74FMsGCKU4RhaHMNTUXcC9pw28Os78MI1FnKtlPw553lDtL1lWrFTOArcKk/qVdemQXgsd+4sdvwBWbsEzzEw7GWqjM6LqIbEA13LHnbnoLkFkss8f//GTBacvnbqY0fqadV/bE8CEcLZ29C+ZDNSHzj1rcxx1hfoSSs8kk9Zg71iLWbiqjBE8wINqvxkWVbZ79diz530IaOC1Q1scTjg6ygG1XLtWFepyiaYwV86YUQ==",
            )

            @Dependency(\.softwareUpdateClient) var softwareUpdateClient
            for await byteCount in try softwareUpdateClient.downloadUpdate(update: expectedUpdate1) {
                Log4swift[Self.self].info("downloaded: '\(byteCount.decimalFormatted) bytes'")
            }
            Log4swift[Self.self].info("Completed")
        }
    }





    //    /**
    //     Emulate obtaining an update item that is older or equal to the version we have.
    //     */
    //    @MainActor
    //    func test_uptoDate() async {
    //        let expectedUpdate = UpdateInfo(
    //            buildNumber: 8100,
    //            datePublished: Date().date(shiftedByDays: -1),
    //            downloadByteCount: 19582879,
    //            downloadSHA256: "",
    //            downloadURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize8/whatsize_8.1.0.pkg"),
    //            releaseNotesURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize8/release/notes.html"),
    //            shortVersion: "8.1.0",
    //            signature: ""
    //        )
    //
    //        let store = TestStore(initialState: state) {
    //            SoftwareUpdate()
    //        } withDependencies: {
    //            $0.continuousClock = clock
    //            $0.softwareUpdateConfig.websiteURL = { _ in
    //                URL(string: "https://test.whatsizemac.com")!
    //            }
    //            $0.softwareUpdateClient.appBuildNumber = { _ in
    //                8930
    //            }
    //            $0.softwareUpdateClient.appShortVersion = {
    //                "8.1.3"
    //            }
    //            $0.softwareUpdateClient.checkForUpdates = {
    //                expectedUpdate
    //            }
    //        }
    //
    //        store.exhaustivity = .off
    //
    //        Log4swift[Self.self].info("Starting")
    //        await store.send(.checkForUpdates)
    //        await clock.advance()
    //        await store.receive(.checkForUpdatesDidEnd(expectedUpdate, isBackground: false)) { newState in
    //            newState.installStep = .uptoDate
    //        }
    //        Log4swift[Self.self].info("Completed")
    //    }
    //
    //    /**
    //     Emulate obtaining an update item that is more recent to the version we have.
    //     */
    //    @MainActor
    //    func test_displayNewVersion() async {
    //        @Dependency(\.softwareUpdateClient) var software
    //        let expectedUpdate = UpdateInfo(
    //            buildNumber: 8130,
    //            datePublished: Date().date(shiftedByDays: -1),
    //            downloadByteCount: 19582879,
    //            downloadSHA256: "",
    //            downloadURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize8/whatsize_8.1.3.pkg"),
    //            releaseNotesURL: URL(string: "https://test.whatsizemac.com")!.appendingPathComponent("software/whatsize8/release/notes.html"),
    //            shortVersion: "8.1.3",
    //            signature: "")
    //
    //        let store = TestStore(initialState: state) {
    //            SoftwareUpdate()
    //        } withDependencies: {
    //            $0.continuousClock = clock
    //            $0.softwareUpdateClient.websiteURL = { _ in
    //                URL(string: "https://test.whatsizemac.com")!
    //            }
    //            $0.softwareUpdateClient.appBuildNumber = { _ in
    //                8120
    //            }
    //            $0.softwareUpdateClient.appShortVersion = {
    //                "8.1.2"
    //            }
    //            $0.softwareUpdateClient.checkForUpdates = {
    //                expectedUpdate
    //            }
    //        }
    //
    //        store.exhaustivity = .off
    //
    //        Log4swift[Self.self].info("Starting")
    //        await store.send(.checkForUpdates)
    //        await clock.advance(by: .seconds(2))
    //        await store.receive(.checkForUpdatesDidEnd(expectedUpdate, isBackground: false)) { newState in
    //            newState.installStep = .displayNewVersion
    //        }
    //        Log4swift[Self.self].info("Completed")
    //    }
    //
    //    /**
    //     This will fetch the latest update live and compare it with what we said we have locally
    //     */
    //    @MainActor
    //    func test_displayNewVersionLive() async {
    //        let store = TestStore(initialState: state) {
    //            SoftwareUpdate()
    //        } withDependencies: {
    //            $0.continuousClock = clock
    //            $0.softwareUpdateClient.websiteURL = { _ in
    //                URL(string: "https://test.whatsizemac.com")!
    //            }
    //            $0.softwareUpdateClient.appBuildNumber = { _ in
    //                8120
    //            }
    //            $0.softwareUpdateClient.appShortVersion = {
    //                "8.1.2"
    //            }
    //            $0.softwareUpdateClient.checkForUpdates = SoftwareUpdateClient.liveValue.checkForUpdates
    //        }
    //
    //        store.exhaustivity = .off
    //
    //        Log4swift[Self.self].info("Starting")
    //        await store.send(.checkForUpdates)
    //        await clock.advance(by: .seconds(5))
    //        await store.receive({ action in
    //            if case let .checkForUpdatesDidEnd(update, isBackground) = action {
    //                Log4swift[Self.self].info("update: '\(update)' isBackground: '\(isBackground)'")
    //                return true
    //            }
    //            return false
    //        }) { newState in
    //            @Dependency(\.softwareUpdateClient) var softwareUpdateClient
    //
    //            /**
    //             The new version of the update is in the newState.update.shortVersion
    //             */
    //            Log4swift[Self.self].info("    appShortVersion: '\(softwareUpdateClient.appShortVersion())'")
    //            Log4swift[Self.self].info("update.shortVersion: '\(newState.update.shortVersion)'")
    //
    //            newState.installStep = .displayNewVersion
    //        }
    //        Log4swift[Self.self].info("Completed")
    //    }
}
