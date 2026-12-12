//
//  CountProject.swift
//  SimpleCountingAPP
//
//  Created on 2026-11-08.
//

import Foundation

struct CountProject: Identifiable, Codable {
    var id: UUID
    var name: String
    var counters: [CountItem]

    init(id: UUID = UUID(), name: String, counters: [CountItem] = []) {
        self.id = id
        self.name = name
        self.counters = counters
    }

    var totalCount: Int {
        counters.reduce(0) { $0 + $1.count }
    }
}
