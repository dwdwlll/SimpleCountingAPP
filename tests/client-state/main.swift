import Foundation
import Combine

let suite = "SimpleCountingAPP.tests.\(UUID().uuidString)"
let defaults = UserDefaults(suiteName: suite)!
defer { defaults.removePersistentDomain(forName: suite) }

let auth = AuthState(defaults: defaults)
assert(auth.isAuthenticated && auth.isGuest && auth.storageUserId == "guest")

let store = CountItemStore(defaults: defaults)
store.setCurrentUser(auth.storageUserId)
store.ensureActiveProject()
assert(store.projects.count == 1)
assert(store.activeProject?.name == "Project1")
assert(store.counters.isEmpty)
assert(store.defaultCounterName() == "部位1")

let first = store.addCounter(name: "  围巾\n")!
let second = store.addCounter(name: "帽子")!
let third = store.addCounter(name: "毛衣")!
assert(first.name == "围巾")
assert(store.projects.count == 1 && store.counters.count == 3)
assert(store.activeItem?.id == third.id)
assert(store.defaultCounterName() == "部位4")

store.perform(.decrement, on: first.id)
assert(store.counters[0].count == 0 && store.counters[0].lastOperationAt == nil)
store.perform(.increment, on: first.id)
let operatedAt = store.counters[0].lastOperationAt
assert(store.counters[0].count == 1 && operatedAt != nil)
assert(store.activeItemId == first.id)

let restored = CountItemStore(defaults: defaults)
restored.setCurrentUser("guest")
assert(restored.projects.count == 1)
assert(restored.counters[0].lastOperationAt == operatedAt && restored.counters[0].count == 1)
assert(restored.activeItemId == first.id)

store.perform(.reset, on: first.id)
assert(store.counters[0].count == 0 && store.canUndoReset(first.id))
store.undoReset(first.id)
assert(store.counters[0].count == 1 && store.counters[0].lastOperationAt == operatedAt)

store.perform(.reset, on: first.id)
store.perform(.increment, on: first.id)
assert(!store.canUndoReset(first.id))

store.renameCounter(first.id, to: "  左前片  ")
assert(store.item(withId: first.id)?.name == "左前片")
store.perform(.reset, on: first.id)
store.renameCounter(first.id, to: "前片")
store.undoReset(first.id)
assert(store.item(withId: first.id)?.name == "前片")
assert(store.item(withId: first.id)?.count == 1)

store.deleteCounter(second.id)
assert(store.counters.map(\.id) == [first.id, third.id] && store.canUndoDeletion)
assert(store.deletionNotice == "已删除部位「帽子」")
store.undoDeletion()
assert(store.counters.map(\.id) == [first.id, second.id, third.id])
assert(store.activeItemId == second.id)

store.deleteCounter(first.id)
assert(store.counters.map(\.id) == [second.id, third.id])
store.undoDeletion()
assert(store.counters.map(\.id) == [first.id, second.id, third.id])
assert(store.activeItemId == first.id)

store.renameCounter(third.id, to: "左袖")
assert(store.item(withId: third.id)?.name == "左袖")

let renamedStore = CountItemStore(defaults: defaults)
renamedStore.setCurrentUser("guest")
assert(renamedStore.item(withId: first.id)?.name == "前片")
assert(renamedStore.item(withId: third.id)?.name == "左袖")

let user = User(id: "test-account", username: "测试", email: "test@example.com", avatarUrl: nil)
auth.login(token: "test-token", user: user)
assert(!auth.isGuest && AuthState(defaults: defaults).storageUserId == user.id)
store.setCurrentUser(auth.storageUserId)
store.ensureActiveProject()
assert(store.projects.count == 1 && store.activeProject?.name == "Project1")
assert(store.counters.isEmpty)
let accountCounter = store.addCounter(name: "账号部位")!
assert(store.counters.map(\.id) == [accountCounter.id])

