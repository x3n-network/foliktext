import FolikTextCore
import SwiftUI
import UniformTypeIdentifiers

@main struct FolikTextApp: App {
    @AppStorage(AppAppearance.preferenceKey) private var appearance: AppAppearance = .system

    init() { SharedFile.removeInterruptedShares() }

    var body: some Scene {
        WindowGroup {
            Workspace()
                .tint(Color(red: 0.16, green: 0.36, blue: 0.87))
                .background(WindowAppearance(appearance: appearance))
                .task { await TipTransactions.listen() }
        }
    }
}

private struct Workspace: View {
    @AppStorage("rememberRecent") private var rememberRecent = true
    @State private var recent: [RecentFile] = []
    private var history: RecentFiles { RecentFiles(directory: draftStore.directory.appending(path: "History")) }
    @State private var session: Session?
    @State private var picking = false
    @State private var settings = false
    @State private var opening = false
    @State private var pendingExternalFile: URL?
    @State private var issue: String?
    @State private var recoveryIssue = false
    @State private var recovered: [RecoveredDraft] = []

    private var draftStore: DraftStore {
        var directory = URL.applicationSupportDirectory.appending(path: "Drafts", directoryHint: .isDirectory)
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let flag = args.firstIndex(of: "-qa-draft-namespace"), args.indices.contains(flag + 1),
           let id = UUID(uuidString: args[flag + 1]) {
            directory = directory.appending(path: id.uuidString, directoryHint: .isDirectory)
        }
        #endif
        return DraftStore(directory: directory)
    }

    #if DEBUG
    private static let fixture = URL.documentsDirectory.appending(path: "RoundTrip-Folik.md")
    private var localQA: Bool { ProcessInfo.processInfo.arguments.contains("-open-local-fixture") }
    #endif

    var body: some View {
        NavigationStack {
            Group {
                if let session {
                    DocumentScreen(session: session, store: draftStore, pendingExternalFile: $pendingExternalFile,
                                   openExternalFile: { open($0) }, remember: { record($0) }) {
                        self.session = nil
                        pendingExternalFile = nil
                        loadDrafts()
                    }
                    .id(session.id)
                    .disabled(opening)
                } else {
                    landing
                }
            }
            .sheet(isPresented: $settings) { FolikTextSettings() }
            .sheet(isPresented: $picking) {
                FilesPicker { url in
                    picking = false
                    if let url { open(url) }
                }
            }
            .alert("Couldn’t Open File", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) {
                Button("OK", role: .cancel) { issue = nil }
            } message: { Text(issue ?? "") }
        }
        .onChange(of: rememberRecent, initial: true) { _, enabled in
            if enabled { recent = history.load() } else { clearHistory() }
        }
        .onOpenURL(perform: receiveExternalFile)
        .task {
            loadDrafts()
            #if DEBUG
            if localQA {
                if !FileManager.default.fileExists(atPath: Self.fixture.path) {
                    try? Data("# Field Notes\r\n\r\nA quiet place to write. 🌱\r\n\r\nYour text stays in Files.\r\n".utf8).write(to: Self.fixture, options: .atomic)
                }
            }
            #endif
        }
    }

