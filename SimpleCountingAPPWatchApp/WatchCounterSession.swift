//
//  WatchCounterSession.swift
//  SimpleCountingAPPWatchApp
//
//  Created on 2026-07-05.
//

import Foundation
import WatchConnectivity

final class WatchCounterSession: NSObject, ObservableObject {
    @Published private(set) var snapshot: ActiveCounterSnapshot?
    @Published private(set) var isPending = false
    @Published private(set) var statusMessage = "等待手机同步"
    private var generation = 0

    override init() {
        super.init()
        activateSession()
    }

    func send(_ action: CounterWatchAction) {
        guard let snapshot else {
            statusMessage = "等待手机同步"
            return
        }

        guard WCSession.default.isReachable else {
            statusMessage = "手机未连接"
            return
        }

        isPending = true
        let requestGeneration = generation
        statusMessage = "同步中..."

        let message: [String: Any] = [
            ActiveCounterMessageKey.type: ActiveCounterMessageType.action,
            ActiveCounterMessageKey.action: action.rawValue,
            ActiveCounterMessageKey.id: snapshot.id.uuidString
        ]

        WCSession.default.sendMessage(message) { reply in
            DispatchQueue.main.async {
                guard self.generation == requestGeneration else { return }
                self.isPending = false
                self.apply(reply: reply)
            }
        } errorHandler: { error in
            DispatchQueue.main.async {
                guard self.generation == requestGeneration else { return }
                self.isPending = false
                self.statusMessage = "发送失败，请打开手机 App"
                print("Failed to send watch counter action: \(error.localizedDescription)")
            }
        }
    }

    private func activateSession() {
        guard WCSession.isSupported() else {
            statusMessage = "当前设备不支持同步"
            return
        }

        WCSession.default.delegate = self
        WCSession.default.activate()
        apply(reply: WCSession.default.receivedApplicationContext)
    }

    private func apply(reply: [String: Any]) {
        if reply[ActiveCounterMessageKey.type] as? String == ActiveCounterMessageType.clear {
            generation += 1
            isPending = false
            snapshot = nil
            statusMessage = "请在手机选择计数项目"
            return
        }
        if let messageType = reply[ActiveCounterMessageKey.type] as? String,
           messageType == ActiveCounterMessageType.error,
           let error = reply[ActiveCounterMessageKey.error] as? String {
            statusMessage = error
            return
        }

        if let snapshot = ActiveCounterSnapshot(dictionary: reply) {
            self.snapshot = snapshot
            statusMessage = WCSession.default.isReachable ? "已连接手机" : "显示最近同步"
        } else if snapshot == nil {
            statusMessage = "等待手机同步"
        }
    }
}

extension WatchCounterSession: WCSessionDelegate {
    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        DispatchQueue.main.async {
            if let error {
                self.statusMessage = "同步启动失败"
                print("Watch session activation failed: \(error.localizedDescription)")
            } else {
                self.apply(reply: session.receivedApplicationContext)
            }
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        DispatchQueue.main.async {
            self.apply(reply: applicationContext)
        }
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        DispatchQueue.main.async {
            self.apply(reply: message)
        }
    }
}
