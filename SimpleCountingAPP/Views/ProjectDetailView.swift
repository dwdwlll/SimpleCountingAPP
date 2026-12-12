//
//  ProjectDetailView.swift
//  SimpleCountingAPP
//
//  Created on 2026-11-08.
//

import SwiftUI

struct ProjectDetailView: View {
    let project: CountProject
    @ObservedObject var store: CountItemStore
    @ObservedObject var skinStore: SkinStore
    let onAddCounter: () -> Void
    let onFocusCounter: (CountItem) -> Void
    let onRenameCounter: (CountItem) -> Void
    let onDeleteCounter: (CountItem) -> Void

    private var skin: CounterSkin {
        skinStore.selectedSkin
    }

    var body: some View {
        ZStack {
            skin.color(from: skin.backgroundColor)
                .ignoresSafeArea()

            if project.counters.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        summary

                        ForEach(project.counters) { item in
                            PartCounterCard(
                                item: item,
                                skin: skin,
                                onIncrement: { store.perform(.increment, on: item.id) },
                                onDecrement: { store.perform(.decrement, on: item.id) },
                                onFocus: { onFocusCounter(item) },
                                onRename: { onRenameCounter(item) },
                                onDelete: { onDeleteCounter(item) }
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.inline)
        .tint(skin.color(from: skin.primaryColor))
        .toolbarBackground(skin.color(from: skin.backgroundColor), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(skin.usesDarkBackground ? .dark : .light, for: .navigationBar)
    }

    private var summary: some View {
        HStack(spacing: 8) {
            Text("\(project.counters.count) 个部位")
            Text("·")
            Text("合计 \(project.totalCount)")
            Spacer(minLength: 0)
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(skin.color(from: skin.secondaryColor))
        .padding(.horizontal, 4)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(skin.color(from: skin.secondaryColor))

            VStack(spacing: 6) {
                Text("还没有部位计数")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(skin.color(from: skin.textColor))
                Text("点击右上角 + 新建部位计数")
                    .font(.subheadline)
                    .foregroundStyle(skin.color(from: skin.secondaryColor))
            }

            Button(action: onAddCounter) {
                Label("新建部位计数", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .padding(.horizontal, 20)
                    .frame(height: 46)
            }
            .buttonStyle(.borderedProminent)
            .tint(skin.color(from: skin.primaryColor))
        }
        .padding(32)
        .frame(maxWidth: 420)
    }
}

private struct PartCounterCard: View {
    let item: CountItem
    let skin: CounterSkin
    let onIncrement: () -> Void
    let onDecrement: () -> Void
    let onFocus: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Button(action: onFocus) {
                    HStack(spacing: 6) {
                        Text(item.name)
                            .font(.headline)
                            .lineLimit(1)
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.caption2)
                            .opacity(0.55)
                    }
                    .foregroundStyle(skin.color(from: skin.textColor))
                    .frame(minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("打开\(item.name)大屏计数")

                Spacer(minLength: 0)

                HStack(spacing: 0) {
                    Button(action: onRename) {
                        Image(systemName: "pencil")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(skin.color(from: skin.secondaryColor))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("重命名\(item.name)")

                    Menu {
                        Button {
                            onRename()
                        } label: {
                            Label("重命名", systemImage: "pencil")
                        }

                        Button(role: .destructive) {
                            onDelete()
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(skin.color(from: skin.secondaryColor))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("管理\(item.name)")
                }
            }

            HStack(spacing: 10) {
                counterButton(
                    systemName: "minus" + skin.counterSymbolSuffix,
                    color: skin.decrementColor,
                    size: 54,
                    action: onDecrement
                )
                .disabled(item.count == 0)
                .opacity(item.count == 0 ? 0.4 : 1)

                VStack(spacing: 4) {
                    Text(String(format: "%04d", item.count))
                        .font(font(for: skin.fontStyle, size: 44))
                        .monospacedDigit()
                        .foregroundStyle(skin.color(from: skin.textColor))
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)

                    elapsedText
                }
                .frame(maxWidth: .infinity)

                counterButton(
                    systemName: "plus" + skin.counterSymbolSuffix,
                    color: skin.incrementColor,
                    size: 62,
                    action: onIncrement
                )
                .disabled(item.count >= 9999)
                .opacity(item.count >= 9999 ? 0.4 : 1)
            }
        }
        .padding(16)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(skin.color(from: skin.primaryColor).opacity(0.14), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 4)
    }

    @ViewBuilder
    private var elapsedText: some View {
        if let lastOperationAt = item.lastOperationAt {
            TimelineView(.periodic(from: Date(), by: 1)) { context in
                Text("距离上次操作：\(max(0, Int(context.date.timeIntervalSince(lastOperationAt)))) 秒")
                    .font(.caption)
                    .foregroundStyle(skin.color(from: skin.secondaryColor))
                    .monospacedDigit()
            }
        } else {
            Text("尚未开始计数")
                .font(.caption)
                .foregroundStyle(skin.color(from: skin.secondaryColor))
        }
    }

    private var cardBackground: Color {
        skin.usesDarkBackground ? Color.white.opacity(0.08) : Color.white.opacity(0.78)
    }

    private func counterButton(
        systemName: String,
        color: String,
        size: CGFloat,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.45, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(skin.color(from: color), in: Circle())
        }
        .buttonStyle(.plain)
    }

    private func font(for style: FontStyle, size: CGFloat) -> Font {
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
}
