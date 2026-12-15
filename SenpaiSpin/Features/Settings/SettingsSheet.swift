import SwiftUI

/// 設定画面。ホーム画面のバーの歯車から開く。
/// 効果音・触覚の ON / OFF、外観のモード、バージョン・ライセンス・著作権表示。
/// 値は `@AppStorage` で、ホーム画面・アプリの根と同じ鍵・同じ既定値で持つ。
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Config.soundEnabledKey) private var soundEnabled = true
    @AppStorage(Config.hapticsEnabledKey) private var hapticsEnabled = true
    @AppStorage(Config.appearanceModeKey) private var appearanceMode = AppearanceMode.default
    @Environment(ProStore.self) private var pro
    @State private var showingPro = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if pro.isPro {
                        Label(L10n.proOwned, systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Theme.ink)
                    } else {
                        Button(L10n.proSeeMore, systemImage: "sparkles") { showingPro = true }
                            .foregroundStyle(Theme.shuText)
                            .accessibilityIdentifier("settings_pro")
                        Button(L10n.proRestore, systemImage: "arrow.clockwise") {
                            Task { await pro.restore() }
                        }
                        .foregroundStyle(Theme.shuText)
                    }
                } header: {
                    sectionHeader(L10n.proTitle)
                }

                Section {
                    Toggle(L10n.soundEffects, isOn: $soundEnabled)
                        .accessibilityIdentifier("sound_toggle")
                    Toggle(L10n.haptics, isOn: $hapticsEnabled)
                        .accessibilityIdentifier("haptics_toggle")
                } header: {
                    sectionHeader(L10n.soundSection)
                } footer: {
                    sectionFooter(L10n.soundFooter)
                }

                Section {
                    Picker(L10n.appearance, selection: $appearanceMode) {
                        ForEach(AppearanceMode.allCases, id: \.self) { mode in
                            Text(L10n.appearanceName(mode)).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .accessibilityIdentifier("appearance_picker")
                } header: {
                    sectionHeader(L10n.appearance)
                }

                Section {
                    LabeledContent(L10n.version, value: Self.versionText)
                    NavigationLink(L10n.licenses) {
                        LicensesView()
                    }
                    .accessibilityIdentifier("licenses_link")
                } header: {
                    sectionHeader(L10n.about)
                }

                Section {
                    CopyrightNoticeView()
                        .padding(.vertical, 4)
                } header: {
                    sectionHeader(L10n.copyright)
                }
            }
            .font(Theme.Typography.font(.body))
            .foregroundStyle(Theme.ink)
            .tint(Theme.shu)
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .sheet(isPresented: $showingPro) {
                ProSheet()
            }
            .navigationTitle(L10n.settings)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(L10n.settings)
                        .font(Theme.Typography.font(.headline))
                        .foregroundStyle(Theme.ink)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.done) { dismiss() }
                        .font(Theme.Typography.barButton)
                        .accessibilityIdentifier("settings_done")
                }
            }
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(Theme.Typography.listSectionHeader)
            .foregroundStyle(Theme.ink)
            .textCase(nil)
    }

    private func sectionFooter(_ text: String) -> some View {
        Text(text)
            .font(Theme.Typography.listSectionFooter)
            .foregroundStyle(Theme.subInk)
    }

    /// 「1.0.0 (12)」の形のバージョン。
    static var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }
}

/// 同梱したもののライセンス。今は書体（Zen Maru Gothic）だけ。全文は原文のまま出す。
struct LicensesView: View {
    var body: some View {
        List {
            NavigationLink(AppFont.familyName) {
                LicenseTextView(title: AppFont.familyName, text: Self.fontLicense)
            }
            .accessibilityIdentifier("license_font")
        }
        .font(Theme.Typography.font(.body))
        .foregroundStyle(Theme.ink)
        .scrollContentBackground(.hidden)
        .background(Theme.paper)
        .navigationTitle(L10n.licenses)
    }

    /// 同梱した SIL Open Font License 1.1 の全文（段落の中の改行をつないだもの。`LicenseText.reflow`）。読めなければ空。
    static var fontLicense: String {
        guard let url = Bundle.main.url(forResource: AppFont.licenseResource, withExtension: AppFont.licenseExtension),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { return "" }
        return LicenseText.reflow(text)
    }
}

/// ライセンスの全文。
private struct LicenseTextView: View {
    let title: String
    let text: String

    var body: some View {
        ScrollView {
            Text(text)
                .font(Theme.Typography.font(.footnote))
                .foregroundStyle(Theme.ink)
                .textSelection(.enabled)
                .padding(Theme.Layout.screenPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.paper)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    SettingsSheet()
        .environment(ProStore(listensForUpdates: false))
}
