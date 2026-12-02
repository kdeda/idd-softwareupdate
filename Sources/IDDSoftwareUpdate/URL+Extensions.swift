//
//  URL+Extensions.swift
//  idd-softwareupdate
//
//  Created by Klajd Deda on 12/2/26.
//  Copyright (C) 1997-2026 id-design, inc. All rights reserved.
//

import Foundation
import Log4swift

extension URL {
    internal func fetchUpdate(_ useTestServer: Bool) async -> UpdateInfo? {
        Log4swift[Self.self].info("UpdateInfo.hostURL: '\(self.absoluteString)'")
        var request = URLRequest(url: self)

        request.cachePolicy = .reloadIgnoringCacheData
        guard let result = try? await URLSession.shared.data(for: request),
              let response = result.1 as? HTTPURLResponse
        else {
            Log4swift[Self.self].error("response: 'no response'")
            return .none
        }

        guard response.statusCode == 200
        else {
            Log4swift[Self.self].error("response: '\(response)'")
            return .none
        }

        let data = result.0
        do {
            let json = String.init(data: data, encoding: .utf8) ?? ""
            Log4swift[Self.self].info("json: '\(json)'")
            let rv = try UpdateInfo.init(jsonData: data)

            return rv.wasTempered ? .none : rv.updatingHostURL(useTestServer)
        } catch let error {
            let json = String.init(data: data, encoding: .utf8) ?? ""
            Log4swift[Self.self].error("json: '\(json)'")
            Log4swift[Self.self].error("error: '\(error)'")
        }
        return .none
    }
}
