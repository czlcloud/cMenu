import SwiftUI
import UniformTypeIdentifiers

// MARK: - Main Window

struct MainWindow: View {
    @StateObject private var store = MenuConfigStore()
    @State private var selectedTab = MenuCategory.newFile

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(MenuCategory.allCases, id: \.self) { cat in
                    Button { selectedTab = cat } label: {
                        VStack(spacing: 4) {
                            Image(systemName: cat.iconName).font(.system(size: 14))
                            Text(cat.displayName).font(.system(size: 10))
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(selectedTab == cat ? Color.accentColor.opacity(0.1) : Color.clear)
                        .foregroundColor(selectedTab == cat ? .accentColor : .secondary)
                        .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8).padding(.top, 4)
            Divider()

            switch selectedTab {
            case .newFile:    NewFileTabView(store: store)
            case .sendTo:     SendToTabView(store: store)
            case .favorites:  FavoritesTabView(store: store)
            case .quickAction: QuickActionTabView(store: store)
            case .context:    ContextTabView(store: store)
            }
        }
        .frame(minWidth: 720, minHeight: 500)
        .onAppear { store.loadAll() }
    }
}

// MARK: - Row

struct ListRow: View {
    let name: String; let subtitle: String; let isEnabled: Bool
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(isEnabled ? Color.green : Color.secondary.opacity(0.4)).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.system(size: 12, weight: .medium)).lineLimit(1)
                Text(subtitle).font(.system(size: 10)).foregroundColor(.secondary).lineLimit(1)
            }
            Spacer()
        }
        .padding(.vertical, 3).padding(.horizontal, 8)
        .background(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
        .opacity(isEnabled ? 1.0 : 0.5)
    }
}

// MARK: - Drag Reorder Delegate

struct DragDropDelegate<Item: Identifiable>: DropDelegate where Item.ID == UUID {
    let item: Item
    let items: [Item]
    @Binding var dragged: Item?
    let onMove: (IndexSet, Int) -> Void

    func dropUpdated(info: DropInfo) -> DropProposal { DropProposal(operation: .move) }
    func performDrop(info: DropInfo) -> Bool { dragged = nil; return true }

    func dropEntered(info: DropInfo) {
        guard let dragged, dragged.id != item.id else { return }
        guard let fromIdx = items.firstIndex(where: { $0.id == dragged.id }),
              let toIdx = items.firstIndex(where: { $0.id == item.id }),
              fromIdx != toIdx else { return }
        onMove(IndexSet(integer: fromIdx), toIdx > fromIdx ? toIdx + 1 : toIdx)
    }
}

// MARK: - New File Tab

struct NewFileTabView: View {
    @ObservedObject var store: MenuConfigStore
    @State private var selectedID: UUID?
    @State private var showAdd = false
    @State private var dragged: NewFileItem?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.newFiles) { item in
                            ListRow(name: item.fileName, subtitle: "Template", isEnabled: item.isEnabled, isSelected: selectedID == item.id)
                                .contentShape(Rectangle()).onTapGesture { selectedID = item.id }
                                .onDrag { dragged = item; return NSItemProvider(object: item.id.uuidString as NSString) }
                                .onDrop(of: [.text], delegate: DragDropDelegate(item: item, items: store.newFiles, dragged: $dragged, onMove: store.moveNewFiles))
                        }
                    }
                }
                HStack {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                    Button {
                        if let id = selectedID, let item = store.newFiles.first(where: { $0.id == id }), !item.isBuiltin {
                            store.deleteNewFile(item); selectedID = nil
                        }
                    } label: { Image(systemName: "trash") }
                    .disabled(selectedID == nil || store.newFiles.first(where: { $0.id == selectedID })?.isBuiltin == true)
                    Spacer()
                }.padding(8).buttonStyle(.plain)
            }
            .frame(width: 260)
            Divider()
            if let id = selectedID, let item = store.newFiles.first(where: { $0.id == id }) {
                NewFileEditor(item: item, store: store).id(id)
            } else {
                Text(L10n.selectItem).foregroundColor(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showAdd) { NewFileEditSheet(store: store, onDone: { showAdd = false }) }
    }
}

