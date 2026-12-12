//
//  CountItemStore.swift
//  SimpleCountingAPP
//
//  Created on 2026-01-04.
//

import Foundation
import SwiftUI

class CountItemStore: ObservableObject {
    @Published private(set) var projects: [CountProject] = []
    @Published private(set) var activeProjectId: UUID?
    @Published private(set) var activeItemId: UUID?
    @Published private(set) var canUndoDeletion = false
    @Published private(set) var deletionNotice: String?

    private enum PendingDeletion {
        case counter(projectId: UUID, index: Int, item: CountItem)
        case project(index: Int, project: CountProject)
    }

    private var pendingDeletion: PendingDeletion?
    private var replacementProjectId: UUID?
    private var resetItems: [UUID: CountItem] = [:]

    private let projectsKeyPrefix = "countProjects"
    private let legacyItemsKeyPrefix = "countItems"
    private let activeProjectKeyPrefix = "activeProject"
    private let activeItemKeyPrefix = "activeCounter"
    private let nextProjectIndexKeyPrefix = "nextProjectIndex"

    private var currentUserId: String?
    private let defaults: UserDefaults

    var activeProject: CountProject? {
        projects.first { $0.id == activeProjectId }
    }

    var counters: [CountItem] {
        activeProject?.counters ?? []
    }

