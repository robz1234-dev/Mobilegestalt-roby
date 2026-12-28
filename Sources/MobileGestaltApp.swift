import SwiftUI
import UIKit

@main
struct MobileGestaltApp: App {
    @StateObject private var settings = SettingsStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Accueil", systemImage: "house.fill") }
            DynamicIslandView()
                .tabItem { Label("Île", systemImage: "capsule.fill") }
            TweaksView()
                .tabItem { Label("Tweaks", systemImage: "slider.horizontal.3") }
            EntriesView()
                .tabItem { Label("Entrées", systemImage: "doc.text") }
        }
        .tint(Color(red: 0.55, green: 0.20, blue: 0.95))
    }
}

// MARK: - Infos appareil (lecture locale uniquement)

enum DeviceInfo {
    static var modelIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        let identifier = mirror.children.reduce(into: "") { result, element in
            if let value = element.value as? Int8, value != 0 {
                result.append(Character(UnicodeScalar(UInt8(value))))
            }
        }
        return identifier.isEmpty ? UIDevice.current.model : identifier
    }

    static var modelName: String {
        let names: [String: String] = [
            "iPhone12,1": "iPhone 11",
            "iPhone12,3": "iPhone 11 Pro",
            "iPhone12,5": "iPhone 11 Pro Max",
            "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro",
            "iPhone14,5": "iPhone 13",
            "iPhone14,7": "iPhone 14",
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max"
        ]
        return names[modelIdentifier] ?? UIDevice.current.model
    }

    static var systemVersion: String { UIDevice.current.systemVersion }

    /// Vrai si la version est dans la plage 27.0 à 27.2.1.
    static var isInTargetRange: Bool {
        let parts = systemVersion.split(separator: ".").map { Int($0) ?? 0 }
        let major = parts.count > 0 ? parts[0] : 0
        let minor = parts.count > 1 ? parts[1] : 0
        let patch = parts.count > 2 ? parts[2] : 0
        if major != 27 { return false }
        if minor < 2 { return true }
        if minor == 2 && patch <= 1 { return true }
        return false
    }
}

// MARK: - Accueil

struct DashboardView: View {
    @EnvironmentObject private var settings: SettingsStore
    @AppStorage("checklist.backup") private var backupDone = false
    @AppStorage("checklist.zoomDefault") private var zoomDone = false
    @AppStorage("checklist.autoUpdateOff") private var autoUpdateDone = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "iphone")
                            .font(.largeTitle)
                            .foregroundStyle(Color(red: 0.55, green: 0.20, blue: 0.95))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(DeviceInfo.modelName)
                                .font(.headline)
                            Text("iOS \(DeviceInfo.systemVersion) · \(DeviceInfo.modelIdentifier)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text("MobileGestalt Roby · version 2.0")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Label("Aperçu local — ne modifie pas iOS", systemImage: "eye.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    Text("Cette app affiche un aperçu Dynamic Island et garde tes réglages dans l'app. Elle ne touche pas au vrai fichier MobileGestalt de ton iPhone.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Compatibilité") {
                    if DeviceInfo.isInTargetRange {
                        Label("iOS 27.0–27.2.1 : ne mets pas à jour", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Ta version est dans la plage visée. Garde-la pour l'instant.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        Label("Version hors plage 27.0–27.2.1", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text("L'aperçu marche quand même, mais ce n'est pas la plage visée pour un vrai tweak MobileGestalt.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Checklist avant tout vrai tweak") {
                    Toggle("Sauvegarde iPhone faite", isOn: $backupDone)
                    Toggle("Zoom d'écran : Par défaut", isOn: $zoomDone)
                    Toggle("Mises à jour iOS auto désactivées", isOn: $autoUpdateDone)
                }

                Section("Résumé") {
                    HStack {
                        Label("Tweaks activés (aperçu)", systemImage: "slider.horizontal.3")
                        Spacer()
                        Text("\(settings.enabledCount) / \(TweakPreset.all.count)")
                            .foregroundStyle(.secondary)
                    }
                    NavigationLink {
                        DynamicIslandView()
                    } label: {
                        Label("Voir l'aperçu Dynamic Island", systemImage: "capsule.fill")
                    }
                }
            }
            .navigationTitle("MobileGestalt")
        }
    }
}

// MARK: - Aperçu Dynamic Island

struct DynamicIslandView: View {
    @AppStorage("di.mode") private var modeRaw = "musique"
    @AppStorage("di.layout") private var layoutRaw = "air"
    @AppStorage("di.size") private var sizeScale = 1.0
    @AppStorage("di.offsetY") private var offsetY = 26.0
    @State private var expanded = true
    @State private var wavePhase = 0.0

    private var pillWidth: CGFloat {
        let base: CGFloat = expanded ? 300 : 130
        return base * CGFloat(sizeScale)
    }