// MARK: - Send To Tab

struct SendToTabView: View {
    @ObservedObject var store: MenuConfigStore
    @State private var selectedID: UUID?
    @State private var showAdd = false
    @State private var dragged: SendToItem?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.sendToItems) { item in
                            ListRow(name: item.name, subtitle: item.targetPath, isEnabled: item.isEnabled, isSelected: selectedID == item.id)
                                .contentShape(Rectangle()).onTapGesture { selectedID = item.id }
                                .onDrag { dragged = item; return NSItemProvider(object: item.id.uuidString as NSString) }
                                .onDrop(of: [.text], delegate: DragDropDelegate(item: item, items: store.sendToItems, dragged: $dragged, onMove: store.moveSendTo))
                        }
                    }
                }
                HStack {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                    Button {
                        if let id = selectedID, let item = store.sendToItems.first(where: { $0.id == id }), !item.isBuiltin {
                            store.deleteSendTo(item); selectedID = nil
                        }
                    } label: { Image(systemName: "trash") }
                    .disabled(selectedID == nil || store.sendToItems.first(where: { $0.id == selectedID })?.isBuiltin == true)
                    Spacer()
                }.padding(8).buttonStyle(.plain)
            }
            .frame(width: 260)
            Divider()
            if let id = selectedID, let item = store.sendToItems.first(where: { $0.id == id }) {
                SendToEditor(item: item, store: store).id(id)
            } else {
                Text(L10n.selectItem).foregroundColor(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showAdd) { SendToEditSheet(store: store, onDone: { showAdd = false }) }
    }
}

// MARK: - Favorites Tab

struct FavoritesTabView: View {
    @ObservedObject var store: MenuConfigStore
    @State private var selectedID: UUID?
    @State private var showAdd = false
    @State private var dragged: FavoriteItem?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.favorites) { item in
                            ListRow(name: item.name, subtitle: item.actionType.rawValue, isEnabled: item.isEnabled, isSelected: selectedID == item.id)
                                .contentShape(Rectangle()).onTapGesture { selectedID = item.id }
                                .onDrag { dragged = item; return NSItemProvider(object: item.id.uuidString as NSString) }
                                .onDrop(of: [.text], delegate: DragDropDelegate(item: item, items: store.favorites, dragged: $dragged, onMove: store.moveFavorites))
                        }
                    }
                }
                HStack {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                    Button {
                        if let id = selectedID, let item = store.favorites.first(where: { $0.id == id }), !item.isBuiltin {
                            store.deleteFavorite(item); selectedID = nil
                        }
                    } label: { Image(systemName: "trash") }
                    .disabled(selectedID == nil || store.favorites.first(where: { $0.id == selectedID })?.isBuiltin == true)
                    Spacer()
                }.padding(8).buttonStyle(.plain)
            }
            .frame(width: 260)
            Divider()
            if let id = selectedID, let item = store.favorites.first(where: { $0.id == id }) {
                FavoriteEditor(item: item, store: store).id(id)
            } else {
                Text(L10n.selectItem).foregroundColor(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showAdd) { FavoriteEditSheet(store: store, onDone: { showAdd = false }) }
    }
}

// MARK: - Quick Action Tab

