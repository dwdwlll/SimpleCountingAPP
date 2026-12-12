# watchOS 计数同步开发计划

## 目标

为 SimpleCountingAPP 增加 watchOS 联动能力：当 iPhone 或 iPad 当前处于计数过程中，用户打开 Apple Watch 上的同 App 时，手表自动显示当前计数项目，并支持在手表上完成加、减、重置和查看距离上次计数时间。

## 产品原则

- iPhone/iPad 仍是计数数据的主数据源。
- Watch 侧不直接读写 iOS `UserDefaults`，避免离线分叉和同步冲突。
- Guest 模式继续可用；同步只发生在用户自己的配对设备之间，不引入后端依赖。
- Watch 侧界面保持简单：项目名称、计数值、加号、减号、重置、距离上次计数时间。
- 如果手机不可达，Watch 显示最近一次同步状态和清晰提示，不静默失败。

## 技术方案

使用 Apple `WatchConnectivity` 框架连接 iOS/iPadOS App 和 watchOS App。

- iOS/iPadOS 侧维护当前活跃计数项目快照。
- `CountingView` 进入时设置 active counter。
- 每次加、减、重置后，iOS 侧更新 `CountItemStore`，再推送最新快照到 Watch。
- Watch 侧按钮操作通过 `WCSession.sendMessage` 发回 iOS，由 iOS 执行真实计数变更。
- iOS 不在线或不可达时，Watch 可展示 `updateApplicationContext` 提供的最后状态，但不做本地持久化写入。

## 共享数据模型

建议新增共享轻量模型，例如 `ActiveCounterSnapshot`：

```swift
struct ActiveCounterSnapshot: Codable {
    let id: UUID
    let name: String
    let count: Int
    let elapsedSecondsSinceLastCount: Int
    let updatedAt: Date
}
```

Watch 操作消息建议包含：

```swift
enum CounterWatchAction: String, Codable {
    case increment
    case decrement
    case reset
}
```

## 开发步骤

1. 新增 watchOS App target。
   - 创建 Watch App。
   - 配置 bundle id 和 iOS App 关联。
   - 抽出共享模型到 iOS 和 Watch 都能编译的文件组。

2. iOS 侧新增 `WatchCounterSyncManager`。
   - 初始化并激活 `WCSession`。
   - 持有当前 active counter snapshot。
   - 提供 `publish(snapshot:)`。
   - 处理 Watch 发来的 `increment/decrement/reset` 消息。
   - 操作落点仍调用 `CountItemStore.updateItem(_:)`。

3. 接入现有计数页。
   - `CountingView` 出现时发布当前 item。
   - 加、减、重置后发布最新 snapshot。
   - 页面退出时可保留最近 active counter，方便 Watch 打开时继续显示最近项目。

4. Watch 侧实现简约计数页。
   - 项目名称一行或两行。
   - 大号计数显示。
   - 加号主按钮更大，减号较小。
   - 重置按钮和距离上次计数时间。
   - 不可达时展示“等待手机同步”或“手机未连接”。

5. 同步与冲突处理。
   - iOS 为单一写入源。
   - Watch 操作发送后先进入短暂 pending 状态。
   - 收到 iOS 返回的新 snapshot 后刷新 UI。
   - 如果发送失败，显示可见错误状态。

6. 验证。
   - iPhone/iPad 正在计数时打开 Watch，自动显示当前项目。
   - Watch 加、减、重置后 iPhone/iPad 页面立即更新。
   - iPhone/iPad App 后台时，Watch 至少能展示最近状态。
   - Guest 模式下不调用后端，仍能同步到配对 Watch。
   - 未连接时有明确提示。

## 风险和限制

- Watch 即时操作依赖 iPhone/iPad 可达；不可达时只能显示最后同步状态。
- 如果未来支持 iPad 和 iPhone 同时活跃，需要定义“当前计数设备”的优先级。
- watchOS target 会带来签名、bundle id、scheme 和 CI/build 配置变更，需要单独验证。
- 模拟器可以验证基础 UI 和消息结构，但真实 Watch 连接体验仍需要真机测试。

## 推荐先做范围

第一版只做一个当前活跃计数项目的同步，不做 Watch 侧项目列表，也不做 PDF 阅读联动。这样最贴合编织时的手表使用场景，开发风险也最小。
