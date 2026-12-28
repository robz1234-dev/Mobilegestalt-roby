import SwiftUI
import UniformTypeIdentifiers

// MARK: - Modèle

struct TweakPreset: Identifiable {
    let id: String
    let title: String
    let detail: String
    let storageKey: String
    let category: String
    let warning: Bool

    static let categories = ["Tous", "Dynamic Island", "Écran", "Batterie", "Matériel", "Fun"]

    // Les clés "tweak.*" des anciennes versions sont conservées telles quelles
    // pour ne pas perdre les réglages en installant par-dessus.
    static let all: [TweakPreset] = [
        TweakPreset(id: "dynamic-island", title: "Dynamic Island (aperçu)", detail: "Aperçu local seulement. Ça n'ajoute pas le matériel Dynamic Island et ça ne change pas iOS.", storageKey: "tweak.dynamicIsland", category: "Dynamic Island", warning: false),
        TweakPreset(id: "di-air-layout", title: "Layout iPhone Air (aperçu)", detail: "Pilule descendue sous l'encoche, dans l'aperçu de l'app uniquement.", storageKey: "tweak.diAirLayout", category: "Dynamic Island", warning: false),
        TweakPreset(id: "di-live", title: "Live Activities (aperçu)", detail: "Musique, minuteur et appel dans la pilule d'aperçu. Aucun effet sur le vrai iOS.", storageKey: "tweak.diLiveActivities", category: "Dynamic Island", warning: false),
        TweakPreset(id: "always-on", title: "Always-On Display", detail: "Il faut un écran compatible et le support d'iOS. Cette app ne peut pas l'activer sur un iPhone non compatible.", storageKey: "tweak.alwaysOn", category: "Écran", warning: true),
        TweakPreset(id: "aod-vibrancy", title: "AOD Vibrancy", detail: "Préférence de démo gardée dans l'app, aucun effet sur l'écran du système.", storageKey: "tweak.aodVibrancy", category: "Écran", warning: false),
        TweakPreset(id: "parallax", title: "Couper la parallaxe du fond d'écran", detail: "Préférence gardée dans l'app. Ça ne change pas le réglage iOS du fond d'écran.", storageKey: "tweak.wallpaperParallax", category: "Écran", warning: false),
        TweakPreset(id: "tap-to-wake", title: "Toucher pour réveiller (aperçu)", detail: "Aperçu local seulement, iOS gère le vrai réveil de l'écran.", storageKey: "tweak.tapToWake", category: "Écran", warning: false),
        TweakPreset(id: "glass-low-on", title: "Liquid Glass basse conso : activé", detail: "Réglage de démo gardé dans l'app seulement.", storageKey: "tweak.glassLowOn", category: "Écran", warning: false),
        TweakPreset(id: "glass-low-off", title: "Liquid Glass basse conso : désactivé", detail: "Réglage de démo gardé dans l'app seulement.", storageKey: "tweak.glassLowOff", category: "Écran", warning: false),
        TweakPreset(id: "charge-limit", title: "Menu limite de charge", detail: "Préférence locale. La vraie limite de charge reste gérée par iOS et le matériel compatible.", storageKey: "tweak.chargeLimit", category: "Batterie", warning: false),
        TweakPreset(id: "charge-80", title: "Limite 80 % (aperçu)", detail: "Aperçu local seulement, aucune limite réelle n'est appliquée à la batterie.", storageKey: "tweak.charge80", category: "Batterie", warning: false),
        TweakPreset(id: "boot-chime", title: "Son de démarrage / arrêt", detail: "Préférence de démo locale, iOS ne donne pas d'API publique pour changer ces sons.", storageKey: "tweak.bootChime", category: "Fun", warning: false),
        TweakPreset(id: "model-name", title: "Nom du modèle (aperçu)", detail: "Aperçu local seulement. Le vrai nom du modèle dans Réglages ne change pas.", storageKey: "tweak.modelNamePreview", category: "Fun", warning: false),
        TweakPreset(id: "stage-manager", title: "Stage Manager (aperçu)", detail: "Aperçu local seulement, aucun vrai mode fenêtré n'est activé.", storageKey: "tweak.stageManager", category: "Fun", warning: true),
        TweakPreset(id: "camera-control", title: "Réglages Camera Control iPhone 16", detail: "Seuls les appareils compatibles ont ce bouton. Ce réglage ne peut pas l'ajouter.", storageKey: "tweak.cameraControl", category: "Matériel", warning: true),
        TweakPreset(id: "action-button", title: "Options bouton Action", detail: "Aperçu local, ça ne reconfigure pas le vrai bouton Action.", storageKey: "tweak.actionButton", category: "Matériel", warning: true),
        TweakPreset(id: "device-haptics", title: "Options haptiques", detail: "Aperçu local, les haptiques du système sont gérées par iOS.", storageKey: "tweak.haptics", category: "Matériel", warning: false)
    ]

