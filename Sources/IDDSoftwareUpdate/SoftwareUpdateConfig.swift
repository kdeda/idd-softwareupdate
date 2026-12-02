//
//  SoftwareUpdateConfig.swift
//  idd-softwareupdate
//
//  Created by Klajd Deda on 11/30/26.
//  Copyright (C) 1997-2026 id-design, inc. All rights reserved.
//

import Foundation
import AppKit
import Log4swift
import ComposableArchitecture
import XCTestDynamicOverlay


/**
 Helpers to obtain the last update and fetch it if needed.
 */
@DependencyClient
public struct SoftwareUpdateConfig: Sendable {
    /**
     Web site to hit, Override it !
     ```
     self.store = Store(
     initialState: AppReducer.State(),
     reducer: AppReducer.init,
         withDependencies: {
             $0.softwareUpdateConfig.websiteURL = { useTestServer in
                 URL(string: useTestServer ? "https://test.whatsizemac.com" : "https://www.whatsizemac.com")!
             }
             $0.softwareUpdateConfig.jsonPrefix = {[
                 "software/whatsize8/release/update.json"
             ]}
         }
     )
     ```

     Allows one to pass useTestServer and force the code path to hit the test server.
     Such as when you check for updates with option + command pressed.
     */
    public var websiteURL: @Sendable (_ useTestServer: Bool) -> URL = { _ in
        Log4swift[Self.self].error("override me in prepareDependencies ...")
        fatalError()
    }

    /// such as
    /// ```[
    /// `software/whatsize8/release/update.json`,
    /// `software/whatsize9/release/update.json`
    /// ```]
    ///
    public var jsonPrefix: @Sendable () -> [String] = {
        Log4swift[Self.self].error("override me in prepareDependencies ...")
        fatalError()
    }

    /// currently installed appNumber
    ///
    public var appBuildNumber: @Sendable (_ optionPressed: Bool) -> Int = { _ in 8090 }

    /// currently installed short version
    ///
    public var appShortVersion: @Sendable () -> String = { "8.0.9" }

    /// return the proper image
    ///
    public var appIconImage: @Sendable () -> NSImage = { NSImage() }

    /// frequency in seconds to perform background updates, default is once an hour
    ///
    public var backgroundFrequency: @Sendable (_ optionPressed: Bool) -> Int = { _ in 5 }

    /// Provides hook to validate updates that are not isFreeUpgrade
    /// The client should implement this hook and avoid asking the user to pay more than once
    /// for example, i'm running version 8 and version 9 comes out that requires an update (from v8)
    /// ok we display the UpdateInfo upgradeStringURL
    /// but say we are on version 9, registerd, well, mow we should ignore that same upgradeStringURL
    ///
    public var isFreeUpgrade: @Sendable (_ update: UpdateInfo) -> Bool = { _ in return false }
}



extension DependencyValues {
    public var softwareUpdateConfig: SoftwareUpdateConfig {
        get { self[SoftwareUpdateConfig.self] }
        set { self[SoftwareUpdateConfig.self] = newValue }
    }
}

extension SoftwareUpdateConfig: DependencyKey {
    public static let liveValue: Self = {
        let appBuildNumber_ = LockIsolated(Bundle.main.appVersion.buildNumber)

        return Self(
            websiteURL: { _ in
                Log4swift[Self.self].error(function: "websiteURL", "override me ...")
                fatalError()
            },
            jsonPrefix: {
                Log4swift[Self.self].error(function: "websiteURL", "override me ...")
                fatalError()
            },
            appBuildNumber: { optionPressed in
                var buildNumber = Bundle.main.appVersion.buildNumber

                if optionPressed {
                    buildNumber -= 1
                }
                return buildNumber
            },
            appShortVersion: {
                Bundle.main.appVersion.shortVersion
            },
            appIconImage: {
                NSImage()
            },
            backgroundFrequency: { optionPressed in
                var frequency = 60 * 60 // in seconds

                if optionPressed {
                    frequency = 5
                }
                return frequency
            },
            isFreeUpgrade: { _ in
                true
            }
        )
    }()

    public static let previewValue: Self = {
        return Self(
            websiteURL: { useTestServer in
                let keyPath = useTestServer ? "AppDefaults.websiteURL.test" : "AppDefaults.websiteURL"

                guard let hostURLString = UserDefaults.standard.string(forKey: keyPath),
                      let hostURL = URL(string: hostURLString)
                else {
                    // use above defaults to soft code this in your app
                    //
                    return URL(string: "https://test.whatsizemac.com")!
                }

                return hostURL
            },
            jsonPrefix: {
                ["software/whatsize8/release/update.json"]
            },
            appBuildNumber: { _ in
                return 8090
            },
            appShortVersion: {
                "8.0.9"
            },
            appIconImage: {
                NSImage()
            },
            backgroundFrequency: { _ in
                5
            },
            isFreeUpgrade: { _ in
                true
            }
        )
    }()

    public static let testValue = Self()
}
