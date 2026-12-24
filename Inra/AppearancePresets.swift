import SwiftUI
import UIKit

/// A saved combination of the appearance controls. Applying a preset replaces
/// every field here; display mode, theme colours, module colours and the
/// background (including a copied custom image) stay consistent together.
struct InraAppearancePreset: Codable, Identifiable {
    let id: String
    var name: String
    var subtitle: String
    let isOfficial: Bool
    var appearanceModeRaw: String
    var themeColorRaw: String
    var colorModeRaw: String
    var moduleColors: [String: String]
    var moduleBackgroundColors: [String: String]
    var topGlowEnabled: Bool
    var topGlowModeRaw: String
    var topGlowSingleHex: String
    var topGlowColorAHex: String
    var topGlowColorBHex: String
    var topGlowSpeed: Double
    var mainColorHex: String
    var hasCustomImage: Bool
    var createdAt: Date
}

enum InraAppearancePresetStore {
    private static let userDefaultsKey = "inra.appearance.user_presets.v1"

    /// Five built-in looks. These are curated starting points; the user can
    /// apply them, tweak anything, and save the result as a personal preset.
    static let official: [InraAppearancePreset] = [
        InraAppearancePreset(
            id: "official-night-coral",
            name: "极夜珊瑚",
            subtitle: "深色 · 玫光 · 紫红流光",
            isOfficial: true,
            appearanceModeRaw: InraAppearanceMode.dark.rawValue,
            themeColorRaw: InraThemeColor.rose.rawValue,
            colorModeRaw: InraColorMode.functional.rawValue,
            moduleColors: [
                "recovery": "#30D158", "bodyBattery": "#30D158", "fatigue": "#FF9F0A",
                "hrv": "#FF453A", "restingHR": "#FF453A", "sleep": "#BF5AF2",
                "steps": "#30D158", "checkIn": "#FFD60A", "recentRide": "#FF375F",
                "appleWorkout": "#FF375F", "trainingLoad": "#0A84FF", "form": "#30D158",
            ],
            moduleBackgroundColors: backgrounds("#050506"),
            topGlowEnabled: true,
            topGlowModeRaw: "dual",
            topGlowSingleHex: "#40C8E0",
            topGlowColorAHex: "#BF5AF2",
            topGlowColorBHex: "#FF375F",
            topGlowSpeed: 1.0,
            mainColorHex: "#050506",
            hasCustomImage: false,
            createdAt: .distantPast
        ),
        InraAppearancePreset(
            id: "official-morning-mint",
            name: "晨雾薄荷",
            subtitle: "浅色 · 松石 · 薄雾青绿",
            isOfficial: true,
            appearanceModeRaw: InraAppearanceMode.light.rawValue,
            themeColorRaw: InraThemeColor.teal.rawValue,
            colorModeRaw: InraColorMode.theme.rawValue,
            moduleColors: [
                "recovery": "#0A7A77", "bodyBattery": "#167F63", "fatigue": "#9C5B06",
                "hrv": "#0B6F79", "restingHR": "#B32D46", "sleep": "#5E47B8",
                "steps": "#1B7A4B", "checkIn": "#7C5A00", "recentRide": "#9A3D6A",
                "appleWorkout": "#9A3D6A", "trainingLoad": "#2B58B8", "form": "#247358",
            ],
            moduleBackgroundColors: backgrounds("#FFFFFF"),
            topGlowEnabled: true,
            topGlowModeRaw: "dual",
            topGlowSingleHex: "#41BFAF",
            topGlowColorAHex: "#9FE8DB",
            topGlowColorBHex: "#C8B7FF",
            topGlowSpeed: 0.24,
            mainColorHex: "#E8F3F0",
            hasCustomImage: false,
            createdAt: .distantPast
        ),
        InraAppearancePreset(
            id: "official-violet-nebula",
            name: "暮紫星云",
            subtitle: "深色 · 暮紫 · 紫粉流光",
            isOfficial: true,
            appearanceModeRaw: InraAppearanceMode.dark.rawValue,
            themeColorRaw: InraThemeColor.violet.rawValue,
            colorModeRaw: InraColorMode.theme.rawValue,
            moduleColors: [
                "recovery": "#B696FF", "bodyBattery": "#A38BFF", "fatigue": "#FF8BD8",
                "hrv": "#D58CFF", "restingHR": "#FF7BA8", "sleep": "#B89AFF",
                "steps": "#69D5FF", "checkIn": "#FFD36B", "recentRide": "#FF7CC7",
                "appleWorkout": "#FF7CC7", "trainingLoad": "#7CA8FF", "form": "#7DDFB5",
            ],
            moduleBackgroundColors: backgrounds("#17112B"),
            topGlowEnabled: true,
            topGlowModeRaw: "dual",
            topGlowSingleHex: "#B58CFF",
            topGlowColorAHex: "#8A5CFF",
            topGlowColorBHex: "#FF4FCB",
            topGlowSpeed: 0.58,
            mainColorHex: "#0D081C",
            hasCustomImage: false,
            createdAt: .distantPast
        ),
        InraAppearancePreset(
            id: "official-warm-amber",
            name: "暖砂琥珀",
            subtitle: "深色 · 琥珀 · 暖金流光",
            isOfficial: true,
            appearanceModeRaw: InraAppearanceMode.dark.rawValue,
            themeColorRaw: InraThemeColor.amber.rawValue,
            colorModeRaw: InraColorMode.theme.rawValue,
            moduleColors: [
                "recovery": "#FFC14D", "bodyBattery": "#FFB547", "fatigue": "#FF8A3D",
                "hrv": "#FFB38A", "restingHR": "#FF7A59", "sleep": "#E6B36A",
                "steps": "#F2C94C", "checkIn": "#FFD766", "recentRide": "#FF9F5A",
                "appleWorkout": "#FF9F5A", "trainingLoad": "#FFB65C", "form": "#D9C17A",
            ],
            moduleBackgroundColors: backgrounds("#241A12"),
            topGlowEnabled: true,
            topGlowModeRaw: "dual",
            topGlowSingleHex: "#FFB340",
            topGlowColorAHex: "#FF9F0A",
            topGlowColorBHex: "#FF6B35",
            topGlowSpeed: 0.38,
            mainColorHex: "#1B120B",
            hasCustomImage: false,
            createdAt: .distantPast
        ),
        InraAppearancePreset(
            id: "official-ink-paper",
            name: "水墨留白",
            subtitle: "浅色 · 水墨 · 无顶部流光",
            isOfficial: true,
            appearanceModeRaw: InraAppearanceMode.light.rawValue,
            themeColorRaw: InraThemeColor.ink.rawValue,
            colorModeRaw: InraColorMode.theme.rawValue,
            moduleColors: [:],
            moduleBackgroundColors: backgrounds("#FFFEFA"),
            topGlowEnabled: false,
            topGlowModeRaw: "single",
            topGlowSingleHex: "#9AB5B0",
            topGlowColorAHex: "#A5CBC7",
            topGlowColorBHex: "#B8C6DD",
            topGlowSpeed: 0.20,
            mainColorHex: "#F4F1E8",
            hasCustomImage: false,
            createdAt: .distantPast
        ),
    ]

