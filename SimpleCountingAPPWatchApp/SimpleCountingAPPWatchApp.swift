//
//  SimpleCountingAPPWatchApp.swift
//  SimpleCountingAPPWatchApp
//
//  Created on 2026-07-05.
//

import SwiftUI

@main
struct SimpleCountingAPPWatchApp: App {
    @StateObject private var session = WatchCounterSession()

    var body: some Scene {
        WindowGroup {
            WatchCounterView(session: session)
        }
    }
}