struct QuickActionTabView: View {
    @ObservedObject var store: MenuConfigStore
    @State private var selectedID: UUID?
    @State private var showAdd = false
    @State private var dragged: ServiceItem?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.quickActions) { item in
                            ListRow(name: item.name, subtitle: item.fileTypeDisplay, isEnabled: item.isEnabled, isSelected: selectedID == item.id)
                                .contentShape(Rectangle()).onTapGesture { selectedID = item.id }
                                .onDrag { dragged = item; return NSItemProvider(object: item.id.uuidString as NSString) }
                                .onDrop(of: [.text], delegate: DragDropDelegate(item: item, items: store.quickActions, dragged: $dragged, onMove: store.moveQuickActions))
                        }
                    }
                }
                HStack {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                    Button {
                        if let id = selectedID, let item = store.quickActions.first(where: { $0.id == id }), !item.isBuiltin {
                            store.deleteQuickAction(item); selectedID = nil
                        }
                    } label: { Image(systemName: "trash") }
                    .disabled(selectedID == nil || store.quickActions.first(where: { $0.id == selectedID })?.isBuiltin == true)
                    Spacer()
                }.padding(8).buttonStyle(.plain)
            }
            .frame(width: 260)
            Divider()
            if let id = selectedID, let item = store.quickActions.first(where: { $0.id == id }) {
                QuickActionEditor(item: item, store: store).id(id)
            } else {
                Text(L10n.selectItem).foregroundColor(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showAdd) { QuickActionEditSheet(store: store, onDone: { showAdd = false }) }
    }
}

// MARK: - Context Menu Tab

struct ContextTabView: View {
    @ObservedObject var store: MenuConfigStore
    @State private var selectedID: UUID?
    @State private var showAdd = false
    @State private var dragged: ServiceItem?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.contextItems) { item in
                            ListRow(name: item.name, subtitle: item.fileTypes.isEmpty ? "All" : item.fileTypeDisplay, isEnabled: item.isEnabled, isSelected: selectedID == item.id)
                                .contentShape(Rectangle()).onTapGesture { selectedID = item.id }
                                .onDrag { dragged = item; return NSItemProvider(object: item.id.uuidString as NSString) }
                                .onDrop(of: [.text], delegate: DragDropDelegate(item: item, items: store.contextItems, dragged: $dragged, onMove: store.moveContextItems))
                        }
                    }
                }
                HStack {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                    Button {
                        if let id = selectedID, let item = store.contextItems.first(where: { $0.id == id }) {
                            store.deleteContextItem(item); selectedID = nil
                        }
                    } label: { Image(systemName: "trash") }
                    .disabled(selectedID == nil)
                    Spacer()
                }.padding(8).buttonStyle(.plain)
            }
            .frame(width: 260)
            Divider()
            if let id = selectedID, let item = store.contextItems.first(where: { $0.id == id }) {
                ContextEditor(item: item, store: store).id(id)
            } else {
                Text(L10n.selectItem).foregroundColor(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showAdd) { ContextEditSheet(store: store, onDone: { showAdd = false }) }
    }
}

// MARK: - Editors (compact versions)

struct NewFileEditor: View {
    @State var item: NewFileItem; let store: MenuConfigStore
    @State private var n = ""; @State private var e = ""; @State private var c = ""; @State private var dirty = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("File Name").font(.caption).foregroundColor(.secondary)
                HStack {
                    TextField("Name", text: $n).textFieldStyle(.roundedBorder).onChange(of: n) { _, _ in dirty = true }
                    Text(".").foregroundColor(.secondary)
                    TextField("ext", text: $e).textFieldStyle(.roundedBorder).frame(width: 80).onChange(of: e) { _, _ in dirty = true }
                }
                Text("Template Content (optional)").font(.caption).foregroundColor(.secondary)
                TextEditor(text: $c).font(.system(size: 12, design: .monospaced)).frame(minHeight: 120).border(Color.secondary.opacity(0.2)).onChange(of: c) { _, _ in dirty = true }
                HStack { Spacer()
                    Button("Save") { item.name = n; item.fileExtension = e; item.templateContent = c; store.updateNewFile(item); dirty = false }
                        .buttonStyle(.borderedProminent).disabled(!dirty || item.isBuiltin)
                }
            }.padding()
        }.onAppear { n = item.name; e = item.fileExtension; c = item.templateContent; dirty = false }.id(item.id)
    }
}