    static func loadUserPresets() -> [InraAppearancePreset] {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
              let presets = try? JSONDecoder().decode([InraAppearancePreset].self, from: data) else {
            return []
        }
        return presets.sorted { $0.createdAt > $1.createdAt }
    }

    static func saveUserPresets(_ presets: [InraAppearancePreset]) {
        guard let data = try? JSONEncoder().encode(presets) else { return }
        UserDefaults.standard.set(data, forKey: userDefaultsKey)
    }

    private static func backgrounds(_ hex: String) -> [String: String] {
        Dictionary(
            uniqueKeysWithValues: SummaryModuleKind.allCases.map { ($0.rawValue, hex) }
        )
    }
}

extension InraAppModel {
    /// Save the current appearance, copying the active custom background image
    /// into a per-preset file so later background changes do not alter it.
    @discardableResult
    func saveCurrentAppearancePreset(named rawName: String) -> InraAppearancePreset {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.isEmpty ? "我的预设 \(userAppearancePresets.count + 1)" : trimmed
        let defaults = UserDefaults.standard
        let id = UUID().uuidString
        let token = defaults.string(forKey: InraBackgroundStorage.imageTokenKey) ?? ""
        let copiedImage = !token.isEmpty && InraCustomBackgroundImageStore.copyCurrentImageToPreset(id: id)

        let preset = InraAppearancePreset(
            id: id,
            name: name,
            subtitle: "\(appearanceMode.name) · \(themeColor.name) · \(colorMode.name)",
            isOfficial: false,
            appearanceModeRaw: appearanceMode.rawValue,
            themeColorRaw: themeColor.rawValue,
            colorModeRaw: colorMode.rawValue,
            moduleColors: moduleColors,
            moduleBackgroundColors: moduleBackgroundColors,
            topGlowEnabled: defaults.object(forKey: InraBackgroundStorage.topGlowEnabledKey) as? Bool ?? true,
            topGlowModeRaw: defaults.string(forKey: InraBackgroundStorage.topGlowModeKey) ?? "dual",
            topGlowSingleHex: defaults.string(forKey: InraBackgroundStorage.topGlowSingleColorKey) ?? InraBackgroundStorage.defaultTopSingle,
            topGlowColorAHex: defaults.string(forKey: InraBackgroundStorage.topGlowColorAKey) ?? InraBackgroundStorage.defaultTopA,
            topGlowColorBHex: defaults.string(forKey: InraBackgroundStorage.topGlowColorBKey) ?? InraBackgroundStorage.defaultTopB,
            topGlowSpeed: defaults.object(forKey: InraBackgroundStorage.topGlowSpeedKey) as? Double ?? InraBackgroundStorage.defaultSpeed,
            mainColorHex: defaults.string(forKey: InraBackgroundStorage.mainColorKey) ?? "",
            hasCustomImage: copiedImage,
            createdAt: Date()
        )
        userAppearancePresets.insert(preset, at: 0)
        InraAppearancePresetStore.saveUserPresets(userAppearancePresets)
        return preset
    }

