import SwiftUI

struct EditSheet: View {
    let manager: ServiceManager
    let onSave: (String, String, [String], MenuLevel) -> Void
    let onBatchCreate: (([NewFilePreset]) -> Void)?

    @State private var name: String = ""
    @State private var script: String = "#!/bin/zsh\n"
    @State private var selectedTypes: Set<String> = []
    @State private var selectedLevel: MenuLevel = .quickAction
    @State private var validationMsg: String?
    @Environment(\.dismiss) private var dismiss

    private let allFileTypes: [(String, String)] = [
        ("public.item", "All Files"),
        ("public.folder", "Folders"),
        ("public.image", "Images"),
        ("public.text", "Text"),
        ("public.movie", "Video"),
        ("public.audio", "Audio"),
        ("com.pkware.zip-archive", "ZIP Archive"),
        ("org.gnu.gnu-zip-archive", "GZ Archive"),
    ]

    init(manager: ServiceManager, onSave: @escaping (String, String, [String], MenuLevel) -> Void, onBatchCreate: (([NewFilePreset]) -> Void)? = nil) {
        self.manager = manager
        self.onSave = onSave
        self.onBatchCreate = onBatchCreate
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("New Menu Item")
                    .font(.headline)
                Spacer()
                if onBatchCreate != nil {
                    Menu {
                        ForEach(NewFilePreset.PresetCategory.allCases, id: \.rawValue) { category in
                            let items = NewFilePreset.all.filter { $0.category == category }
                            if !items.isEmpty {
                                Section(category.rawValue) {
                                    ForEach(items) { preset in
                                        Button(preset.name) {
                                            name = preset.name
                                            script = preset.script
                                            selectedTypes = ["public.folder"]
                                            validate()
                                        }
                                    }
                                }
                            }
                        }
                        Divider()
                        Button("Create All Presets") {
                            onBatchCreate?(NewFilePreset.all)
                            dismiss()
                        }
                    } label: {
                        Label("New File Template", systemImage: "doc.badge.plus")
                    }
                    .menuIndicator(.hidden)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
            .padding()

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Menu Path").font(.caption).foregroundColor(.secondary)
                        TextField("e.g. New File/Plain Text (.txt)", text: $name)
                            .textFieldStyle(.roundedBorder)
                        if name.contains("/") {
                            menuPathPreview
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Menu Level").font(.caption).foregroundColor(.secondary)
                        Picker("", selection: $selectedLevel) {
                            Text(MenuLevel.quickAction.displayName).tag(MenuLevel.quickAction)
                            Text(MenuLevel.context.displayName).tag(MenuLevel.context)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        if selectedLevel == .context {
                            Text("Shows directly in Finder right-click menu (requires extension)")
                                .font(.caption2).foregroundColor(.secondary)
                        } else {
                            Text("Shows in Quick Actions submenu (compatible with all macOS versions)")
                                .font(.caption2).foregroundColor(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Applies to").font(.caption).foregroundColor(.secondary)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 4) {
                            ForEach(allFileTypes, id: \.0) { (uti, label) in
                                HStack(spacing: 4) {
                                    Image(systemName: selectedTypes.contains(uti) ? "checkmark.square.fill" : "square")
                                        .foregroundColor(selectedTypes.contains(uti) ? .accentColor : .secondary)
                                    Text(label).font(.caption)
                                }
                                .onTapGesture {
                                    if selectedTypes.contains(uti) { selectedTypes.remove(uti) }
                                    else { selectedTypes.insert(uti) }
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Script").font(.caption).foregroundColor(.secondary)
                            Spacer()
                            if let msg = validationMsg {
                                Text(msg).font(.caption)
                                    .foregroundColor(msg == "Valid" ? .green : .red)
                            }
                        }
                        TextEditor(text: $script)
                            .font(.system(size: 12, design: .monospaced))
                            .frame(minHeight: 120)
                            .border(Color.secondary.opacity(0.2))
                            .onChange(of: script) { _, _ in validate() }
                    }
                }
                .padding(16)
            }

            Divider()

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.escape)
                Spacer()
                Button("Create") {
                    onSave(name, script, Array(selectedTypes), selectedLevel)
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(12)
        }
        .frame(width: 480, height: 460)
        .onAppear { validate() }
    }

    private var menuPathPreview: some View {
        HStack(spacing: 4) {
            Image(systemName: "chevron.forward")
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.secondary.opacity(0.5))
            let parts = name.components(separatedBy: "/")
            ForEach(Array(parts.enumerated()), id: \.offset) { (i, part) in
                if i > 0 {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8))
                        .foregroundColor(.secondary.opacity(0.5))
                }
                Text(part.trimmingCharacters(in: .whitespaces))
                    .font(.caption2)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(i == parts.count - 1 ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.08))
                    .cornerRadius(3)
            }
        }
        .padding(.top, 2)
    }

    private func validate() {
        if script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            validationMsg = "Empty"
        } else if let err = manager.validateScript(script) {
            validationMsg = err
        } else {
            validationMsg = "Valid"
        }
    }
}
