import SwiftUI
import UniformTypeIdentifiers

struct GestaltEntry: Identifiable, Hashable {
    let id = UUID()
    var key: String
    var value: String
}

/// Éditeur d'entrées JSON locales. Copie locale uniquement :
/// rien n'est écrit dans le vrai MobileGestalt de l'iPhone.
struct EntriesView: View {
    @State private var entries: [GestaltEntry] = []
    @State private var searchText = ""
    @State private var showImporter = false
    @State private var showExporter = false
    @State private var showAddEntry = false
    @State private var exportDocument = JSONExportDocument()
    @State private var alertMessage: String?
    @AppStorage("entries.localJSON") private var savedJSON = ""

    private var filteredEntries: [GestaltEntry] {
        if searchText.isEmpty { return entries }
        return entries.filter { entry in
            entry.key.localizedCaseInsensitiveContains(searchText)
                || entry.value.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Entrées")
                .toolbar { menuToolbar }
                .fileImporter(
                    isPresented: $showImporter,
                    allowedContentTypes: [.json],
                    allowsMultipleSelection: false,
                    onCompletion: importResult
                )
                .fileExporter(
                    isPresented: $showExporter,
                    document: exportDocument,
                    contentType: .json,
                    defaultFilename: "MobileGestalt-Export",
                    onCompletion: exportResult
                )
                .sheet(isPresented: $showAddEntry) {
                    AddEntryView(onAdd: addEntry)
                }
                .alert("Info", isPresented: alertBinding) {
                    Button("OK", role: .cancel) { alertMessage = nil }
                } message: {
                    Text(alertMessage ?? "")
                }
                .onAppear(perform: loadSaved)
        }
    }

    @ViewBuilder
    private var content: some View {
        if entries.isEmpty {
            VStack(spacing: 16) {
                Image(systemName: "doc.text")
                    .font(.system(size: 44))
                    .foregroundStyle(.secondary)
                Text("Aucune entrée locale")
                    .font(.title3.weight(.semibold))
                Text("Importe un JSON ou ajoute une entrée pour regarder et modifier une copie locale. Le vrai iOS n'est pas touché.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                HStack {
                    Button("Importer JSON", systemImage: "square.and.arrow.down") {
                        showImporter = true
                    }
                    .buttonStyle(.borderedProminent)
                    Button("Ajouter", systemImage: "plus") {
                        showAddEntry = true
                    }
                    .buttonStyle(.bordered)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        } else {
            List {
                Section {
                    Text("Copie locale seulement. Exporte le JSON pour la sauvegarder ; les réglages système iOS ne sont pas changés.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("\(filteredEntries.count) entrées") {
                    ForEach(filteredEntries) { entry in
                        NavigationLink {
                            EntryEditor(entry: entry, onSave: updateEntry)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.key).font(.headline)
                                Text(entry.value)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                    }
                    .onDelete(perform: deleteEntries)
                }
            }
            .searchable(text: $searchText, prompt: "Chercher une clé ou une valeur")
        }
    }

    @ToolbarContentBuilder
    private var menuToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button("Importer JSON", systemImage: "square.and.arrow.down") {
                    showImporter = true
                }
                Button("Ajouter une entrée", systemImage: "plus") {
                    showAddEntry = true
                }
                Button("Exporter JSON", systemImage: "square.and.arrow.up") {
                    exportDocument = JSONExportDocument(entries: entries)
                    showExporter = true
                }
                .disabled(entries.isEmpty)
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    // MARK: Persistance locale

    private func loadSaved() {
        guard entries.isEmpty, !savedJSON.isEmpty,
              let data = savedJSON.data(using: .utf8),
              let dictionary = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
            return
        }
        entries = dictionary.keys.sorted().map { key in
            GestaltEntry(key: key, value: dictionary[key] ?? "")
        }
    }

    private func save() {
        var dictionary: [String: String] = [:]
        for entry in entries {
            dictionary[entry.key] = entry.value
        }
        if let data = try? JSONSerialization.data(withJSONObject: dictionary, options: [.sortedKeys]),
           let text = String(data: data, encoding: .utf8) {
            savedJSON = text
        }
    }

    // MARK: Actions

    private func importResult(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer {
                if hasAccess { url.stopAccessingSecurityScopedResource() }
            }
            let data = try Data(contentsOf: url)
            let object = try JSONSerialization.jsonObject(with: data)
            guard let dictionary = object as? [String: Any] else {
                throw ImportError.invalidFormat
            }
            entries = dictionary.keys.sorted().map { key in
                GestaltEntry(key: key, value: String(describing: dictionary[key] ?? ""))
            }
            save()
        } catch {
            alertMessage = "Impossible d'importer ce fichier. Choisis un objet JSON valide."
        }
    }

    private func exportResult(_ result: Result<URL, Error>) {
        if case .failure = result {
            alertMessage = "L'export JSON a échoué."
        }
    }

    private func addEntry(key: String, value: String) {
        guard !entries.contains(where: { $0.key == key }) else {
            alertMessage = "Cette clé existe déjà."
            return
        }
        entries.append(GestaltEntry(key: key, value: value))
        entries.sort { $0.key.localizedStandardCompare($1.key) == .orderedAscending }
        save()
    }

    private func updateEntry(_ updated: GestaltEntry) {
        guard let index = entries.firstIndex(where: { $0.id == updated.id }) else { return }
        entries[index] = updated
        save()
    }

    private func deleteEntries(at offsets: IndexSet) {
        let ids = offsets.map { filteredEntries[$0].id }
        entries.removeAll { ids.contains($0.id) }
        save()
    }
}

private enum ImportError: Error {
    case invalidFormat
}

struct JSONExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var entries: [GestaltEntry]

    init(entries: [GestaltEntry] = []) {
        self.entries = entries
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let dictionary = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        entries = dictionary.keys.sorted().map { key in
            GestaltEntry(key: key, value: String(describing: dictionary[key] ?? ""))
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        var dictionary: [String: String] = [:]
        for entry in entries {
            dictionary[entry.key] = entry.value
        }
        let data = try JSONSerialization.data(
            withJSONObject: dictionary,
            options: [.prettyPrinted, .sortedKeys]
        )
        return FileWrapper(regularFileWithContents: data)
    }
}

struct EntryEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var entry: GestaltEntry
    let onSave: (GestaltEntry) -> Void

    init(entry: GestaltEntry, onSave: @escaping (GestaltEntry) -> Void) {
        _entry = State(initialValue: entry)
        self.onSave = onSave
    }

    var body: some View {
        Form {
            Section("Entrée locale") {
                TextField("Clé", text: $entry.key)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("Valeur", text: $entry.value, axis: .vertical)
                    .lineLimit(3...8)
            }
            Button("Enregistrer") {
                onSave(entry)
                dismiss()
            }
            .disabled(entry.key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .navigationTitle("Modifier l'entrée")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AddEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var key = ""
    @State private var value = ""
    let onAdd: (String, String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Clé", text: $key)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("Valeur", text: $value)
            }
            .navigationTitle("Nouvelle entrée")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ajouter") {
                        onAdd(key.trimmingCharacters(in: .whitespacesAndNewlines), value)
                        dismiss()
                    }
                    .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