struct NewFileEditSheet: View {
    let store: MenuConfigStore; let onDone: () -> Void
    @State private var name = ""; @State private var ext = ""; @State private var content = ""
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(spacing: 12) {
            Text("New File Template").font(.headline)
            HStack { TextField("Name", text: $name).textFieldStyle(.roundedBorder); Text(".").foregroundColor(.secondary); TextField("ext", text: $ext).textFieldStyle(.roundedBorder).frame(width: 80) }
            TextEditor(text: $content).font(.system(size: 12, design: .monospaced)).frame(minHeight: 100)
            HStack { Button("Cancel") { dismiss() }; Spacer()
                Button("Add") { store.addNewFile(NewFileItem(name: name, fileExtension: ext, templateContent: content)); dismiss(); onDone() }
                    .buttonStyle(.borderedProminent).disabled(name.isEmpty || ext.isEmpty)
            }
        }.padding().frame(width: 400, height: 280)
    }
}

struct SendToEditor: View {
    @State var item: SendToItem; let store: MenuConfigStore
    @State private var n = ""; @State private var p = ""; @State private var a: SendToAction = .copy; @State private var dirty = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Name").font(.caption).foregroundColor(.secondary)
                TextField("Name", text: $n).textFieldStyle(.roundedBorder).onChange(of: n) { _, _ in dirty = true }
                Text("Target Path").font(.caption).foregroundColor(.secondary)
                TextField("~/Desktop", text: $p).textFieldStyle(.roundedBorder).onChange(of: p) { _, _ in dirty = true }
                Picker("", selection: $a) { Text("Copy").tag(SendToAction.copy); Text("Move").tag(SendToAction.move) }.pickerStyle(.segmented).onChange(of: a) { _, _ in dirty = true }
                HStack { Spacer()
                    Button("Save") { item.name = n; item.targetPath = p; item.action = a; store.updateSendTo(item); dirty = false }
                        .buttonStyle(.borderedProminent).disabled(!dirty)
                }
            }.padding()
        }.onAppear { n = item.name; p = item.targetPath; a = item.action; dirty = false }.id(item.id)
    }
}

struct SendToEditSheet: View {
    let store: MenuConfigStore; let onDone: () -> Void
    @State private var name = ""; @State private var path = ""; @State private var action: SendToAction = .copy
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(spacing: 12) {
            Text("Add Location").font(.headline)
            TextField("Name", text: $name).textFieldStyle(.roundedBorder)
            TextField("Path (~/Desktop)", text: $path).textFieldStyle(.roundedBorder)
            Picker("", selection: $action) { Text("Copy").tag(SendToAction.copy); Text("Move").tag(SendToAction.move) }.pickerStyle(.segmented)
            HStack { Button("Cancel") { dismiss() }; Spacer()
                Button("Add") { store.addSendTo(SendToItem(name: name, targetPath: path, action: action)); dismiss(); onDone() }
                    .buttonStyle(.borderedProminent).disabled(name.isEmpty || path.isEmpty)
            }
        }.padding().frame(width: 400, height: 220)
    }
}

struct FavoriteEditor: View {
    @State var item: FavoriteItem; let store: MenuConfigStore
    @State private var n = ""; @State private var t: FavoriteActionType = .openApp; @State private var tg = ""; @State private var pm = true; @State private var dirty = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Name").font(.caption).foregroundColor(.secondary)
                TextField("Name", text: $n).textFieldStyle(.roundedBorder).onChange(of: n) { _, _ in dirty = true }
                Picker("Action", selection: $t) {
                    Text("Open App").tag(FavoriteActionType.openApp); Text("Terminal Here").tag(FavoriteActionType.terminalHere)
                    Text("Copy Path").tag(FavoriteActionType.copyPath); Text("New Folder").tag(FavoriteActionType.newFolder)
                }.onChange(of: t) { _, _ in dirty = true }
                if t == .openApp { TextField("App Name", text: $tg).textFieldStyle(.roundedBorder).onChange(of: tg) { _, _ in dirty = true } }
                Toggle("Show in Main Menu", isOn: $pm).onChange(of: pm) { _, _ in dirty = true }
                HStack { Spacer()
                    Button("Save") { item.name = n; item.actionType = t; item.actionTarget = tg; item.isPrimaryMenu = pm; store.updateFavorite(item); dirty = false }
                        .buttonStyle(.borderedProminent).disabled(!dirty)
                }
            }.padding()
        }.onAppear { n = item.name; t = item.actionType; tg = item.actionTarget; pm = item.isPrimaryMenu; dirty = false }.id(item.id)
    }
}

