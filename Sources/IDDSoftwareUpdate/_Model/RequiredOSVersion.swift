//
//  RequiredOSVersion.swift
//  idd-softwareupdate
//
//  Created by Klajd Deda on 12/2/26.
//  Copyright (C) 1997-2026 id-design, inc. All rights reserved.
//

import Foundation
import Log4swift

/// Modeled after PackageDescription.SupportedPlatform.MacOSVersion
///
public enum RequiredOSVersion: String, Equatable, Sendable, Codable {
    case unknown = "unknown"
    case macOS11 = "macOS11"
    case macOS12 = "macOS12"
    case macOS13 = "macOS13"
    case macOS14 = "macOS14"
    case macOS15 = "macOS15"
    case macOS26 = "macOS26"
    case macOS27 = "macOS27"

    public var majorVersion: Int {
        switch self {
        case .unknown: return 0
        case .macOS11: return 11
        case .macOS12: return 12
        case .macOS13: return 13
        case .macOS14: return 14
        case .macOS15: return 15
        case .macOS26: return 26
        case .macOS27: return 27
        }
    }

    init(majorVersion: Int) {
        switch majorVersion {
        case 11: self = .macOS11
        case 12: self = .macOS12
        case 13: self = .macOS13
        case 14: self = .macOS14
        case 15: self = .macOS15
        case 26: self = .macOS26
        case 27: self = .macOS27

        default:
            Log4swift[Self.self].error("unmanaged majorVersion: '\(majorVersion)'")
            self = .unknown
        }
    }
}

extension RequiredOSVersion {
    /**
     Returns the version we are running on
     */
    public static var currentOS: Self {
        /// e.g. 15.1.0
        ///
        let version = ProcessInfo.processInfo.operatingSystemVersion

        return Self.init(majorVersion: version.majorVersion)
    }
}

extension RequiredOSVersion: Comparable {
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.majorVersion < rhs.majorVersion
    }
}

