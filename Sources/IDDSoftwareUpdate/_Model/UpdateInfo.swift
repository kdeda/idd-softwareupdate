//
//  UpdateInfo.swift
//  idd-softwareupdate
//
//  Created by Klajd Deda on 4/3/24.
//  Copyright (C) 1997-2026 id-design, inc. All rights reserved.
//

import Foundation
import IDDSwift
@preconcurrency import IDDSwiftUI
import ComposableArchitecture

/**
 Models a particular update
 It contains all the meta data needed for the update flow of a desktop app
 The desktop app might receive more than one instance of these
 Say you write app version8 and want to update it
 At some point you generate an instance of this class

 Now say you want all users of that app version8 on macOS 14 and newer to get the new version9
 This code shall be app agnostic, the only requirement is that your app updates are based on apple's .pkg
 */
public struct UpdateInfo: Equatable, Sendable {
    /**
     this should match to `../git.id-design.com/installer_tools/xchelper/xchelper/WhatSize8/Project.json`
     */
    internal static let updateCipherPassword = "6FA668D8-9839-47F2-93E2-4F9A9D8E61CF"
    internal static let boobs                = "80088008-8008-8008-8008-800800008008"

    /**
     fast debug turn around
     -UpdateInfo.checkForUpdatesAutomatically true
     */
    public static let checkForUpdatesAutomatically: Bool = {
        if UserDefaults.standard.bool(forKey: "UpdateInfo.checkForUpdatesAutomatically") {
            return true
        }
        return false
    }()

    public static let installUpdateDebug: Bool = {
        if UserDefaults.standard.bool(forKey: "UpdateInfo.installUpdateDebug") {
            return true
        }
        return false
    }()

    private static let updatesCipher = Cipher(password: updateCipherPassword, version: 1)
    private static let jsonDecoder: JSONDecoder = {
        let rv = JSONDecoder()

        rv.dateDecodingStrategy = .formatted(Date.defaultFormatter)
        rv.nonConformingFloatDecodingStrategy = .convertFromString(
            positiveInfinity: "+Infinity",
            negativeInfinity: "-Infinity",
            nan: "NaN"
        )
        return rv
    }()
    public static let jsonEncoder: JSONEncoder = {
        let rv = JSONEncoder()

        rv.dateEncodingStrategy = .formatted(Date.defaultFormatter)
        rv.nonConformingFloatEncodingStrategy = .convertToString(
            positiveInfinity: "+Infinity",
            negativeInfinity: "-Infinity",
            nan: "NaN"
        )
        rv.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return rv
    }()

    /**
     Apr 2, 2024 at 11:48:33 PM
     The default timeZone on DateFormatter is the device’s local time zone.
     */
    public static let localDateFormatter: DateFormatter = {
        let rv = DateFormatter()

        rv.dateStyle = .medium
        rv.timeStyle = .medium
        return rv
    }()

    /**
     Avoid optionals and provide a marker
     */
    public static let empty: Self = {
        @Dependency(\.softwareUpdateConfig) var softwareUpdateConfig
        let hostURL = softwareUpdateConfig.websiteURL(false)

        let rv = Self.init(
            buildNumber: 0,
            datePublished: .distantFuture,
            downloadByteCount: 19582879,
            downloadSHA256: "",
            downloadURL: hostURL.appendingPathComponent("software/whatsize8/whatsize_8.0.1.pkg"),
            releaseNotesURL: hostURL.appendingPathComponent("software/whatsize8/release/notes.html"),
            shortVersion: "1.0.1",
            requiredOSVersion: .currentOS,
            upgradeStringURL: "",
            signature: "",
        )
        return rv
    }()

    /// Convenience
    public static let appName: String = {
        Bundle.main.appVersion.name
    }()

    public static let appShortVersion: String = {
        Bundle.main.appVersion.shortVersion
    }()

    public static let appMajorVersion: Int = {
        Bundle.main.appVersion.shortVersion.majorVersion
    }()

