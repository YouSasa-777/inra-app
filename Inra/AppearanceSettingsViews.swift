import SwiftUI
import UIKit

struct ThemeColorSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section {
                ForEach(InraColorMode.allCases) { mode in
                    Button {
                        selectColorMode(mode)
                    } label: {
                        HStack(spacing: 14) {
                            colorModeIcon(mode)
                                .frame(width: 46, height: 46)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(mode.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Text(mode.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Spacer(minLength: 8)
                            if model.colorMode == mode {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(Color.inraAccent)
                                    .accessibilityLabel("当前选择")
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("配色方式")
            } footer: {
                Text("「主题色」让所有图标和圆环跟随所选主题色；「功能色」按每个模块的含义和数值自动着色。主题色仍用于按钮、导航和强调文字。")
            }

            Section {
                ForEach(InraThemeColor.allCases) { theme in
                    Button {
                        select(theme)
                    } label: {
                        HStack(spacing: 14) {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(theme.gradient)
                                .frame(width: 46, height: 46)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.26), lineWidth: 0.7)
                                }
                                .shadow(color: theme.accent.opacity(0.28), radius: 8, x: 0, y: 4)
                                .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(theme.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Text(theme.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Spacer(minLength: 8)
                            if model.themeColor == theme {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(theme.accent)
                                    .accessibilityLabel("当前选择")
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("主题颜色")
            } footer: {
                Text("主题色会跟随这一项变化；浅色与深色模式会自动调整明暗。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("主题颜色")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func select(_ theme: InraThemeColor) {
        guard theme != model.themeColor else { return }
        model.setThemeColor(theme)
        InraHaptics.impact(.light, intensity: 0.7)
    }

    private func selectColorMode(_ mode: InraColorMode) {
        guard mode != model.colorMode else { return }
        model.setColorMode(mode)
        InraHaptics.impact(.light, intensity: 0.7)
    }

    @ViewBuilder
    private func colorModeIcon(_ mode: InraColorMode) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.inraField)
            if mode == .theme {
                Image(systemName: mode.icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
            } else {
                HStack(spacing: 3) {
                    Circle().fill(InraModulePalette.green).frame(width: 7, height: 7)
                    Circle().fill(InraModulePalette.yellow).frame(width: 7, height: 7)
                    Circle().fill(InraModulePalette.blue).frame(width: 7, height: 7)
                    Circle().fill(InraModulePalette.purple).frame(width: 7, height: 7)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct AppearanceModeSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section {
                ForEach(InraAppearanceMode.allCases) { mode in
                    Button {
                        select(mode)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: mode.icon)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(Color.inraAccent)
                                .frame(width: 30)
                            Text(mode.name)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Color.inraText)
                            Spacer(minLength: 8)
                            if model.appearanceMode == mode {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(Color.inraAccent)
                                    .accessibilityLabel("当前选择")
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("显示模式")
            } footer: {
                Text("「跟随系统」会随 iPhone 的显示与亮度设置自动切换；也可以固定为浅色或深色。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("显示模式")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func select(_ mode: InraAppearanceMode) {
        guard mode != model.appearanceMode else { return }
        model.setAppearanceMode(mode)
        InraHaptics.impact(.light, intensity: 0.7)
    }
}

struct AppIconSettingsView: View {
    @State private var currentIcon: InraAppIcon = .radiance
    @State private var isChanging = false
    @State private var errorMessage: String?

    var body: some View {
        List {
            Section {
                ForEach(InraAppIcon.allCases) { icon in
                    Button {
                        select(icon)
                    } label: {
                        HStack(spacing: 14) {
                            Image(icon.previewAsset)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 58, height: 58)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.6)
                                }
                                .shadow(color: Color.black.opacity(0.18), radius: 8, x: 0, y: 4)
                                .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(icon.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Text(icon.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Spacer(minLength: 8)
                            if currentIcon == icon {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(Color.inraAccent)
                                    .accessibilityLabel("当前图标")
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(isChanging)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("主屏幕图标")
            } footer: {
                Text("切换时系统会弹出确认提示。只会更换 iPhone 主屏幕上的 Inra 图标，不会改变 App 数据或 Apple 健康中的记录。")
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(Color.red)
                        .listRowBackground(Color.inraCard)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("图标")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            currentIcon = InraAppIcon.currentFromSystem
        }
    }

    private func select(_ icon: InraAppIcon) {
        guard !isChanging, icon != currentIcon else { return }
        isChanging = true
        errorMessage = nil
        UIApplication.shared.setAlternateIconName(icon.alternateName) { error in
            DispatchQueue.main.async {
                isChanging = false
                if let error {
                    errorMessage = "切换失败：\(error.localizedDescription)"
                } else {
                    currentIcon = icon
                    InraHaptics.impact(.light, intensity: 0.8)
                }
            }
        }
    }
}