struct FavoriteEditSheet: View {
    let store: MenuConfigStore; let onDone: () -> Void
    @State private var name = ""; @State private var type: FavoriteActionType = .openApp; @State private var target = ""; @State private var primary = true
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(spacing: 12) {
            Text("Add Favorite").font(.headline)
            TextField("Name", text: $name).textFieldStyle(.roundedBorder)
            Picker("Action", selection: $type) {
                Text("Open App").tag(FavoriteActionType.openApp); Text("Terminal Here").tag(FavoriteActionType.terminalHere)
                Text("Copy Path").tag(FavoriteActionType.copyPath); Text("New Folder").tag(FavoriteActionType.newFolder)
            }
            if type == .openApp { TextField("App Name", text: $target).textFieldStyle(.roundedBorder) }
            Toggle("Show in Main Menu", isOn: $primary)
            HStack { Button("Cancel") { dismiss() }; Spacer()
                Button("Add") { store.addFavorite(FavoriteItem(name: name, actionType: type, actionTarget: target, isPrimaryMenu: primary)); dismiss(); onDone() }
                    .buttonStyle(.borderedProminent).disabled(name.isEmpty)
            }
        }.padding().frame(width: 400, height: 300)
    }
}

struct QuickActionEditor: View {
    @State var item: ServiceItem; let store: MenuConfigStore
    @State private var n = ""; @State private var s = ""; @State private var fts: Set<String> = []; @State private var dirty = false
    let allTypes: [(String, String)] = [("public.item","All"),("public.folder","Folders"),("public.text","Text"),("public.image","Images"),("public.movie","Video"),("public.audio","Audio"),("com.pkware.zip-archive","ZIP"),("org.gnu.gnu-zip-archive","GZ")]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Menu Path").font(.caption).foregroundColor(.secondary)
                TextField("Name", text: $n).textFieldStyle(.roundedBorder).onChange(of: n) { _, _ in dirty = true }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))]) {
                    ForEach(allTypes, id: \.0) { (uti, label) in
                        HStack(spacing: 4) { Image(systemName: fts.contains(uti) ? "checkmark.square.fill" : "square").foregroundColor(fts.contains(uti) ? .accentColor : .secondary); Text(label).font(.caption) }
                        .onTapGesture { if fts.contains(uti) { fts.remove(uti) } else { fts.insert(uti) }; dirty = true }
                    }
                }
                TextEditor(text: $s).font(.system(size: 12, design: .monospaced)).frame(minHeight: 120).border(Color.secondary.opacity(0.2)).onChange(of: s) { _, _ in dirty = true }
                HStack { Spacer()
                    Button("Save") { store.updateQuickAction(item, name: n, script: s, fileTypes: Array(fts)); dirty = false }
                        .buttonStyle(.borderedProminent).disabled(!dirty)
                }
            }.padding()
        }.onAppear { n = item.name; s = item.script; fts = Set(item.fileTypes); dirty = false }.id(item.id)
    }
}

struct QuickActionEditSheet: View {
    let store: MenuConfigStore; let onDone: () -> Void
    @State private var name = ""; @State private var script = "#!/bin/zsh\n"; @State private var fts: Set<String> = ["public.item"]
    @Environment(\.dismiss) var dismiss
    let allTypes: [(String, String)] = [("public.item","All"),("public.folder","Folders"),("public.text","Text"),("public.image","Images"),("public.movie","Video"),("public.audio","Audio"),("com.pkware.zip-archive","ZIP"),("org.gnu.gnu-zip-archive","GZ")]
    var body: some View {
        VStack(spacing: 12) {
            Text("New Quick Action").font(.headline)
            TextField("Name", text: $name).textFieldStyle(.roundedBorder)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))]) {
                ForEach(allTypes, id: \.0) { (uti, label) in
                    HStack(spacing: 4) { Image(systemName: fts.contains(uti) ? "checkmark.square.fill" : "square").foregroundColor(fts.contains(uti) ? .accentColor : .secondary); Text(label).font(.caption) }
                    .onTapGesture { if fts.contains(uti) { fts.remove(uti) } else { fts.insert(uti) } }
                }
            }
            TextEditor(text: $script).font(.system(size: 12, design: .monospaced)).frame(minHeight: 100)
            HStack { Button("Cancel") { dismiss() }; Spacer()
                Button("Create") { store.addQuickAction(name: name, script: script, fileTypes: Array(fts)); dismiss(); onDone() }
                    .buttonStyle(.borderedProminent).disabled(name.isEmpty)
            }
        }.padding().frame(width: 480, height: 400)
    }
}

