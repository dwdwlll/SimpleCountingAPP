//
//  ActiveCounterSnapshot.swift
//  SimpleCountingAPP
//
//  Created on 2026-07-05.
//

import Foundation

struct ActiveCounterSnapshot: Codable, Equatable {
    let id: UUID
    let name: String
    let count: Int
    let elapsedSecondsSinceLastCount: Int
    let updatedAt: Date
    let hasOperation: Bool

    init(
        id: UUID,
        name: String,
        count: Int,
        elapsedSecondsSinceLastCount: Int,
        updatedAt: Date = Date(),
        hasOperation: Bool = true
    ) {
        self.id = id
        self.name = name
        self.count = count
        self.elapsedSecondsSinceLastCount = elapsedSecondsSinceLastCount
        self.updatedAt = updatedAt
        self.hasOperation = hasOperation
    }

    var dictionary: [String: Any] {
        [
            ActiveCounterMessageKey.type: ActiveCounterMessageType.snapshot,
            ActiveCounterMessageKey.id: id.uuidString,
            ActiveCounterMessageKey.name: name,
            ActiveCounterMessageKey.count: count,
            ActiveCounterMessageKey.elapsedSecondsSinceLastCount: elapsedSecondsSinceLastCount,
            ActiveCounterMessageKey.updatedAt: updatedAt.timeIntervalSince1970,
            "hasOperation": hasOperation
        ]
    }

    init?(dictionary: [String: Any]) {
        guard
            let idString = dictionary[ActiveCounterMessageKey.id] as? String,
            let id = UUID(uuidString: idString),
            let name = dictionary[ActiveCounterMessageKey.name] as? String,
            let count = dictionary[ActiveCounterMessageKey.count] as? Int,
            let elapsedSecondsSinceLastCount = dictionary[ActiveCounterMessageKey.elapsedSecondsSinceLastCount] as? Int,
            let updatedAtTimeInterval = dictionary[ActiveCounterMessageKey.updatedAt] as? TimeInterval
        else {
            return nil
        }

        self.id = id
        self.name = name
        self.count = count
        self.elapsedSecondsSinceLastCount = elapsedSecondsSinceLastCount
        self.updatedAt = Date(timeIntervalSince1970: updatedAtTimeInterval)
        self.hasOperation = dictionary["hasOperation"] as? Bool ?? true
    }
}

enum CounterWatchAction: String, Codable {
    case increment
    case decrement
    case reset
}

enum ActiveCounterMessageKey {
    static let type = "type"
    static let action = "action"
    static let id = "id"
    static let name = "name"
    static let count = "count"
    static let elapsedSecondsSinceLastCount = "elapsedSecondsSinceLastCount"
    static let updatedAt = "updatedAt"
    static let error = "error"
}

enum ActiveCounterMessageType {
    static let clear = "clearActiveCounter"
    static let action = "counterAction"
    static let snapshot = "activeCounterSnapshot"
    static let error = "error"
}