    public let buildNumber: Int
    /// UTC Date, rounded to seconds
    public private(set) var datePublished: Date
    public var downloadByteCount: Int
    public var downloadSHA256: String
    public var downloadURL: URL
    public var releaseNotesURL: URL
    public let shortVersion: String
    public var majorVersion: Int {
        shortVersion.majorVersion
    }

    /**
     Required macOS version
     If you are running on macOS11 and this update requires macOS14 than this update does not apply to your installed version
     */
    public let requiredOSVersion: RequiredOSVersion

    /**
     Some times an upgrade from existing version say 8 to the new one 9 might require a small fee.
     If that is the case the upgradeStringURL will contain a valid URL that can be used to checkout the info.
     If a user see's this and accepts the terms he can than upgrade to that v9 version, fullknowing that he had to purschase a new upgrade key

     This value is set during generation of the `./git.id-design.com/whatsize8/WhatSize/release/update.json` usually
     from the `./git.id-design.com/installer_tools/xchelper/xchelper/WhatSize9/Project.json`

     The client app will have a chance to override this during the call to
     ```
     $0.softwareUpdateConfig.isFreeUpgrade = { update in
     }
     ```
     */
    public private(set) var upgradeStringURL: String
    public var isFreeUpgrade: Bool {
        get {
            if majorVersion == Self.appMajorVersion {
                // Upgrading the same major version, 9.x.1 to 9.x.2 is always free
                //
                Log4swift[Self.self].info("same major version upgrades: '\(Self.appShortVersion)' to: '\(shortVersion)' are free.")
                return true
            }

            if !upgradeStringURL.isEmpty {
                Log4swift[Self.self].info("different major version upgrades: '\(Self.appShortVersion)' to: '\(shortVersion)' might not be free.")
            }
            return upgradeStringURL.isEmpty
        }
        set {
            if newValue {
                upgradeStringURL = ""
            }
        }
    }

    /**
     When fetching the udate instance from the internet
     This should contain the Self.updatesCipher.encrypt of self json
     Otherwise we should keep this as empty string
     */
    public var signature: String

    public init(buildNumber: Int,
                datePublished: Date,
                downloadByteCount: Int,
                downloadSHA256: String,
                downloadURL: URL,
                releaseNotesURL: URL,
                shortVersion: String,
                requiredOSVersion: RequiredOSVersion,
                upgradeStringURL: String,
                signature: String
    ) {
        self.buildNumber = buildNumber
        self.datePublished = datePublished.truncatedToSecond
        self.downloadByteCount = downloadByteCount
        self.downloadSHA256 = downloadSHA256
        self.downloadURL = downloadURL
        self.releaseNotesURL = releaseNotesURL
        self.shortVersion = shortVersion
        self.requiredOSVersion = requiredOSVersion
        self.upgradeStringURL = upgradeStringURL
        self.signature = signature
    }

    init(jsonData: Data) throws {
        self = try Self.jsonDecoder.decode(UpdateInfo.self, from: jsonData)
        self.datePublished = self.datePublished.truncatedToSecond
    }

    public var datePublishedString: String {
        Self.localDateFormatter.string(from: datePublished)
    }
    
    /// debug helper, to remove subseconds from Date and allow a looser Equality
    private func byRoundingDates() -> Self {
        var copy = self
        
        copy.datePublished = self.datePublished.truncatedToSecond
        return copy
    }

    /**
     true if this update does not require a more modern os
     */
    public var supportsTheCurrentOS: Bool {
        let rv = requiredOSVersion <= RequiredOSVersion.currentOS

        Log4swift[Self.self].info("version: '\(requiredOSVersion)' \(rv ? "is supported" : "is not supported") on the currrentOS: '\(RequiredOSVersion.currentOS)'")
        return rv
    }