auth.logout()
assert(auth.isGuest && auth.isAuthenticated && auth.token == nil)
assert(AuthState(defaults: defaults).isGuest)
store.setCurrentUser(auth.storageUserId)
assert(store.projects.count == 1 && store.counters.count == 3)
assert(store.counters.map(\.name) == ["前片", "帽子", "左袖"])

let legacyDate = Date(timeIntervalSince1970: 1_700_000_000)
let legacyItem = CountItem(name: "旧项目", count: 42, lastOperationAt: legacyDate)
let legacyData = try JSONEncoder().encode([legacyItem])
defaults.set(legacyData, forKey: "countItems.legacy-user")
let legacyStore = CountItemStore(defaults: defaults)
legacyStore.setCurrentUser("legacy-user")
assert(legacyStore.projects.count == 1)
assert(legacyStore.projects[0].id == legacyItem.id)
assert(legacyStore.projects[0].name == "旧项目")
assert(legacyStore.counters.count == 1)
assert(legacyStore.counters[0].name == "部位1")
assert(legacyStore.counters[0].count == 42)
assert(legacyStore.counters[0].lastOperationAt == legacyDate)

let legacyJSON = "{\"id\":\"\(UUID().uuidString)\",\"name\":\"旧项目\",\"count\":42}"
let decodedLegacy = try JSONDecoder().decode(CountItem.self, from: Data(legacyJSON.utf8))
assert(decodedLegacy.count == 42 && decodedLegacy.lastOperationAt == nil)

store.selectProject(store.projects[0].id)
var maximum = store.item(withId: first.id)!
maximum.count = 9999
store.updateItem(maximum)
let maximumDate = store.item(withId: first.id)?.lastOperationAt
store.perform(.increment, on: first.id)
assert(store.item(withId: first.id)?.count == 9999)
assert(store.item(withId: first.id)?.lastOperationAt == maximumDate)
print("PASS: guest startup, project/counter storage, identity isolation, legacy migration, operation timestamps, reset/deletion undo, counter limits")

store.setCurrentUser("quick-start")
store.ensureActiveProject()
assert(store.activeProject?.name == "Project1" && store.counters.isEmpty)
assert(store.defaultCounterName() == "部位1")
let part1 = store.addCounter(name: store.defaultCounterName())!
assert(part1.name == "部位1")
assert(store.defaultCounterName() == "部位2")
let part2 = store.addCounter(name: "袖口")!
assert(part2.name == "袖口")
assert(store.defaultCounterName() == "部位3")

let project2 = store.createProject()
assert(project2.name == "Project2" && store.activeProjectId == project2.id && store.counters.isEmpty)
let project2Counter = store.addCounter(name: "领口")!
assert(store.activeItemId == project2Counter.id)
store.selectProject(store.projects[0].id)
assert(store.activeProject?.name == "Project1" && store.counters.count == 2)
store.renameProject(project2.id, to: "外套")
assert(store.projects[1].name == "外套")

store.selectProject(project2.id)
store.deleteProject(project2.id)
assert(store.projects.count == 1 && store.activeProjectId == store.projects[0].id)
assert(store.deletionNotice == "已删除项目「外套」")
store.undoDeletion()
assert(store.projects.count == 2)
assert(store.projects[1].name == "外套")
assert(store.activeProjectId == project2.id)
assert(store.activeItemId == project2Counter.id)

store.deleteProject(project2.id)
store.deleteProject(store.projects[0].id)
assert(store.projects.count == 1)
assert(store.projects[0].name == "Project3" && store.activeProjectId == store.projects[0].id)
assert(store.counters.isEmpty)
store.undoDeletion()
assert(store.projects.count == 1)
assert(store.projects[0].name == "Project1")
assert(store.activeProjectId == store.projects[0].id)
assert(store.counters.count == 2)
assert(store.createProject().name == "Project4")

store.setCurrentUser("another-guest-test")
store.ensureActiveProject()
assert(store.activeProject?.name == "Project1")
assert(store.counters.isEmpty)
print("PASS: automatic projects, sequential counter names, active project restoration, rename, delete-last recovery, undo and account isolation")