    private var landing: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Image(systemName: "document")
                    .font(.system(.title, weight: .semibold))
                    .foregroundStyle(.tint)
                    .frame(width: 62, height: 62)
                    .background(.tint.opacity(0.12), in: .rect(cornerRadius: 18))
                    .accessibilityHidden(true)
                Text("FolikText").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                Text("Start a new document or edit a text file right where it lives.")
                    .font(.body).foregroundStyle(.secondary)
                Button { picking = true } label: { Label("Open from Files", systemImage: "folder") }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .accessibilityIdentifier("library.open")
                    .keyboardShortcut("o", modifiers: .command)
                    .disabled(opening)
                    Menu {
                        Button { session = .init(new: .plainText) } label: { Label("Plain Text", systemImage: "doc.text") }
                            .accessibilityIdentifier("library.newText")
                        Button { session = .init(new: .markdown) } label: { Label("Markdown", systemImage: "number") }
                            .accessibilityIdentifier("library.newMarkdown")
                    } label: { Label("New File", systemImage: "plus") }
                        .buttonStyle(.bordered).controlSize(.large)
                        .accessibilityIdentifier("library.new")
                        .disabled(opening)
                #if DEBUG
                if localQA {
                    Button("Open Local QA Fixture") { open(Self.fixture) }
                        .accessibilityIdentifier("qa.localFixture")
                }
                #endif
                if opening { ProgressView("Opening file…") }
                if recoveryIssue {
                    Text("Couldn’t read local drafts.").font(.footnote).foregroundStyle(.secondary)
                    Button("Retry Draft Recovery", action: loadDrafts)
                }
                if !recovered.isEmpty {
                    Divider()
                    Text("Recovered Drafts").font(.headline).accessibilityAddTraits(.isHeader)
                    ForEach(recovered) { item in
                        Button { restore(item) } label: { Label(item.name, systemImage: "clock.arrow.circlepath") }
                            .accessibilityIdentifier("library.recover")
                            .disabled(opening)
                    }
                    Text("Recovered drafts are separate from the original files.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if rememberRecent && !recent.isEmpty {
                    Divider()
                    HStack {
                        Text("Recent Files").font(.headline).accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button("Clear", action: clearHistory)
                            .accessibilityLabel("Clear Recent Files")
                            .accessibilityIdentifier("library.clearRecent")
                    }
                    ForEach(recent) { item in
                        Button {
                            do { open(try item.resolve(), replacing: item.id) }
                            catch { issue = "Choose this document again using Open from Files." }
                        } label: {
                            HStack {
                                Image(systemName: "doc.text").foregroundStyle(.tint)
                                Text(item.name).lineLimit(2).truncationMode(.middle)
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 14).frame(minHeight: 50)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                        }.buttonStyle(.plain).disabled(opening).accessibilityIdentifier("library.recent")
                    }
                }
            }
            .frame(maxWidth: 410, alignment: .leading)
            .padding(28)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Files")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { settings = true } label: { Label("Settings", systemImage: "gearshape") }
                    .accessibilityIdentifier("library.settings")
            }
        }
    }

    private func loadDrafts() {
        do { recovered = try draftStore.recover(); recoveryIssue = false }
        catch { recoveryIssue = true }
    }

    private func restore(_ item: RecoveredDraft) {
        do { session = try Session(recovered: item) }
        catch { issue = error.localizedDescription }
    }

    private func receiveExternalFile(_ url: URL) {
        guard url.isFileURL, ["txt", "md", "markdown"].contains(url.pathExtension.lowercased()),
              !opening, pendingExternalFile == nil else { return }
        settings = false
        picking = false
        if session == nil { open(url) }
        else { pendingExternalFile = url }
    }

    private func record(_ url: URL, replacing id: UUID? = nil) {
        guard rememberRecent else { return }
        if let list = try? history.remember(url, replacing: id) { recent = list }
    }

    private func clearHistory() {
        do { try history.clear(); recent = [] }
        catch { issue = "Couldn’t clear recent files. Please try again." }
    }

    private func open(_ url: URL, replacing id: UUID? = nil) {
        guard !opening else { return }
        opening = true
        Task {
            defer { opening = false }
            do {
                session = Session(url: url, file: try await Disk.open(url))
                record(url, replacing: id)
            }
            catch { issue = error.localizedDescription }
        }
    }
}

struct Session {
    // This identity changes only when a different file session opens, not on save or resize.
    let id: UUID
    var url: URL?
    var name: String
    var isNew = false
    var file: TextFile
    let initialDraft: String
    var isMarkdown: Bool { ["md", "markdown"].contains(URL(fileURLWithPath: name).pathExtension.lowercased()) }

    init(url: URL, file: TextFile) {
        self.id = UUID()
        self.url = url
        self.name = url.lastPathComponent
        self.file = file
        self.initialDraft = file.text
    }

    enum Format: String { case plainText = "txt", markdown = "md" }

    init(new format: Format) {
        id = UUID()
        url = nil
        name = "Untitled." + format.rawValue
        file = .empty
        initialDraft = ""
        isNew = true
    }

    init(recovered: RecoveredDraft) throws {
        id = recovered.id
        url = nil
        name = recovered.name
        isNew = recovered.isNew == true
        file = isNew ? .empty : try TextFile(recovering: recovered)
        initialDraft = recovered.text
    }
}

enum Disk {
    @concurrent static func open(_ url: URL) async throws -> TextFile { try TextFile.open(url) }
    @concurrent static func save(_ draft: String, file: TextFile, at url: URL) async throws -> TextFile {
        try file.save(draft, at: url)
    }
}


private struct FilesPicker: UIViewControllerRepresentable {
    let selection: (URL?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(selection: selection) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        // Providers often give extensionless or custom text files a generic data type.
        // The coordinated reader validates what we can edit, not the picker's type filter.
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.data], asCopy: false)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) { }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let selection: (URL?) -> Void
        init(selection: @escaping (URL?) -> Void) { self.selection = selection }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { selection(urls.first) }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { selection(nil) }
    }
}