    /**
     We will not know until the bytes from downloadURL have been downloaded.
     Return true if this payload or the bytes it represents has been tempered.

     Make sure to not mangle the date as json, dates are UTC
     */
    public var wasTempered: Bool {
        let decrypted: Self? = {
            let decryptedJson = Self.updatesCipher.decrypt(self.signature)
            let decryptedData = decryptedJson.data(using: .utf8) ?? Data()
            let rv = try? Self.init(jsonData: decryptedData)
            
            return rv
        }()

        guard var decrypted = decrypted
        else {
            Log4swift[Self.self].error("invalid signature ...")
            return true
        }

        var copy = self

        // ignore these two in the compare
        copy.signature = UpdateInfo.boobs
        decrypted.signature = UpdateInfo.boobs

        if decrypted != copy {
            // will not print the signature
            Log4swift[Self.self].error("Failed to assert the signatures. This should not happen.")
            Log4swift[Self.self].error(" original: '\(copy)'")
            Log4swift[Self.self].error("decrypted: '\(decrypted)'")
            return true
        }

        return false
    }

    var downloadRootURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("whatsize_update_\(self.buildNumber)")
    }

    var downloadPKGURL: URL {
        downloadRootURL.appendingPathComponent("WhatSize.pkg")
    }

    var jsonFileURL: URL {
        downloadRootURL.appendingPathComponent("UpdateInfo.json")
    }

    /**
     Adjust urls to be of same origin as url
     */
    internal func updatingHostURL(_ useTestServer: Bool) -> Self {
        @Dependency(\.softwareUpdateConfig) var softwareUpdateConfig
        let hostURL = softwareUpdateConfig.websiteURL(useTestServer)

        var copy = self
        copy.downloadURL = hostURL.appendingPathComponent(self.downloadURL.path)
        copy.releaseNotesURL = hostURL.appendingPathComponent(self.releaseNotesURL.path)
        return copy
    }

    private var jsonString: String {
        let data = (try? Self.jsonEncoder.encode(self)) ?? Data()
        let stringValue = String(data: data, encoding: .utf8) ?? ""

        return stringValue
    }

    /**
     These should match
     */
    func validateSignatures(_ downloadedInstance: Self) -> Bool {
        var lhs = self
        var rhs = downloadedInstance

        lhs.signature = Self.updateCipherPassword // placeholder, hard to guess for someone willing to temper these
        rhs.signature = Self.updateCipherPassword // placeholder, hard to guess for someone willing to temper these
        if lhs.jsonString != rhs.jsonString {
            lhs.signature = UpdateInfo.boobs
            rhs.signature = UpdateInfo.boobs

            // do not print the signature
            Log4swift[Self.self].error("Failed to assert the signatures. This should not happen.")
            Log4swift[Self.self].error(" original: '\(lhs.jsonString)'")
            Log4swift[Self.self].error("decrypted: '\(rhs.jsonString)'")
            return false
        }
        
        return true
    }

}

extension UpdateInfo: Codable {
    enum CodingKeys: String, CodingKey {
        case buildNumber
        case datePublished
        case downloadByteCount
        case downloadSHA256
        case downloadURL
        case releaseNotesURL
        case shortVersion
        case signature
        case requiredOSVersion
        case upgradeStringURL
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.buildNumber = try container.decode(Int.self, forKey: .buildNumber)
        self.datePublished = try container.decode(Date.self, forKey: .datePublished).truncatedToSecond
        self.downloadByteCount = try container.decode(Int.self, forKey: .downloadByteCount)
        self.downloadSHA256 = try container.decode(String.self, forKey: .downloadSHA256)
        self.downloadURL = try container.decode(URL.self, forKey: .downloadURL)
        self.releaseNotesURL = try container.decode(URL.self, forKey: .releaseNotesURL)
        self.shortVersion = try container.decode(String.self, forKey: .shortVersion)
        self.signature = try container.decode(String.self, forKey: .signature)

        /// missing key (older payloads) falls back to the same default as the memberwise init
        self.requiredOSVersion = try container.decodeIfPresent(RequiredOSVersion.self, forKey: .requiredOSVersion) ?? .macOS11
        self.upgradeStringURL = try container.decodeIfPresent(String.self, forKey: .upgradeStringURL) ?? ""
    }
}
