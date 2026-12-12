//
//  PDFReaderView.swift
//  SimpleCountingAPP
//
//  Created on 2026-07-05.
//

import PDFKit
import SwiftUI

struct PDFReaderView: View {
    let document: PDFDocumentItem
    @ObservedObject var pdfStore: PDFDocumentStore
    @ObservedObject var countStore: CountItemStore
    @State private var activeCounter: CountItem?
    @State private var buttonOffset = CGSize.zero
    @State private var savedButtonOffset = CGSize.zero

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                PDFKitView(url: pdfStore.fileURL(for: document))
                    .ignoresSafeArea(edges: .bottom)

                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Image(systemName: "plus.forwardslash.minus")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 58, height: 58)
                            .background(Color.accentColor)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.25), radius: 8, x: 0, y: 4)
                            .onTapGesture {
                                openFloatingCounter()
                            }
                        .accessibilityLabel("打开浮动计数")
                        .offset(buttonOffset)
                        .gesture(
                            DragGesture(minimumDistance: 10)
                                .onChanged { value in
                                    buttonOffset = CGSize(
                                        width: savedButtonOffset.width + value.translation.width,
                                        height: savedButtonOffset.height + value.translation.height
                                    )
                                }
                                .onEnded { _ in
                                    savedButtonOffset = clampedButtonOffset(in: geometry.size)
                                    buttonOffset = savedButtonOffset
                                }
                        )
                        .padding(.trailing, 22)
                        .padding(.bottom, 28)
                    }
                }

                if let counter = activeCounter {
                    FloatingCounterPanel(item: counter, store: countStore) { updatedItem in
                        activeCounter = updatedItem
                    } onClose: {
                        activeCounter = nil
                    }
                }
            }
        }
        .navigationTitle(document.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func openFloatingCounter() {
        if activeCounter == nil {
            countStore.ensureActiveProject()
            activeCounter = countStore.addCounter(name: defaultCounterName())
        }
    }

    private func defaultCounterName() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "MM月dd日 HH:mm"
        return "自定义计数 \(formatter.string(from: Date()))"
    }

    private func clampedButtonOffset(in size: CGSize) -> CGSize {
        let horizontalLimit = max(0, size.width / 2 - 56)
        let verticalLimit = max(0, size.height / 2 - 90)
        return CGSize(
            width: min(max(buttonOffset.width, -horizontalLimit), horizontalLimit),
            height: min(max(buttonOffset.height, -verticalLimit), verticalLimit)
        )
    }
}

private struct PDFKitView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.backgroundColor = .systemBackground
        pdfView.document = PDFDocument(url: url)
        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        if pdfView.document?.documentURL != url {
            pdfView.document = PDFDocument(url: url)
        }
    }
}

private struct FloatingCounterPanel: View {
    @ObservedObject var store: CountItemStore
    @State private var item: CountItem
    @State private var elapsedSecondsSinceLastCount = 0
    @State private var panelOffset = CGSize.zero
    @State private var savedPanelOffset = CGSize.zero
    let onUpdate: (CountItem) -> Void
    let onClose: () -> Void

    private let minCount = 0
    private let maxCount = 9999
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(item: CountItem, store: CountItemStore, onUpdate: @escaping (CountItem) -> Void, onClose: @escaping () -> Void) {
        _item = State(initialValue: item)
        self.store = store
        self.onUpdate = onUpdate
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                Button {
                    onClose()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }

            Text(String(format: "%04d", item.count))
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .monospacedDigit()

            Text("距离上次计数：\(elapsedSecondsSinceLastCount) 秒")
                .font(.caption)
                .foregroundColor(.secondary)

            HStack(spacing: 24) {
                Button {
                    decrementCount()
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 34))
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)

                Button {
                    incrementCount()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 58))
                        .foregroundColor(.green)
                }
                .buttonStyle(.plain)

                Button {
                    resetCount()
                } label: {
                    Image(systemName: "arrow.counterclockwise.circle.fill")
                        .font(.system(size: 34))
                        .foregroundColor(.blue)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .frame(width: 230)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: .black.opacity(0.22), radius: 12, x: 0, y: 6)
        .offset(panelOffset)
        .gesture(
            DragGesture()
                .onChanged { value in
                    panelOffset = CGSize(
                        width: savedPanelOffset.width + value.translation.width,
                        height: savedPanelOffset.height + value.translation.height
                    )
                }
                .onEnded { _ in
                    savedPanelOffset = panelOffset
                }
        )
        .onReceive(timer) { _ in
            elapsedSecondsSinceLastCount += 1
        }
    }

    private func incrementCount() {
        guard item.count < maxCount else { return }
        item.count += 1
        saveCurrentItem()
    }

    private func decrementCount() {
        guard item.count > minCount else { return }
        item.count -= 1
        saveCurrentItem()
    }

    private func resetCount() {
        item.count = minCount
        saveCurrentItem()
    }

    private func saveCurrentItem() {
        elapsedSecondsSinceLastCount = 0
        store.updateItem(item)
        onUpdate(item)
    }
}
