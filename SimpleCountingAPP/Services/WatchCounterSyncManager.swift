//
//  WatchCounterSyncManager.swift
//  SimpleCountingAPP
//
//  Created on 2026-07-05.
//

import Foundation
import Combine

#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

final class WatchCounterSyncManager: NSObject, ObservableObject {
    @Published private(set) var currentSnapshot: ActiveCounterSnapshot?

    private weak var countStore: CountItemStore?
    private var subscription: AnyCancellable?
    private var connected = false
    private var hasSentInitialContext = false

    override init() {
        super.init()
        activateSessionIfAvailable()
    }

    func configure(countStore: CountItemStore) {
        self.countStore = countStore
        connected = true
        hasSentInitialContext = false
        subscription = countStore.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async {
                self?.refresh()
            }
        }
        refresh()
    }

    func select(itemId: UUID) {
        countStore?.selectItem(itemId)
        refresh()
    }

    func disconnect() {
        subscription = nil
        countStore = nil
        connected = false
        hasSentInitialContext = false
        currentSnapshot = nil
        #if canImport(WatchConnectivity)
        if WCSession.default.delegate === self {
            sendContext([ActiveCounterMessageKey.type: ActiveCounterMessageType.clear])
        }
        #endif
    }

    private func refresh() {
        guard connected, let item = countStore?.activeItem else {
            if currentSnapshot != nil || !hasSentInitialContext {
                currentSnapshot = nil
                hasSentInitialContext = true
                sendContext([ActiveCounterMessageKey.type: ActiveCounterMessageType.clear])
            }
            return
        }
        hasSentInitialContext = true
        let snapshot = ActiveCounterSnapshot(
            id: item.id, name: item.name, count: item.count,
            elapsedSecondsSinceLastCount: 0,
            updatedAt: item.lastOperationAt ?? Date(),
            hasOperation: item.lastOperationAt != nil
        )
        publish(snapshot: snapshot)
    }

    func publish(snapshot: ActiveCounterSnapshot) {
        currentSnapshot = snapshot
        sendContext(snapshot.dictionary)
    }

    private func sendContext(_ context: [String: Any]) {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }

        do {
            try WCSession.default.updateApplicationContext(context)
        } catch {
            print("Failed to update watch application context: \(error.localizedDescription)")
        }

        if WCSession.default.isReachable {
            WCSession.default.sendMessage(context, replyHandler: nil) { error in
                print("Failed to send active counter snapshot: \(error.localizedDescription)")
            }
        }
        #endif
    }

    private func handle(action: CounterWatchAction, itemId: UUID) -> ActiveCounterSnapshot? {
        guard connected, let countStore,
              countStore.activeItemId == itemId,
              countStore.item(withId: itemId) != nil else { return nil }
        countStore.perform(action, on: itemId)
        refresh()
        return currentSnapshot
    }

    private func activateSessionIfAvailable() {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
        #endif
    }
}

#if canImport(WatchConnectivity)
extension WatchCounterSyncManager: WCSessionDelegate {
    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.connected else { return }
            self.refresh()
        }
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        if let error {
            print("Watch session activation failed: \(error.localizedDescription)")
        }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.connected else { return }
            self.hasSentInitialContext = false
            self.refresh()
        }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        guard
            let messageType = message[ActiveCounterMessageKey.type] as? String,
            messageType == ActiveCounterMessageType.action,
            let actionValue = message[ActiveCounterMessageKey.action] as? String,
            let action = CounterWatchAction(rawValue: actionValue),
            let idString = message[ActiveCounterMessageKey.id] as? String,
            let itemId = UUID(uuidString: idString)
        else {
            replyHandler([
                ActiveCounterMessageKey.type: ActiveCounterMessageType.error,
                ActiveCounterMessageKey.error: "无法识别手表操作。"
            ])
            return
        }

        DispatchQueue.main.async {
            if let snapshot = self.handle(action: action, itemId: itemId) {
                replyHandler(snapshot.dictionary)
            } else {
                replyHandler([
                    ActiveCounterMessageKey.type: ActiveCounterMessageType.error,
                    ActiveCounterMessageKey.error: "当前计数项目不可用。"
                ])
            }
        }
    }
}
#endif