    var activeItem: CountItem? {
        guard let activeItemId else { return nil }
        return activeProject?.counters.first { $0.id == activeItemId }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func setCurrentUser(_ userId: String?) {
        guard currentUserId != userId else { return }
        currentUserId = userId
        pendingDeletion = nil
        replacementProjectId = nil
        resetItems = [:]
        canUndoDeletion = false
        deletionNotice = nil
        loadProjects()
        restoreSelection()
    }

    func ensureActiveProject() {
        guard currentUserId != nil else { return }
        if projects.isEmpty {
            _ = createProject()
            return
        }

        if activeProject == nil {
            selectProject(projects[0].id)
        } else if activeItem == nil, let first = activeProject?.counters.first {
            activeItemId = first.id
            persistSelection()
        }
    }

    @discardableResult
    func createProject() -> CountProject {
        guard let currentUserId else {
            preconditionFailure("Select a storage identity before creating projects")
        }

        let key = "\(nextProjectIndexKeyPrefix).\(currentUserId)"
        let existingMaximum = projects.compactMap { project -> Int? in
            guard project.name.hasPrefix("Project") else { return nil }
            return Int(project.name.dropFirst("Project".count))
        }.max() ?? 0
        let index = max(defaults.integer(forKey: key), existingMaximum) + 1
        defaults.set(index, forKey: key)

        let project = CountProject(name: "Project\(index)")
        projects.append(project)
        saveProjects()
        selectProject(project.id)
        return project
    }

    func selectProject(_ id: UUID) {
        guard let project = projects.first(where: { $0.id == id }) else { return }
        let previousItemId = activeItemId
        activeProjectId = id

        if let previousItemId, project.counters.contains(where: { $0.id == previousItemId }) {
            activeItemId = previousItemId
        } else {
            activeItemId = project.counters.first?.id
        }
        persistSelection()
    }

    func selectItem(_ id: UUID) {
        guard let project = projects.first(where: { $0.counters.contains { $0.id == id } }) else { return }
        activeProjectId = project.id
        activeItemId = id
        persistSelection()
    }

    func item(withId id: UUID) -> CountItem? {
        for project in projects {
            if let item = project.counters.first(where: { $0.id == id }) {
                return item
            }
        }
        return nil
    }

    func defaultCounterName(in projectId: UUID? = nil) -> String {
        let project = projectId.flatMap { id in projects.first { $0.id == id } } ?? activeProject
        guard let project else { return "部位1" }

        let prefix = "部位"
        let existingIndexes = project.counters.compactMap { item -> Int? in
            guard item.name.hasPrefix(prefix) else { return nil }
            return Int(item.name.dropFirst(prefix.count))
        }
        var index = max(existingIndexes.max() ?? 0, project.counters.count) + 1
        let existingNames = Set(project.counters.map(\.name))
        while existingNames.contains("\(prefix)\(index)") {
            index += 1
        }
        return "\(prefix)\(index)"
    }

    @discardableResult
    func addCounter(name: String, to projectId: UUID? = nil) -> CountItem? {
        guard let targetId = projectId ?? activeProjectId,
              let projectIndex = projects.firstIndex(where: { $0.id == targetId }) else {
            return nil
        }

        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? defaultCounterName(in: targetId) : trimmed
        let item = CountItem(name: finalName)
        var project = projects[projectIndex]
        project.counters.append(item)
        projects[projectIndex] = project
        saveProjects()

        activeProjectId = targetId
        activeItemId = item.id
        persistSelection()
        return item
    }

    func renameProject(_ id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = projects.firstIndex(where: { $0.id == id }) else { return }
        var project = projects[index]
        project.name = trimmed
        projects[index] = project
        saveProjects()
    }

    func renameCounter(_ id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let location = locateCounter(id) else { return }
        var project = projects[location.project]
        project.counters[location.item].name = trimmed
        projects[location.project] = project

        if var previous = resetItems[id] {
            previous.name = trimmed
            resetItems[id] = previous
        }
        saveProjects()
    }

    func deleteCounter(_ id: UUID) {
        guard let location = locateCounter(id) else { return }
        let projectId = projects[location.project].id
        var project = projects[location.project]
        let removed = project.counters.remove(at: location.item)
        projects[location.project] = project
        resetItems[id] = nil

        if activeItemId == id {
            activeItemId = projects[location.project].counters.first?.id
            persistSelection()
        }

        pendingDeletion = .counter(projectId: projectId, index: location.item, item: removed)
        replacementProjectId = nil
        updateDeletionState(notice: "已删除部位「\(removed.name)」")
        saveProjects()
    }

    func deleteProject(_ id: UUID) {
        guard let index = projects.firstIndex(where: { $0.id == id }) else { return }
        let removed = projects.remove(at: index)
        for counter in removed.counters {
            resetItems[counter.id] = nil
        }

        let wasActive = activeProjectId == id
        replacementProjectId = nil

        if wasActive {
            if projects.isEmpty {
                let replacement = createProject()
                replacementProjectId = replacement.id
            } else {
                selectProject(projects[min(index, projects.count - 1)].id)
            }
        }

        pendingDeletion = .project(index: index, project: removed)
        updateDeletionState(notice: "已删除项目「\(removed.name)」")
        saveProjects()
    }

    func perform(_ action: CounterWatchAction, on id: UUID) {
        guard let location = locateCounter(id) else { return }
        var project = projects[location.project]
        var item = project.counters[location.item]
        let previous = item

        switch action {
        case .increment:
            guard item.count < 9999 else { return }
            item.count += 1
        case .decrement:
            guard item.count > 0 else { return }
            item.count -= 1
        case .reset:
            guard item.count != 0 else { return }
            item.count = 0
        }

        item.lastOperationAt = Date()
        project.counters[location.item] = item
        projects[location.project] = project
        resetItems[id] = action == .reset ? previous : nil
        activeProjectId = project.id
        activeItemId = id
        persistSelection()
        saveProjects()
    }

    func updateItem(_ item: CountItem) {
        guard let location = locateCounter(item.id) else { return }
        var project = projects[location.project]
        var updated = item
        let previous = project.counters[location.item]

        if updated.count != previous.count {
            updated.lastOperationAt = Date()
            resetItems[item.id] = nil
        } else if updated.lastOperationAt == nil {
            updated.lastOperationAt = previous.lastOperationAt
        }

        project.counters[location.item] = updated
        projects[location.project] = project
        activeProjectId = project.id
        activeItemId = item.id
        persistSelection()
        saveProjects()
    }

    func canUndoReset(_ id: UUID) -> Bool {
        resetItems[id] != nil
    }

    func undoReset(_ id: UUID) {
        guard let previous = resetItems.removeValue(forKey: id), let location = locateCounter(id) else { return }
        var project = projects[location.project]
        project.counters[location.item] = previous
        projects[location.project] = project
        saveProjects()
    }

    func undoDeletion() {
        guard let pendingDeletion else { return }

        switch pendingDeletion {
        case .counter(let projectId, let index, let item):
            guard let projectIndex = projects.firstIndex(where: { $0.id == projectId }) else { break }
            var project = projects[projectIndex]
            project.counters.insert(item, at: min(index, project.counters.count))
            projects[projectIndex] = project
            activeProjectId = projectId
            activeItemId = item.id
            persistSelection()

        case .project(let index, let project):
            if let replacementProjectId,
               let replacementIndex = projects.firstIndex(where: { $0.id == replacementProjectId }),
               projects[replacementIndex].counters.isEmpty {
                projects.remove(at: replacementIndex)
            }
            projects.insert(project, at: min(index, projects.count))
            selectProject(project.id)
        }

        self.pendingDeletion = nil
        replacementProjectId = nil
        canUndoDeletion = false
        deletionNotice = nil
        saveProjects()
    }

    private func locateCounter(_ id: UUID) -> (project: Int, item: Int)? {
        for (projectIndex, project) in projects.enumerated() {
            if let itemIndex = project.counters.firstIndex(where: { $0.id == id }) {
                return (projectIndex, itemIndex)
            }
        }
        return nil
    }

    private func loadProjects() {
        guard let projectsKey else {
            projects = []
            return
        }

        if let data = defaults.data(forKey: projectsKey),
           let decoded = try? JSONDecoder().decode([CountProject].self, from: data) {
            projects = decoded
            return
        }

        if let legacyItemsKey, let data = defaults.data(forKey: legacyItemsKey),
           let legacyItems = try? JSONDecoder().decode([CountItem].self, from: data) {
            projects = legacyItems.map { item in
                CountProject(
                    id: item.id,
                    name: item.name,
                    counters: [
                        CountItem(name: "部位1", count: item.count, lastOperationAt: item.lastOperationAt)
                    ]
                )
            }
            saveProjects()
            return
        }

        projects = []
    }

    private func restoreSelection() {
        guard !projects.isEmpty else {
            activeProjectId = nil
            activeItemId = nil
            return
        }

        let savedProjectId = activeProjectKey.flatMap { defaults.string(forKey: $0) }.flatMap(UUID.init)
        let savedItemId = activeItemKey.flatMap { defaults.string(forKey: $0) }.flatMap(UUID.init)
        let legacyProjectId = savedProjectId == nil ? savedItemId : nil

        let project = projects.first { $0.id == savedProjectId }
            ?? projects.first { $0.id == legacyProjectId }
            ?? projects[0]

        activeProjectId = project.id
        if let savedItemId, project.counters.contains(where: { $0.id == savedItemId }) {
            activeItemId = savedItemId
        } else {
            activeItemId = project.counters.first?.id
        }
        persistSelection()
    }

    private func saveProjects() {
        guard let projectsKey, let encoded = try? JSONEncoder().encode(projects) else { return }
        defaults.set(encoded, forKey: projectsKey)
    }

    private func persistSelection() {
        guard let currentUserId else { return }

        if let activeProjectId {
            defaults.set(activeProjectId.uuidString, forKey: "\(activeProjectKeyPrefix).\(currentUserId)")
        } else {
            defaults.removeObject(forKey: "\(activeProjectKeyPrefix).\(currentUserId)")
        }

        if let activeItemId {
            defaults.set(activeItemId.uuidString, forKey: "\(activeItemKeyPrefix).\(currentUserId)")
        } else {
            defaults.removeObject(forKey: "\(activeItemKeyPrefix).\(currentUserId)")
        }
    }

    private func updateDeletionState(notice: String) {
        deletionNotice = notice
        canUndoDeletion = true
    }

    private var projectsKey: String? {
        currentUserId.map { "\(projectsKeyPrefix).\($0)" }
    }

    private var legacyItemsKey: String? {
        currentUserId.map { "\(legacyItemsKeyPrefix).\($0)" }
    }

    private var activeProjectKey: String? {
        currentUserId.map { "\(activeProjectKeyPrefix).\($0)" }
    }

    private var activeItemKey: String? {
        currentUserId.map { "\(activeItemKeyPrefix).\($0)" }
    }
}
