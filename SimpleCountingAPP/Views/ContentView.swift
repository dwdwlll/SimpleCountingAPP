import SwiftUI

struct ContentView: View {
    @StateObject private var store = CountItemStore()
    @StateObject private var skinStore = SkinStore()
    @StateObject private var pdfStore = PDFDocumentStore()
    @StateObject private var watchSyncManager = WatchCounterSyncManager()
    @EnvironmentObject var authState: AuthState
    @State private var showingProjects = false
    @State private var showingSkinShop = false
    @State private var showingProfile = false
    @State private var showingLibrary = false
    @State private var focusedCounter: CountItem?
    @State private var namePrompt: NamePrompt?
    @State private var nameDraft = ""
    @State private var nameFallback = ""

    var body: some View {
        ZStack(alignment: .leading) {
            NavigationStack {
                Group {
                    if let project = store.activeProject {
                        ProjectDetailView(
                            project: project,
                            store: store,
                            skinStore: skinStore,
                            onAddCounter: presentAddCounter,
                            onFocusCounter: { focusedCounter = $0 },
                            onRenameCounter: presentRenameCounter,
                            onDeleteCounter: { store.deleteCounter($0.id) }
                        )
                        .id(project.id)
                    } else {
                        ProgressView()
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { toggleProjects(true) } label: {
                            Image(systemName: "sidebar.left")
                        }
                        .accessibilityLabel("项目列表")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { presentAddCounter() } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("新建部位计数")
                        .disabled(store.activeProject == nil)
                    }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if store.canUndoDeletion && !showingProjects {
                        deletionNotice
                    }
                }
            }
            .disabled(showingProjects)
            .accessibilityHidden(showingProjects)

            if showingProjects {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .onTapGesture { toggleProjects(false) }
                    .accessibilityLabel("关闭项目列表")
                    .accessibilityAddTraits(.isButton)
                    .transition(.opacity)
                GeometryReader { geometry in
                    projectSidebar
                        .frame(width: min(340, geometry.size.width * 0.86))
                        .frame(maxHeight: .infinity)
                        .background(.regularMaterial)
                        .shadow(color: .black.opacity(0.15), radius: 16, x: 6)
                }
                .transition(.move(edge: .leading))
                .zIndex(1)
            }
        }
        .sheet(isPresented: $showingSkinShop) {
            SkinShopView(skinStore: skinStore, authState: authState)
        }
        .sheet(isPresented: $showingProfile) {
            ProfileView(authState: authState)
        }
        .sheet(isPresented: $showingLibrary) {
            PDFLibraryView(pdfStore: pdfStore, countStore: store, isPresented: $showingLibrary)
        }
        .sheet(item: $focusedCounter) { item in
            NavigationStack {
                CountingView(
                    item: item,
                    store: store,
                    skinStore: skinStore,
                    watchSyncManager: watchSyncManager
                )
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完成") { focusedCounter = nil }
                    }
                }
            }
        }
        .alert(
            namePrompt?.title ?? "",
            isPresented: Binding(
                get: { namePrompt != nil },
                set: { if !$0 { namePrompt = nil } }
            )
        ) {
            TextField("名称", text: $nameDraft)
            Button("取消", role: .cancel) { namePrompt = nil }
            Button(namePrompt?.confirmTitle ?? "保存") { commitNamePrompt() }
                .disabled(
                    !(namePrompt?.allowsEmptyName ?? true)
                        && nameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
        } message: {
            if namePrompt?.allowsEmptyName == true {
                Text("不修改名称时，默认使用「\(nameFallback)」。")
            }
        }
        .onAppear { configureStores() }
        .onDisappear { watchSyncManager.disconnect() }
    }

    private var projectSidebar: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("项目").font(.headline)
                    Text("\(store.projects.count) 个项目")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button { toggleProjects(false) } label: {
                    Image(systemName: "xmark").frame(width: 44, height: 44)
                }
                .accessibilityLabel("关闭项目列表")
            }
            .padding(.leading, 20)
            .padding(.trailing, 8)
            .padding(.top, 4)

            List {
                ForEach(store.projects) { project in
                    HStack(spacing: 8) {
                        Button {
                            store.selectProject(project.id)
                            toggleProjects(false)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: store.activeProjectId == project.id ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(store.activeProjectId == project.id ? Color.accentColor : Color.secondary)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(project.name)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                    Text("\(project.counters.count) 个部位 · 合计 \(project.totalCount)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Menu {
                            Button {
                                presentRenameProject(project)
                            } label: {
                                Label("重命名", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                deleteProject(project)
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("管理\(project.name)")
                    }
                    .swipeActions {
                        Button("删除", role: .destructive) { deleteProject(project) }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)

            if store.canUndoDeletion {
                deletionNotice
            }

            Divider()

            VStack(spacing: 4) {
                sidebarAction("新建项目", icon: "plus") {
                    store.createProject()
                    toggleProjects(false)
                }
                sidebarAction("图解", icon: "doc.richtext") { showingLibrary = true }
                sidebarAction("皮肤商城", icon: "paintbrush") { showingSkinShop = true }
                sidebarAction(authState.isGuest ? "游客与账号" : "个人信息", icon: "person.crop.circle") {
                    showingProfile = true
                }
            }
            .padding(12)
        }
        .accessibilityAction(.escape) { toggleProjects(false) }
    }

    private var deletionNotice: some View {
        HStack {
            Text(store.deletionNotice ?? "已删除")
                .font(.subheadline)
                .lineLimit(1)
            Spacer()
            Button("撤销") { store.undoDeletion() }.font(.subheadline.bold())
        }
        .padding()
        .background(.regularMaterial)
    }

    private func sidebarAction(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggleProjects(_ visible: Bool) {
        withAnimation(.easeInOut(duration: 0.22)) { showingProjects = visible }
    }

    private func deleteProject(_ project: CountProject) {
        store.deleteProject(project.id)
        store.ensureActiveProject()
    }

    private func configureStores() {
        let userId = authState.storageUserId
        store.setCurrentUser(userId)
        skinStore.setCurrentUser(userId)
        pdfStore.setCurrentUser(userId)
        store.ensureActiveProject()
        watchSyncManager.configure(countStore: store)
    }

    private func presentAddCounter() {
        guard store.activeProject != nil else { return }
        nameFallback = store.defaultCounterName()
        nameDraft = nameFallback
        namePrompt = .newCounter
    }

    private func presentRenameProject(_ project: CountProject) {
        nameFallback = project.name
        nameDraft = project.name
        namePrompt = .renameProject(project.id)
    }

    private func presentRenameCounter(_ item: CountItem) {
        nameFallback = item.name
        nameDraft = item.name
        namePrompt = .renameCounter(item.id)
    }

    private func commitNamePrompt() {
        guard let prompt = namePrompt else { return }
        let trimmed = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName = trimmed.isEmpty ? nameFallback : trimmed
        namePrompt = nil

        switch prompt {
        case .newCounter:
            store.addCounter(name: resolvedName)
        case .renameProject(let id):
            guard !trimmed.isEmpty else { return }
            store.renameProject(id, to: trimmed)
        case .renameCounter(let id):
            guard !trimmed.isEmpty else { return }
            store.renameCounter(id, to: trimmed)
        }
    }

    private enum NamePrompt {
        case newCounter
        case renameProject(UUID)
        case renameCounter(UUID)

        var title: String {
            switch self {
            case .newCounter:
                return "新建部位计数"
            case .renameProject:
                return "重命名项目"
            case .renameCounter:
                return "重命名部位"
            }
        }

        var confirmTitle: String {
            switch self {
            case .newCounter:
                return "创建"
            case .renameProject, .renameCounter:
                return "保存"
            }
        }

        var allowsEmptyName: Bool {
            if case .newCounter = self { return true }
            return false
        }
    }
}