    static func presets(inCategory category: String) -> [TweakPreset] {
        if category == "Tous" { return all }
        return all.filter { $0.category == category }
    }
}

// MARK: - Réglages persistants

final class SettingsStore: ObservableObject {
    @Published private(set) var values: [String: Bool] = [:]
    private let defaults = UserDefaults.standard

    init() {
        for preset in TweakPreset.all {
            values[preset.storageKey] = defaults.bool(forKey: preset.storageKey)
        }
    }

    var enabledCount: Int {
        values.values.filter { $0 }.count
    }

    func isEnabled(_ preset: TweakPreset) -> Bool {
        values[preset.storageKey] ?? false
    }

    func set(_ preset: TweakPreset, enabled: Bool) {
        values[preset.storageKey] = enabled
        defaults.set(enabled, forKey: preset.storageKey)
    }

    func binding(for preset: TweakPreset) -> Binding<Bool> {
        Binding(
            get: { self.isEnabled(preset) },
            set: { self.set(preset, enabled: $0) }
        )
    }

    func applyPreset(_ keys: [String]) {
        for preset in TweakPreset.all {
            set(preset, enabled: keys.contains(preset.storageKey))
        }
    }

    func resetAll() {
        applyPreset([])
    }

    func exportDictionary() -> [String: Bool] {
        var result: [String: Bool] = [:]
        for preset in TweakPreset.all {
            result[preset.storageKey] = isEnabled(preset)
        }
        return result
    }

    func importDictionary(_ dictionary: [String: Bool]) {
        for preset in TweakPreset.all {
            if let value = dictionary[preset.storageKey] {
                set(preset, enabled: value)
            }
        }
    }
}

// MARK: - Document JSON des réglages