    func deleteAppearancePreset(id: String) {
        guard let index = userAppearancePresets.firstIndex(where: { $0.id == id }) else { return }
        let preset = userAppearancePresets.remove(at: index)
        if preset.hasCustomImage {
            InraCustomBackgroundImageStore.removePresetImage(id: preset.id)
        }
        InraAppearancePresetStore.saveUserPresets(userAppearancePresets)
    }

    func applyAppearancePreset(_ preset: InraAppearancePreset) {
        if let mode = InraAppearanceMode(rawValue: preset.appearanceModeRaw) {
            setAppearanceMode(mode)
        }
        if let theme = InraThemeColor(rawValue: preset.themeColorRaw) {
            setThemeColor(theme)
        }
        if let color = InraColorMode(rawValue: preset.colorModeRaw) {
            setColorMode(color)
        }

        let validKinds = Set(SummaryModuleKind.allCases.map(\.rawValue))
        let normalizedTheme = preset.moduleColors.reduce(into: [String: String]()) { result, pair in
            if validKinds.contains(pair.key), let hex = pair.value.inraNormalizedHex {
                result[pair.key] = hex
            }
        }
        let normalizedBackground = preset.moduleBackgroundColors.reduce(into: [String: String]()) { result, pair in
            if validKinds.contains(pair.key), let hex = pair.value.inraNormalizedHex {
                result[pair.key] = hex
            }
        }
        moduleColors = normalizedTheme
        moduleBackgroundColors = normalizedBackground
        if let data = try? JSONEncoder().encode(moduleColors) {
            UserDefaults.standard.set(data, forKey: Self.moduleColorsKey)
        }
        if let data = try? JSONEncoder().encode(moduleBackgroundColors) {
            UserDefaults.standard.set(data, forKey: Self.moduleBackgroundColorsKey)
        }

        let defaults = UserDefaults.standard
        defaults.set(preset.topGlowEnabled, forKey: InraBackgroundStorage.topGlowEnabledKey)
        defaults.set(preset.topGlowModeRaw == "single" ? "single" : "dual", forKey: InraBackgroundStorage.topGlowModeKey)
        defaults.set(preset.topGlowSingleHex.inraNormalizedHex ?? InraBackgroundStorage.defaultTopSingle, forKey: InraBackgroundStorage.topGlowSingleColorKey)
        defaults.set(preset.topGlowColorAHex.inraNormalizedHex ?? InraBackgroundStorage.defaultTopA, forKey: InraBackgroundStorage.topGlowColorAKey)
        defaults.set(preset.topGlowColorBHex.inraNormalizedHex ?? InraBackgroundStorage.defaultTopB, forKey: InraBackgroundStorage.topGlowColorBKey)
        defaults.set(min(max(preset.topGlowSpeed, 0), 1), forKey: InraBackgroundStorage.topGlowSpeedKey)
        defaults.set(preset.mainColorHex.inraNormalizedHex ?? "", forKey: InraBackgroundStorage.mainColorKey)

        if preset.hasCustomImage,
           let token = InraCustomBackgroundImageStore.applyPresetImage(id: preset.id) {
            defaults.set(token, forKey: InraBackgroundStorage.imageTokenKey)
        } else {
            InraCustomBackgroundImageStore.remove()
            defaults.set("", forKey: InraBackgroundStorage.imageTokenKey)
        }
    }
}

// MARK: - Presets UI

struct AppearancePresetsView: View {
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showSaveDialog = false
    @State private var presetName = ""

