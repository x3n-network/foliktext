import SwiftUI
import UIKit

enum AppAppearance: String {
    static let preferenceKey = "app.appearance"

    case system, light, dark

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }
}

// Apply at the window so an already presented Settings sheet updates as well.
struct WindowAppearance: UIViewRepresentable {
    let appearance: AppAppearance

    func makeUIView(context: Context) -> WindowProbe { WindowProbe() }

    func updateUIView(_ view: WindowProbe, context: Context) {
        view.style = appearance.interfaceStyle
    }

    final class WindowProbe: UIView {
        var style: UIUserInterfaceStyle = .unspecified {
            didSet { applyStyle() }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            applyStyle()
        }

        private func applyStyle() {
            guard let window, window.overrideUserInterfaceStyle != style else { return }
            window.overrideUserInterfaceStyle = style
        }
    }
}

struct FolikTextSettings: View {
    @AppStorage("rememberRecent") private var rememberRecent = true
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppAppearance.preferenceKey) private var appearance: AppAppearance = .system
    @AppStorage(NumberedTextView.preferenceKey) private var showLineNumbers = false

    var body: some View {
        NavigationStack {
            List {
                Section("Appearance") {
                    Picker("Appearance", selection: $appearance) {
                        Text("System").tag(AppAppearance.system)
                        Text("Light").tag(AppAppearance.light)
                        Text("Dark").tag(AppAppearance.dark)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("settings.appearance")
                }
                Section("Editor") {
                    Toggle("Show Line Numbers", isOn: $showLineNumbers)
                        .accessibilityIdentifier("settings.lineNumbers")
                    Toggle("Remember Recent Files", isOn: $rememberRecent)
                        .accessibilityIdentifier("settings.recents")
                }
                Section("Help") {
                    NavigationLink { help } label: { Label("Using FolikText", systemImage: "questionmark.circle") }
                        .accessibilityIdentifier("settings.help")
                }
                Section("X3N") {
                    external("Company Website", "x3n.network", "globe", "https://x3n.network/")
                    external("Open Source Project", "Source code and contributions", "chevron.left.forwardslash.chevron.right", "https://github.com/x3n-network/foliktext")
                    external("Send Feedback", "team@x3n.network", "envelope", "mailto:team@x3n.network?subject=FolikText%20feedback")
                }
                Section("Privacy") {
                    NavigationLink { privacy } label: { Label("Privacy & Local Drafts", systemImage: "hand.raised") }
                }
                Section("What FolikText can do") {
                    Label("Edit plain text and Markdown", systemImage: "square.and.pencil")
                    Label("Find text and jump to a line", systemImage: "magnifyingglass")
                    Label("Save in Files or share a copy", systemImage: "folder")
                }
                Section { TipJar() }
                Section("More from X3N") {
                    product("FolikPDF", "Read, edit, and organize PDFs", "6808051666", "settings.folikPDF", "MoreFolikPDFIcon")
                    product("Kelvik", "Maintenance logbook", "6769584519", "settings.kelvik", "MoreKelvikIcon")
                    product("PantryVault", "Pantry and household inventory", "6755187375", "settings.pantryVault", "MorePantryVaultIcon")
                }
                Section("Legal") {
                    external("Apple Standard EULA", "View App Store license terms", "doc.text", "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")
                        .accessibilityIdentifier("settings.eula")
                    external("MIT License", "View the source code license", "chevron.left.forwardslash.chevron.right", "https://github.com/x3n-network/foliktext/blob/main/LICENSE")
                    if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                        LabeledContent("Version", value: version)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Label("Done", systemImage: "checkmark") }
                }
            }
        }
        .background(WindowAppearance(appearance: appearance))
    }

    private var help: some View {
        List {
            Section("Files & Drafts") {
                Text("Tap New File to start a draft, or Open from Files to edit an existing document. When you first save a new file, choose its name and location.")
                Text("If the app closes before you save, look under Recovered Drafts on the Files screen. A recovered edit to an existing file can be saved as a copy.")
            }
            Section("Find Your Place") {
                Text("Tap the magnifying glass to find or replace text. Tap the format label above the editor to jump to a line or Markdown heading.")
                Text("To show line numbers, go to Settings, then Editor. Wrapped text doesn’t add extra numbers.")
            }
        }.navigationTitle("Using FolikText")
    }

    private var privacy: some View {
        List {
            Section("Privacy") {
                Text("FolikText has no account, advertising, analytics, or sync service. Your chosen Files provider may sync the documents you save there.")
                Text("Recent Files keeps up to five names and file references on this device. Clear the list in Files or turn off Remember Recent Files in Settings. Neither action deletes your documents.")
                Text("Recovery drafts stay in the app’s local storage and are excluded from device backups. You can remove one with Discard Draft.")
            }
        }.navigationTitle("Privacy & Local Drafts")
    }

    private func external(_ title: String, _ detail: String, _ icon: String, _ address: String) -> some View {
        Link(destination: URL(string: address)!) {
            linkRow(title, detail) {
                Image(systemName: icon).foregroundStyle(.tint)
            }
        }
    }

    private func linkRow<Icon: View>(_ name: String, _ detail: String, @ViewBuilder icon: () -> Icon) -> some View {
        HStack(spacing: 12) {
            icon().frame(width: 36).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(name).foregroundStyle(Color(uiColor: .label))
                Text(detail).font(.subheadline).foregroundStyle(Color(uiColor: .secondaryLabel))
            }
            Spacer(minLength: 8)
            Image(systemName: "arrow.up.right")
                .font(.footnote.weight(.semibold)).foregroundStyle(.tint)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private func product(_ name: String, _ detail: String, _ id: String, _ identifier: String, _ artwork: String) -> some View {
        Link(destination: URL(string: "https://apps.apple.com/app/id\(id)")!) {
            linkRow(name, detail) {
                Image(decorative: artwork).resizable().scaledToFit().frame(width: 36, height: 36)
                    .clipShape(.rect(cornerRadius: 8)).accessibilityHidden(true)
            }
        }
        .accessibilityIdentifier(identifier)
        .accessibilityHint("Opens in the App Store")
    }
}