struct ContextEditor: View {
    @State var item: ServiceItem; let store: MenuConfigStore
    @State private var n = ""; @State private var s = ""; @State private var fts: Set<String> = []; @State private var dirty = false
    let allTypes: [(String, String)] = [("public.item","All"),("public.folder","Folders"),("public.text","Text"),("public.image","Images"),("public.movie","Video"),("public.audio","Audio"),("com.pkware.zip-archive","ZIP"),("org.gnu.gnu-zip-archive","GZ")]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Name").font(.caption).foregroundColor(.secondary)
                TextField("Name", text: $n).textFieldStyle(.roundedBorder).onChange(of: n) { _, _ in dirty = true }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))]) {
                    ForEach(allTypes, id: \.0) { (uti, label) in
                        HStack(spacing: 4) { Image(systemName: fts.contains(uti) ? "checkmark.square.fill" : "square").foregroundColor(fts.contains(uti) ? .accentColor : .secondary); Text(label).font(.caption) }
                        .onTapGesture { if fts.contains(uti) { fts.remove(uti) } else { fts.insert(uti) }; dirty = true }
                    }
                }
                TextEditor(text: $s).font(.system(size: 12, design: .monospaced)).frame(minHeight: 120).border(Color.secondary.opacity(0.2)).onChange(of: s) { _, _ in dirty = true }
                HStack { Spacer()
                    Button("Save") { store.updateContextItem(item, name: n, script: s, fileTypes: Array(fts)); dirty = false }
                        .buttonStyle(.borderedProminent).disabled(!dirty)
                }
            }.padding()
        }.onAppear { n = item.name; s = item.script; fts = Set(item.fileTypes); dirty = false }.id(item.id)
    }
}

struct ContextEditSheet: View {
    let store: MenuConfigStore; let onDone: () -> Void
    @State private var name = ""; @State private var script = "#!/bin/zsh\n"; @State private var fts: Set<String> = ["public.item"]
    @Environment(\.dismiss) var dismiss
    let allTypes: [(String, String)] = [("public.item","All"),("public.folder","Folders"),("public.text","Text"),("public.image","Images"),("public.movie","Video"),("public.audio","Audio"),("com.pkware.zip-archive","ZIP"),("org.gnu.gnu-zip-archive","GZ")]
    var body: some View {
        VStack(spacing: 12) {
            Text("New Main Menu Item").font(.headline)
            TextField("Name", text: $name).textFieldStyle(.roundedBorder)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))]) {
                ForEach(allTypes, id: \.0) { (uti, label) in
                    HStack(spacing: 4) { Image(systemName: fts.contains(uti) ? "checkmark.square.fill" : "square").foregroundColor(fts.contains(uti) ? .accentColor : .secondary); Text(label).font(.caption) }
                    .onTapGesture { if fts.contains(uti) { fts.remove(uti) } else { fts.insert(uti) } }
                }
            }
            TextEditor(text: $script).font(.system(size: 12, design: .monospaced)).frame(minHeight: 100)
            HStack { Button("Cancel") { dismiss() }; Spacer()
                Button("Create") { store.addContextItem(name: name, script: script, fileTypes: Array(fts)); dismiss(); onDone() }
                    .buttonStyle(.borderedProminent).disabled(name.isEmpty)
            }
        }.padding().frame(width: 480, height: 400)
    }
}