    var body: some View {
        List {
            Section {
                ForEach(InraAppearancePresetStore.official) { preset in
                    Button {
                        apply(preset)
                    } label: {
                        AppearancePresetRow(preset: preset)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("官方预设")
            } footer: {
                Text("点按即可应用。预设会一起替换显示模式、主题颜色、模块颜色和背景（含自定义图片）；当前外观不会自动保存。")
            }

            Section {
                if model.userAppearancePresets.isEmpty {
                    Text("还没有自己的预设。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .listRowBackground(Color.inraCard)
                } else {
                    ForEach(model.userAppearancePresets) { preset in
                        Button {
                            apply(preset)
                        } label: {
                            AppearancePresetRow(preset: preset)
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.inraCard)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                model.deleteAppearancePreset(id: preset.id)
                                InraHaptics.impact(.light, intensity: 0.55)
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                    }
                }

                Button {
                    presetName = "我的预设 \(model.userAppearancePresets.count + 1)"
                    showSaveDialog = true
                } label: {
                    Label("保存当前外观为预设", systemImage: "square.and.arrow.down")
                        .font(.inraSystem(size: 16, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }
                .listRowBackground(Color.inraCard)
            } header: {
                Text("我的预设")
            } footer: {
                Text("保存时会包含当前显示模式、主题颜色、颜色模式、模块颜色和背景（含自定义图片）。左滑可删除自己的预设；删除预设不会改动当前外观。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("外观预设")
        .navigationBarTitleDisplayMode(.inline)
        .alert("保存当前外观为预设", isPresented: $showSaveDialog) {
            TextField("预设名称", text: $presetName)
            Button("取消", role: .cancel) {}
            Button("保存") {
                let saved = model.saveCurrentAppearancePreset(named: presetName)
                presetName = ""
                InraHaptics.impact(.light, intensity: 0.7)
                _ = saved
            }
        } message: {
            Text("会保存当前显示模式、主题颜色、颜色模式、模块颜色和背景（含自定义图片）。")
        }
    }

    private func apply(_ preset: InraAppearancePreset) {
        if reduceMotion {
            model.applyAppearancePreset(preset)
        } else {
            withAnimation(.easeInOut(duration: 0.22)) {
                model.applyAppearancePreset(preset)
            }
        }
        InraHaptics.impact(.light, intensity: 0.8)
    }
}

private struct AppearancePresetRow: View {
    @EnvironmentObject private var model: InraAppModel
    let preset: InraAppearancePreset

    var body: some View {
        HStack(spacing: 12) {
            AppearancePresetSwatch(preset: preset)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(preset.name)
                        .font(.inraSystem(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                        .lineLimit(1)
                    if preset.isOfficial {
                        Text("官方")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Color.inraSecondaryText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.inraField, in: Capsule())
                    }
                }
                Text(preset.subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            Text("应用")
                .font(.inraSystem(size: 13, weight: .semibold))
                .foregroundStyle(model.themeColor.accent)
        }
        .contentShape(Rectangle())
    }
}

private struct AppearancePresetSwatch: View {
    let preset: InraAppearancePreset

    var body: some View {
        let mainUI = UIColor(inraHex: preset.mainColorHex)
        let isLight = mainUI?.inraIsLightBackground
            ?? (preset.appearanceModeRaw == InraAppearanceMode.light.rawValue)
        let scheme: ColorScheme = isLight ? .light : .dark
        let mainColor = Color(uiColor: mainUI ?? UIColor(hex: isLight ? 0xF2F2F7 : 0x151517))
        let cardHex = preset.moduleBackgroundColors["recovery"]
            ?? preset.moduleBackgroundColors["bodyBattery"]
            ?? "#050506"
        let cardColor = Color(uiColor: UIColor(inraHex: cardHex) ?? UIColor(hex: 0x050506))
        let theme = InraThemeColor(rawValue: preset.themeColorRaw) ?? .rose
        let accentHex = preset.moduleColors["bodyBattery"] ?? preset.moduleColors["recovery"]
        let accent = accentHex.flatMap(UIColor.init(inraHex:)).map(Color.init(uiColor:)) ?? theme.accent
        let topA = Color(uiColor: UIColor(inraHex: preset.topGlowColorAHex) ?? .gray)
        let topB = Color(uiColor: UIColor(inraHex: preset.topGlowColorBHex) ?? .gray)
        let single = Color(uiColor: UIColor(inraHex: preset.topGlowSingleHex) ?? .gray)
        let border = isLight ? Color.black.opacity(0.10) : Color.white.opacity(0.16)

        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(mainColor)

            if preset.topGlowEnabled {
                let colors: [Color] = preset.topGlowModeRaw == "single"
                    ? [single.opacity(0.82), single.opacity(0.16), .clear]
                    : [topA.opacity(0.85), topB.opacity(0.38), .clear]
                LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 5) {
                Capsule()
                    .fill(accent)
                    .frame(width: 23, height: 4)
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(cardColor)
                        .frame(width: 18, height: 17)
                        .overlay {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(border, lineWidth: 0.6)
                        }
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(cardColor)
                        .frame(width: 18, height: 17)
                        .overlay {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(border, lineWidth: 0.6)
                        }
                }
            }
            .padding(9)
        }
        .frame(width: 60, height: 60)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(border, lineWidth: 0.6)
        }
        .environment(\.colorScheme, scheme)
        .accessibilityHidden(true)
    }
}
