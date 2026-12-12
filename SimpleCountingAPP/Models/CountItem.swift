//
//  CountItem.swift
//  SimpleCountingAPP
//
//  Created on 2026-01-04.
//

import Foundation

struct CountItem: Identifiable, Codable {
    var id: UUID
    var name: String
    var count: Int
    var lastOperationAt: Date?
    
    init(id: UUID = UUID(), name: String, count: Int = 0, lastOperationAt: Date? = nil) {
        self.id = id
        self.name = name
        self.count = count
        self.lastOperationAt = lastOperationAt
    }
}