struct SettingsDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var values: [String: Bool]

    init(values: [String: Bool] = [:]) {
        self.values = values
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let dictionary = try JSONSerialization.jsonObject(with: data) as? [String: Bool] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        values = dictionary
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try JSONSerialization.data(
            withJSONObject: values,
            options: [.prettyPrinted, .sortedKeys]
        )
        return FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - Bibliothèque de tweaks

struct TweaksView: View {
    @EnvironmentObject private var settings: SettingsStore
    @State private var searchText = ""
    @State private var category = "Tous"
    @State private var showResetConfirm = false
    @State private var showImporter = false
    @State private var showExporter = false
    @State private var exportDocument = SettingsDocument()
    @State private var alertMessage: String?

    private var filtered: [TweakPreset] {
        let inCategory = TweakPreset.presets(inCategory: category)
        if searchText.isEmpty { return inCategory }
        return inCategory.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || $0.detail.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Aperçu local — ne modifie pas iOS", systemImage: "eye.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    Text("Les interrupteurs gardent leur état dans cette app. Ce ne sont pas des tweaks de jailbreak : iOS ne laisse pas une app normale changer les fonctions système protégées.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    HStack {
                        Text("Activés")
                        Spacer()
                        Text("\(settings.enabledCount) / \(TweakPreset.all.count)")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Presets rapides") {
                    Button("Preset Dynamic Island") {
                        settings.applyPreset(["tweak.dynamicIsland", "tweak.diAirLayout", "tweak.diLiveActivities"])
                    }
                    Button("Preset Écran") {
                        settings.applyPreset(["tweak.aodVibrancy", "tweak.wallpaperParallax", "tweak.tapToWake"])
                    }
                    Button("Preset Batterie") {
                        settings.applyPreset(["tweak.chargeLimit", "tweak.charge80"])
                    }
                    Button("Preset Fun") {
                        settings.applyPreset(["tweak.bootChime", "tweak.modelNamePreview", "tweak.dynamicIsland"])
                    }
                }

                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(TweakPreset.categories, id: \.self) { item in
                                Button(item) { category = item }
                                    .buttonStyle(.bordered)
                                    .tint(category == item ? Color(red: 0.55, green: 0.20, blue: 0.95) : Color.gray)
                            }
                        }
                    }
                }

                if filtered.isEmpty {
                    Section {
                        Text("Aucun tweak trouvé pour « \(searchText) ».")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section(category) {
                        ForEach(filtered) { preset in
                            TweakToggleRow(preset: preset)
                        }
                    }
                }

                Section("Réglages") {
                    Button("Exporter les réglages (JSON)", systemImage: "square.and.arrow.up") {
                        exportDocument = SettingsDocument(values: settings.exportDictionary())
                        showExporter = true
                    }
                    Button("Importer les réglages (JSON)", systemImage: "square.and.arrow.down") {
                        showImporter = true
                    }
                    Button("Tout réinitialiser", systemImage: "arrow.counterclockwise", role: .destructive) {
                        showResetConfirm = true
                    }
                }
            }
            .navigationTitle("Tweaks")
            .searchable(text: $searchText, prompt: "Chercher un tweak")
            .confirmationDialog("Tout réinitialiser ?", isPresented: $showResetConfirm, titleVisibility: .visible) {
                Button("Tout réinitialiser", role: .destructive) { settings.resetAll() }
                Button("Annuler", role: .cancel) { }
            } message: {
                Text("Tous les interrupteurs d'aperçu repassent à zéro.")
            }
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
                defaultFilename: "MobileGestalt-Reglages",
                onCompletion: exportResult
            )
            .alert("Info", isPresented: alertBinding) {
                Button("OK", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    private func importResult(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer {
                if hasAccess { url.stopAccessingSecurityScopedResource() }
            }
            let data = try Data(contentsOf: url)
            guard let dictionary = try JSONSerialization.jsonObject(with: data) as? [String: Bool] else {
                alertMessage = "Fichier invalide : il faut un JSON de réglages exporté par l'app."
                return
            }
            settings.importDictionary(dictionary)
            alertMessage = "Réglages importés."
        } catch {
            alertMessage = "Impossible d'importer ce fichier."
        }
    }

    private func exportResult(_ result: Result<URL, Error>) {
        if case .failure = result {
            alertMessage = "L'export a échoué."
        }
    }
}

struct TweakToggleRow: View {
    @EnvironmentObject private var settings: SettingsStore
    let preset: TweakPreset
    @State private var showInfo = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(preset.title)
                    .font(.body.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(preset.category)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Button {
                showInfo = true
            } label: {
                Image(systemName: preset.warning ? "exclamationmark.triangle" : "info.circle")
                    .foregroundStyle(preset.warning ? .orange : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Informations sur \(preset.title)")
            Toggle(preset.title, isOn: settings.binding(for: preset))
                .labelsHidden()
                .tint(.green)
                .fixedSize()
        }
        .padding(.vertical, 6)
        .alert(preset.title, isPresented: $showInfo) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(preset.detail)
        }
    }
}
