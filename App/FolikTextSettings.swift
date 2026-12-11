import SwiftUI

struct FolikTextSettings: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Help") {
                    NavigationLink {
                        help
                    } label: { Label("Using FolikText", systemImage: "questionmark.circle") }
                    .accessibilityIdentifier("settings.help")
                    Link(destination: URL(string: "mailto:team@x3n.network?subject=FolikText%20feedback")!) {
                        Label("Send Feedback", systemImage: "envelope")
                    }
                }
                Section("About & Privacy") {
                    NavigationLink {
                        privacy
                    } label: { Label("Privacy & License", systemImage: "hand.raised") }
                    Link(destination: URL(string: "https://x3n.network/opensource")!) {
                        Label("X3N Open Source Projects", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                        LabeledContent("Version", value: version)
                    }
                }
                Section("More from X3N") {
                    product("FolikPDF", "Read, edit, and organize PDFs", "6808051666", "settings.folikPDF")
                    product("Kelvik", "Maintenance logbook", "6769584519", "settings.kelvik")
                    product("PantryVault", "Pantry and household inventory", "6755187375", "settings.pantryVault")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Label("Done", systemImage: "checkmark") }
                }
            }
        }
    }

    private var help: some View {
        List {
            Section("Files & Drafts") {
                Text("Start with New File, or open an existing file from Files. A new file asks where to save on its first save.")
                Text("If the app closes before you save, look under Recovered Drafts on the Files screen. A recovered edit to an existing file can be saved as a copy.")
            }
            Section("Keyboard Shortcuts") {
                LabeledContent("Open from Files", value: "⌘O")
                LabeledContent("Save", value: "⌘S")
                LabeledContent("Find & Replace", value: "⌘F")
            }
        }.navigationTitle("Using FolikText")
    }

    private var privacy: some View {
        List {
            Section("Privacy") {
                Text("FolikText has no account, advertising, analytics, or sync service. Your chosen Files provider may sync the documents you save there.")
                Text("Recovery drafts stay in the app’s local storage and are excluded from device backups. You can remove one with Discard Draft.")
            }
            Section("License") {
                Text("FolikText is licensed under the MIT License. The full license is included with the source code.")
            }
        }.navigationTitle("Privacy & License")
    }

    private func product(_ name: String, _ detail: String, _ id: String, _ identifier: String) -> some View {
        Link(destination: URL(string: "https://apps.apple.com/app/id\(id)")!) {
            VStack(alignment: .leading, spacing: 3) {
                Text(name)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityIdentifier(identifier)
        .accessibilityHint("Opens in the App Store")
    }
}
