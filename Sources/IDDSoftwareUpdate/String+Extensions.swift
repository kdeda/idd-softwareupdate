//
//  String_Extensions.swift
//  idd-softwareupdate
//
//  Created by Klajd Deda on 12/10/26.
//  Copyright (C) 1997-2026 id-design, inc. All rights reserved.
//

import Foundation
import Log4swift

extension String {
    internal var majorVersion: Int {
        let tokens = self.split(separator: ".")
        guard tokens.count == 3
        else {
            Log4swift[Self.self].error("Wrong format: '\(self)' was expecting: '1.2.3' style")
            return 0
        }
        guard let rv = Int(tokens[0])
        else {
            Log4swift[Self.self].error("Wrong format: '\(self)' was expecting: '1.2.3' style, where each token is an integer.")
            return 0
        }

        // Log4swift[Self.self].info("found: '\(rv)' from: '\(self)'")
        return rv
    }
}
