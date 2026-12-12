//
//  CountingView.swift
//  SimpleCountingAPP
//
//  Created on 2026-01-04.
//

import SwiftUI

struct CountingView: View {
    let item: CountItem
    @ObservedObject var store: CountItemStore
    @ObservedObject var skinStore: SkinStore
    @ObservedObject var watchSyncManager: WatchCounterSyncManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var now = Date()
    private var currentItem: CountItem { store.item(withId: item.id) ?? item }
    private var currentCount: Int { currentItem.count }
    
    private let minCount = 0
    private let maxCount = 9999
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    init(
        item: CountItem,
        store: CountItemStore,
        skinStore: SkinStore,
        watchSyncManager: WatchCounterSyncManager
    ) {
        self.item = item
        self.store = store
        self.skinStore = skinStore
        self.watchSyncManager = watchSyncManager
    }
    
    var body: some View {
        let skin = skinStore.selectedSkin
        
        VStack(spacing: 40) {
            Spacer()

            Text(currentItem.lastOperationAt.map { "距离上次操作：\(max(0, Int(now.timeIntervalSince($0)))) 秒" } ?? "尚未开始计数")
                .font(.headline)
                .foregroundColor(skin.color(from: skin.secondaryColor))
            
            // Count Display
            Text(formattedCount)
                .font(fontForStyle(skin.fontStyle, size: 80))
                .foregroundColor(skin.color(from: skin.textColor))
                .frame(minWidth: 200)
                .padding()
            
            // Buttons
            HStack(spacing: 30) {
                // Decrement Button
                Button(action: {
                    decrementCount()
                }) {
                    Image(systemName: "minus" + skin.counterSymbolSuffix)
                        .font(.system(size: 54))
                        .foregroundColor(skin.color(from: skin.decrementColor))
                        .frame(width: 72, height: 92)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel("减少计数")
                .disabled(currentCount == minCount)
                
                // Increment Button
                Button(action: {
                    incrementCount()
                }) {
                    Image(systemName: "plus" + skin.counterSymbolSuffix)
                        .font(.system(size: 92))
                        .foregroundColor(skin.color(from: skin.incrementColor))
                        .frame(width: 104, height: 104)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel("增加计数")
                .disabled(currentCount == maxCount)
            }
            .padding()
            
            Spacer()
            
            // Reset Button
            Button(action: {
                resetCount()
            }) {
                Text("重置")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(width: 120, height: 44)
                    .background(skin.color(from: skin.resetColor))
                    .cornerRadius(10)
            }
            .padding(.bottom, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(skin.color(from: skin.backgroundColor).edgesIgnoringSafeArea(.all))
        .navigationTitle(currentItem.name)
        .navigationBarTitleDisplayMode(.inline)
        .tint(skin.color(from: skin.primaryColor))
        .toolbarBackground(skin.color(from: skin.backgroundColor), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(skin.usesDarkBackground ? .dark : .light, for: .navigationBar)
        .onReceive(timer) { now = $0 }
        .onAppear {
            now = Date()
            watchSyncManager.select(itemId: item.id)
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active { now = Date() }
        }
        .safeAreaInset(edge: .bottom) {
            if store.canUndoReset(item.id) {
                Button("撤销重置") { store.undoReset(item.id) }
                    .padding().frame(maxWidth: .infinity).background(.regularMaterial)
            }
        }
    }
    
    private func fontForStyle(_ style: FontStyle, size: CGFloat) -> Font {
        switch style {
        case .rounded:
            return .system(size: size, weight: .bold, design: .rounded)
        case .serif:
            return .system(size: size, weight: .bold, design: .serif)
        case .monospaced:
            return .system(size: size, weight: .bold, design: .monospaced)
        case .standard:
            return .system(size: size, weight: .bold, design: .default)
        }
    }
    
    private var formattedCount: String {
        return String(format: "%04d", currentCount)
    }
    
    private func incrementCount() { store.perform(.increment, on: item.id) }
    private func decrementCount() { store.perform(.decrement, on: item.id) }
    private func resetCount() { store.perform(.reset, on: item.id) }

}

struct CountingView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            CountingView(
                item: CountItem(name: "测试项目", count: 42),
                store: CountItemStore(),
                skinStore: SkinStore(),
                watchSyncManager: WatchCounterSyncManager()
            )
        }
    }
}