    private var pillHeight: CGFloat {
        (expanded ? 74 : 36) * CGFloat(sizeScale)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Label("Aperçu seulement — dans l'app", systemImage: "eye.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)

                    phonePreview

                    Text("Touche la pilule pour l'agrandir ou la réduire.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Picker("Mode", selection: $modeRaw) {
                        Text("Musique").tag("musique")
                        Text("Minuteur").tag("minuteur")
                        Text("Appel").tag("appel")
                        Text("Charge").tag("charge")
                    }
                    .pickerStyle(.segmented)

                    Picker("Layout aperçu", selection: $layoutRaw) {
                        Text("iPhone Air").tag("air")
                        Text("14 Pro").tag("14pro")
                        Text("16 Pro").tag("16pro")
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: layoutRaw) { newValue in
                        switch newValue {
                        case "air": offsetY = 26
                        case "14pro": offsetY = 10
                        default: offsetY = 6
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Taille de la pilule : \(Int(sizeScale * 100)) %")
                            .font(.subheadline)
                        Slider(value: $sizeScale, in: 0.75...1.25, step: 0.05)
                        Text("Position sous l'encoche : \(Int(offsetY))")
                            .font(.subheadline)
                        Slider(value: $offsetY, in: 0...48, step: 1)
                    }

                    Text("Le layout iPhone Air descend la pilule sous l'encoche de l'iPhone 11. Sur le vrai iOS, les icônes du haut pourraient être coupées : ici, c'est juste un aperçu pour choisir.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                .padding()
            }
            .navigationTitle("Dynamic Island")
            .onAppear {
                withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                    wavePhase = 1
                }
            }
        }
    }

    private var phonePreview: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 44)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.10, green: 0.10, blue: 0.35),
                            Color(red: 0.45, green: 0.15, blue: 0.75),
                            Color(red: 0.95, green: 0.35, blue: 0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(height: 430)

            // Encoche iPhone 11
            Capsule()
                .fill(Color.black)
                .frame(width: 170, height: 28)
                .offset(y: 8)

            // Pilule Dynamic Island (aperçu)
            pill
                .offset(y: 14 + CGFloat(offsetY))

            VStack(spacing: 6) {
                Spacer()
                Text("9:41")
                    .font(.system(size: 52, weight: .bold))
                    .foregroundStyle(.white)
                Text("Aperçu écran verrouillé")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                    .frame(height: 90)
            }
            .frame(height: 430)
        }
        .clipShape(RoundedRectangle(cornerRadius: 44))
        .overlay(
            RoundedRectangle(cornerRadius: 44)
                .stroke(Color.black.opacity(0.6), lineWidth: 3)
        )
    }

    private var pill: some View {
        HStack(spacing: 10) {
            pillContent
        }
        .padding(.horizontal, 14)
        .frame(width: pillWidth, height: pillHeight)
        .background(Color.black)
        .clipShape(Capsule())
        .onTapGesture {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                expanded.toggle()
            }
        }
    }

    @ViewBuilder
    private var pillContent: some View {
        switch modeRaw {
        case "minuteur":
            Image(systemName: "timer")
                .foregroundStyle(.orange)
            if expanded {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Minuteur").font(.caption).foregroundStyle(.gray)
                    Text("04:59").font(.headline).foregroundStyle(.white)
                }
                Spacer()
                Image(systemName: "pause.circle.fill")
                    .foregroundStyle(.orange)
                    .font(.title2)
            } else {
                Text("04:59").font(.subheadline.weight(.semibold)).foregroundStyle(.orange)
            }
        case "appel":
            Image(systemName: "phone.fill")
                .foregroundStyle(.green)
            if expanded {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Roby").font(.headline).foregroundStyle(.white)
                    Text("00:42").font(.caption).foregroundStyle(.gray)
                }
                Spacer()
                Image(systemName: "phone.down.fill")
                    .foregroundStyle(.red)
                    .font(.title3)
            } else {
                Text("00:42").font(.subheadline.weight(.semibold)).foregroundStyle(.green)
            }
        case "charge":
            Image(systemName: "bolt.fill")
                .foregroundStyle(.green)
            if expanded {
                VStack(alignment: .leading, spacing: 1) {
                    Text("En charge").font(.caption).foregroundStyle(.gray)
                    Text("82 %").font(.headline).foregroundStyle(.white)
                }
                Spacer()
                Capsule()
                    .fill(Color.green)
                    .frame(width: 44, height: 16)
            } else {
                Text("82 %").font(.subheadline.weight(.semibold)).foregroundStyle(.green)
            }
        default:
            Image(systemName: "music.note")
                .foregroundStyle(Color(red: 0.98, green: 0.35, blue: 0.55))
            if expanded {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Neon Drift").font(.headline).foregroundStyle(.white)
                    Text("Roby Surf Mod").font(.caption).foregroundStyle(.gray)
                }
                Spacer()
                waveform
            } else {
                waveform
            }
        }
    }

    private var waveform: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<5, id: \.self) { index in
                Capsule()
                    .fill(Color(red: 0.98, green: 0.35, blue: 0.55))
                    .frame(width: 4, height: barHeight(index))
            }
        }
    }

    private func barHeight(_ index: Int) -> CGFloat {
        let bases: [CGFloat] = [10, 20, 28, 16, 12]
        let base = bases[index % bases.count]
        return base * CGFloat(0.55 + 0.45 * wavePhase)
    }
}
