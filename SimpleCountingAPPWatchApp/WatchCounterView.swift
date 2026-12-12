//
//  WatchCounterView.swift
//  SimpleCountingAPPWatchApp
//
//  Created on 2026-07-05.
//

import SwiftUI

struct WatchCounterView: View {
    @ObservedObject var session: WatchCounterSession
    @State private var now = Date()
    @State private var showingResetConfirmation = false

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 8) {
            if let snapshot = session.snapshot {
                Text(snapshot.name)
                    .font(.headline)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                Text(String(format: "%04d", snapshot.count))
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .minimumScaleFactor(0.7)

                Button {
                    session.send(.increment)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 30, weight: .bold))
                        .frame(maxWidth: .infinity, minHeight: 42)
                }
                .buttonStyle(.borderedProminent)
                .disabled(session.isPending)

                HStack(spacing: 10) {
                    Button {
                        session.send(.decrement)
                    } label: {
                        Image(systemName: "minus")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(session.isPending || snapshot.count == 0)

                    Button {
                        showingResetConfirmation = true
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(session.isPending)
                }
                .buttonStyle(.bordered)

                Text(snapshot.hasOperation ? "距离上次操作：\(elapsedSeconds(for: snapshot)) 秒" : "尚未开始计数")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Spacer()
                Image(systemName: "applewatch")
                    .font(.system(size: 34))
                    .foregroundStyle(.secondary)
                Text(session.statusMessage)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                Spacer()
            }

            Text(session.statusMessage)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .confirmationDialog("重置当前计数？", isPresented: $showingResetConfirmation, titleVisibility: .visible) {
            Button("重置", role: .destructive) { session.send(.reset) }
            Button("取消", role: .cancel) {}
        }
        .padding(.horizontal, 8)
        .onReceive(timer) { date in
            now = date
        }
    }

    private func elapsedSeconds(for snapshot: ActiveCounterSnapshot) -> Int {
        let secondsSinceSnapshot = max(0, Int(now.timeIntervalSince(snapshot.updatedAt)))
        return snapshot.elapsedSecondsSinceLastCount + secondsSinceSnapshot
    }
}

struct WatchCounterView_Previews: PreviewProvider {
    static var previews: some View {
        WatchCounterView(session: WatchCounterSession())
    }
}
