//
//  SoftwareUpdateClient.swift
//  idd-softwareupdate
//
//  Created by Klajd Deda on 4/17/24.
//  Copyright (C) 1997-2026 id-design, inc. All rights reserved.
//

import Foundation
import AppKit
import Log4swift
import ComposableArchitecture
import XCTestDynamicOverlay

enum DownloadUpdateError: LocalizedError, Equatable {
    case error(String)
    case failedToOpen(URL)

    public var errorDescription: String {
        switch self {
        case let .error(errorString):  return errorString
        case let .failedToOpen(url):  return "Failed to open: '\(url.path)'"
        }
    }
}

/**
 Helpers to obtain the last update and fetch it if needed.
 */
@DependencyClient
public struct SoftwareUpdateClient: Sendable {

    /// fetch the new updates from paths as defined on $0.softwareUpdateConfig.jsonPrefix
    /// will return all updates supported by the current OS and sorted by greater build number
    /// the larger buildNumber will be first
    ///
    public var checkForUpdates: @Sendable (_ useTestServer: Bool) async -> [UpdateInfo] = { _ in return [] }

    /// download the bytes for the new update
    ///
    public var downloadUpdate: @Sendable (_ update: UpdateInfo) throws -> AsyncStream<Int> = { _ in .finished }

    /// install the update previosly downloaded
    ///
    public var installUpgrade: @Sendable (_ pkgFilePath: String) async -> Void = { _ in }
}

extension DependencyValues {
    public var softwareUpdateClient: SoftwareUpdateClient {
        get { self[SoftwareUpdateClient.self] }
        set { self[SoftwareUpdateClient.self] = newValue }
    }
}

extension SoftwareUpdateClient: DependencyKey {
    public static let liveValue: Self = {
        let appBuildNumber_ = LockIsolated(Bundle.main.appVersion.buildNumber)

        return Self(
            checkForUpdates: { useTestServer in
                //  // DEDA DEBUG
                //  @Dependency(\.continuousClock) var clock
                //  try? await clock.sleep(for: .milliseconds(250))
                try? await Task.sleep(nanoseconds: .nanoseconds(milliseconds: 250))

                @Dependency(\.softwareUpdateConfig) var softwareUpdateConfig
                let updateURLs = softwareUpdateConfig.jsonPrefix()
                    .map {
                        softwareUpdateConfig.websiteURL(useTestServer).appendingPathComponent($0)
                    }

                let updates = await withTaskGroup(of: UpdateInfo?.self, returning: [UpdateInfo].self) { group in
                    updateURLs.forEach { updateURL in
                        group.addTask {
                            await updateURL.fetchUpdate(useTestServer)
                        }
                    }

                    var rv = [UpdateInfo]()
                    for await taskValue in group {
                        if let taskValue {
                            rv.append(taskValue)
                        }
                    }
                    return rv
                }

                return updates
                    .filter({ $0.supportsTheCurrentOS })
                    .sorted { $0.buildNumber > $1.buildNumber }
            },
            downloadUpdate: { update in
                AsyncStream { continuation in
                    let downloadURL = update.downloadURL

                    Log4swift[Self.self].info(function: "downloadUpdate", "update: '\(update)'")
                    let task = Task.detached {
                        do {
                            // make sure the temporary folder is empty
                            _ = FileManager.default.removeItemIfExist(at: update.downloadRootURL)
                            FileManager.default.createDirectoryIfMissing(at: update.downloadRootURL)

                            // create a fileHandle
                            try? Data().write(to: update.downloadPKGURL)
                            guard let fileHandle = try? FileHandle(forWritingTo: update.downloadPKGURL)
                            else {
                                Log4swift[Self.self].error(function: "downloadUpdate", "failed to open '\(update.downloadPKGURL.path)'")
                                // continuation.yield(.error(.failedToOpen(update.downloadPKGURL)))
                                throw DownloadUpdateError.failedToOpen(update.downloadPKGURL)
                            }
                            
                            let fpsInMilliseconds: Double = 100 // emitt no more than each 100 ms

                            // download the binary and store it to the fileHandle
                            if #available(macOS 12.0, *) {
                                let (asyncBytes, _) = try await URLSession.shared.bytes(from: downloadURL)
                                var buffer = Data()
                                var threshold = Date()
                                
                                for try await byte in asyncBytes {
                                    buffer.append(byte)
                                    
                                    if threshold.elapsedTimeInMilliseconds > fpsInMilliseconds { // don't care but 10/second
                                        fileHandle.write(buffer)
                                        // notify main thread about download progress
                                        continuation.yield(buffer.count)
                                        buffer = Data()
                                        threshold = Date()
                                    }
                                }
                                
                                // write the last bits
                                fileHandle.write(buffer)
                                continuation.yield(buffer.count)
                            } else {
                                // Fallback for macOS 11 and earlier
                                for await buffer in MacOS11Download().downloadUpdate(downloadURL) {
                                    fileHandle.write(buffer)
                                    // notify main thread about download progress
                                    continuation.yield(buffer.count)
                                }
                            }
                            
                            let fileSize = update.downloadPKGURL.logicalSize
                            Log4swift[Self.self].error(function: "downloadUpdate", "wrote: '\(fileSize.decimalFormatted) bytes' to '\(update.downloadPKGURL.path)' from: '\(downloadURL.absoluteString)'")
                        } catch {
                            throw DownloadUpdateError.error(error.localizedDescription)
                        }
                        continuation.finish()
                    }

                    continuation.onTermination = { _ in
                        Log4swift[Self.self].info(function: "downloadUpdate", "update: '\(update)'")
                        task.cancel()
                    }
                }
            },
            installUpgrade: { pkgFilePath in
                Log4swift[Self.self].error(function: "installUpgrade", "NOOP, please plguin the proper imp for this")
            }
        )
    }()

    public static let previewValue: Self = {
        return Self(
            checkForUpdates: { _ in
                return []
            },
            downloadUpdate: { update in
                AsyncStream { continuation in
                    Log4swift[Self.self].info(function: "downloadUpdate", "update: '\(update)'")

                    let task = Task.detached {
                        // @Dependency(\.continuousClock) var clock
                        
                        await (0 ..< 100).asyncForEach { _ in
                            // try? await clock.sleep(for: .milliseconds(250))
                            try? await Task.sleep(nanoseconds: .nanoseconds(milliseconds: 250))
                            continuation.yield(100)
                        }
                        continuation.finish()
                    }

                    continuation.onTermination = { _ in
                        Log4swift[Self.self].info(function: "downloadUpdate", "update: '\(update)'")
                        task.cancel()
                    }
                }
            },
            installUpgrade: { pkgFilePath in
                Log4swift[Self.self].error(function: "installUpgrade", "NOOP, please plguin the proper imp for this")
            }
        )
    }()
    
    public static let testValue = Self()
}
