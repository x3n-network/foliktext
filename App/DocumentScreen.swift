import FolikTextCore
import SwiftUI
import UniformTypeIdentifiers

struct DocumentScreen: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var session: Session
    @State private var editorActions = EditorActions()
    @State private var draft: String
    @State private var saving = false
    @State private var issue: String?
    @State private var confirmingClose = false
    @State private var showWidePreview = false
    @State private var showPreviewSheet = false
    @State private var info: DocumentMetrics?
    @State private var outline: [MarkdownHeading] = []
    @State private var pendingLine: Int?
    @State private var didSave = false
    @State private var historyIssue = false
    @State private var export: CopyDocument?
    @State private var exporting = false
    @State private var copyIssue: String?
    @State private var sharedFile: SharedFile?
    @State private var shareIssue: String?
    @Binding var pendingExternalFile: URL?
    let store: DraftStore
    let openExternalFile: (URL) -> Void
    let close: () -> Void

    init(session: Session, store: DraftStore, pendingExternalFile: Binding<URL?>,
         openExternalFile: @escaping (URL) -> Void, close: @escaping () -> Void) {
        _session = State(initialValue: session)
        _draft = State(initialValue: session.initialDraft)
        _pendingExternalFile = pendingExternalFile
        self.store = store
        self.openExternalFile = openExternalFile
        self.close = close
    }

    private var dirty: Bool { !draft.utf8.elementsEqual(session.file.text.utf8) }

    private var recovered: Bool { session.url == nil && !session.isNew }
    private var editableText: Binding<String> {
        Binding(get: { draft }, set: { newText in
            draft = newText
            checkpoint()
        })
    }

    var body: some View {
        GeometryReader { proxy in
            let wide = sizeClass == .regular && proxy.size.width >= 620
            let preview = session.isMarkdown && showWidePreview && wide
            let fold = division(in: proxy)
            EditorLayout(divider: fold, preview: preview) {
                VStack(spacing: 0) {
                    HStack {
                        Button {
                            outline = session.isMarkdown ? MarkdownOutline.headings(in: draft) : []
                            info = DocumentMetrics(draft)
                        } label: {
                            Label(session.isMarkdown ? "Markdown" : "Plain Text", systemImage: "info.circle")
                                .font(.caption.weight(.semibold))
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.tint)
                        .accessibilityLabel("Document Info")
                        .accessibilityIdentifier("document.info")
                        Spacer(minLength: 8)
                        Text(historyIssue ? "Draft backup unavailable" : saving ? "Saving…" : recovered ? "Recovered draft" : dirty ? "Unsaved changes" : didSave ? "Saved to Files" : session.isNew ? "New file" : "In Files")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                    Divider().accessibilityHidden(true)
                    NativeEditor(text: editableText, actions: editorActions)
                }
                if preview { previewPane }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { if dirty || recovered { confirmingClose = true } else { close() } } label: {
                        Label("Close File", systemImage: "xmark")
                    }
                    .disabled(saving || exporting)
                    .accessibilityIdentifier("document.close")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { editorActions.findAndReplace() } label: {
                        Label("Find & Replace", systemImage: "magnifyingglass")
                    }
                    .keyboardShortcut("f", modifiers: .command)
                    .accessibilityIdentifier("document.find")
                }
                if session.isMarkdown {
                    ToolbarItem(placement: .secondaryAction) {
                        Button {
                            if wide { showWidePreview.toggle() } else { showPreviewSheet = true }
                        } label: {
                            Label(preview ? "Hide Preview" : "Markdown Preview", systemImage: preview ? "eye.slash" : "eye")
                        }
                        .accessibilityIdentifier("document.preview")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(action: shareFile) { Label("Share File", systemImage: "square.and.arrow.up") }
                        .accessibilityIdentifier("document.share")
                        .accessibilityHint(dirty || recovered || session.isNew ? "Shares a copy of the current draft without saving." : "Shares a copy of the saved file.")
                        .disabled(saving || exporting || sharedFile != nil)
                }
                ToolbarItem(placement: .primaryAction) {
                    if recovered {
                        Button(action: saveCopy) { Label("Save a Copy", systemImage: "document.on.document") }
                            .accessibilityIdentifier("document.saveCopy")
                            .keyboardShortcut("s", modifiers: .command)
                            .disabled(exporting)
                    } else {
                        Button { save() } label: { Label("Save", systemImage: "checkmark") }
                            .accessibilityIdentifier("document.save")
                            .keyboardShortcut("s", modifiers: .command)
                            .disabled((!dirty && !session.isNew) || saving || exporting)
                    }
                }
            }
        }
        .navigationTitle(session.name)
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(uiColor: .systemBackground))
        .sheet(isPresented: Binding(get: { info != nil }, set: { if !$0 { info = nil } }), onDismiss: {
            if let line = pendingLine {
                pendingLine = nil
                editorActions.goToLine(line)
            }
        }) {
            if let info {
                DocumentInfoSheet(metrics: info, headings: outline) { pendingLine = $0 }
            }
        }
        .sheet(isPresented: $showPreviewSheet) {
            NavigationStack {
                previewPane
                    .navigationTitle("Markdown Preview")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button { showPreviewSheet = false } label: { Label("Done", systemImage: "checkmark") }
                        }
                    }
            }
        }
        .confirmationDialog("Close without saving?", isPresented: $confirmingClose, titleVisibility: .visible) {
            Button("Keep Draft and Close") { if checkpoint() { close() } }
            Button("Discard Draft", role: .destructive) { discardDraft() }
            Button("Keep Editing", role: .cancel) { }
        } message: { Text("Your original file won’t be changed.") }
        .sheet(item: $sharedFile) { FileActivitySheet(file: $0) }
        .alert("Couldn’t Share File", isPresented: Binding(get: { shareIssue != nil }, set: { if !$0 { shareIssue = nil } })) {
            Button("OK", role: .cancel) { shareIssue = nil }
        } message: { Text(shareIssue ?? "") }
        .alert("Open Another File?", isPresented: Binding(
            get: { pendingExternalFile != nil && canConfirmExternalOpen },
            set: { if !$0 { pendingExternalFile = nil } }
        ), presenting: pendingExternalFile) { url in
            Button(dirty || recovered ? "Keep Draft and Open" : "Open File") {
                pendingExternalFile = nil
                if !(dirty || recovered) || checkpoint() { openExternalFile(url) }
            }
            Button("Keep Editing", role: .cancel) { pendingExternalFile = nil }
        } message: { url in
            Text(dirty || recovered
                 ? "Open \(url.lastPathComponent)? Your current changes will be kept as a local draft."
                 : "Open \(url.lastPathComponent) instead of the current file?")
        }
        .alert("Couldn’t Save Original", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) {
            Button("Save a Copy", action: saveCopy).accessibilityIdentifier("document.saveCopy")
            Button("Keep Editing", role: .cancel) { issue = nil }
        } message: { Text(issue ?? "") }
        .fileExporter(isPresented: $exporting, document: export, contentTypes: [copyType],
                      defaultFilename: session.isNew ? session.name : copyName) { result in
            let sent = export
            export = nil
            switch result {
            case .success(let url):
                if session.isNew, let sent {
                    do {
                        session.file = try TextFile(sent.bytes)
                        session.url = url
                        session.name = url.lastPathComponent
                        session.isNew = false
                        didSave = true
                        checkpoint()
                    } catch {
                        copyIssue = error.localizedDescription
                    }
                } else if recovered, let sent, draft.utf8.elementsEqual(sent.text.utf8) {
                    discardDraft()
                }
            case .failure(let error): copyIssue = error.localizedDescription
            }
        } onCancellation: {
            export = nil
        }
        .alert("Couldn’t Finish", isPresented: Binding(get: { copyIssue != nil }, set: { if !$0 { copyIssue = nil } })) {
            Button("OK", role: .cancel) { copyIssue = nil }
        } message: { Text(copyIssue ?? "") }
    }

    private var canConfirmExternalOpen: Bool {
        !saving && !exporting && sharedFile == nil && info == nil && !showPreviewSheet
            && !confirmingClose && issue == nil && copyIssue == nil && shareIssue == nil
    }

    private var previewPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(draft.components(separatedBy: "\n\n").enumerated()), id: \.offset) { _, paragraph in
                    let heading = paragraph.prefix(while: { $0 == "#" }).count
                    let isHeading = (1...6).contains(heading) && paragraph.dropFirst(heading).first == " "
                    let source = isHeading ? String(paragraph.dropFirst(heading + 1)) : paragraph
                    let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
                    Text((try? AttributedString(markdown: source, options: options)) ?? AttributedString(source))
                        .font(isHeading ? (heading == 1 ? .title.bold() : .headline) : .body)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: 650, alignment: .leading)
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color(uiColor: .secondarySystemBackground))
        .accessibilityIdentifier("document.markdownPreview")
    }

    private func division(in proxy: GeometryProxy) -> CGRect? {
        if #available(iOS 27.1, *) {
            return proxy.reservedRegions(kind: .division, layoutDirectionBehavior: .fixed)
                .first(where: \.isActive)?.frame
        }
        return nil
    }

    private var copyType: UTType { session.isMarkdown ? CopyDocument.markdown : .plainText }

    private var copyName: String {
        let original = URL(fileURLWithPath: session.name)
        let extensionName = session.isMarkdown ? "md" : "txt"
        return original.deletingPathExtension().lastPathComponent + " Copy." + extensionName
    }

    private func saveCopy() {
        issue = nil
        export = CopyDocument(text: draft, bytes: session.file.encoded(draft))
        exporting = true
    }

    private func shareFile() {
        // A clean snapshot is the exact bytes read or written by the last coordinated operation.
        // A draft is encoded using the same rules as Save but never touches the original.
        do { sharedFile = try SharedFile(name: session.name, bytes: session.file.encoded(draft)) }
        catch { shareIssue = error.localizedDescription }
    }

    @discardableResult private func checkpoint() -> Bool {
        do {
            if dirty || recovered {
                try store.record(.init(id: session.id, name: session.name, text: draft, bytes: session.file.encoded(draft), isNew: session.isNew ? true : nil))
            } else {
                try store.remove(session.id)
            }
            historyIssue = false
            return true
        } catch {
            historyIssue = true
            return false
        }
    }

    private func discardDraft() {
        do { try store.remove(session.id); close() }
        catch { copyIssue = "The local draft couldn’t be removed. Your text is still open." }
    }

    private func save() {
        guard !saving, !exporting else { return }
        if session.isNew {
            // Validate before handing bytes to Files; do not discover an invalid document after creating it.
            do {
                let bytes = session.file.encoded(draft)
                _ = try TextFile(bytes)
                export = CopyDocument(text: draft, bytes: bytes)
                exporting = true
            } catch { copyIssue = error.localizedDescription }
            return
        }
        guard dirty, let url = session.url else { return }
        let pending = draft
        let original = session
        saving = true
        Task {
            defer { saving = false }
            do {
                session.file = try await Disk.save(pending, file: original.file, at: url)
                didSave = true
                checkpoint()
            } catch {
                issue = error.localizedDescription
            }
        }
    }
}

// Repositions the same editor subview; resizing does not reconstruct its text input.
private struct EditorLayout: Layout {
    let divider: CGRect?
    let preview: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let editor = subviews.first else { return }
        let frame = CGRect(origin: .zero, size: bounds.size)
        func place(_ view: LayoutSubview, in rect: CGRect) {
            view.place(at: CGPoint(x: bounds.minX + rect.minX, y: bounds.minY + rect.minY),
                       anchor: UnitPoint(x: 0, y: 0), proposal: ProposedViewSize(rect.size))
        }
        if let divider, !frame.intersection(divider).isEmpty {
            let hinge = frame.intersection(divider)
            let a: CGRect
            let b: CGRect
            if hinge.height > hinge.width {
                a = CGRect(x: 0, y: 0, width: hinge.minX, height: frame.height)
                b = CGRect(x: hinge.maxX, y: 0, width: frame.width - hinge.maxX, height: frame.height)
            } else {
                a = CGRect(x: 0, y: 0, width: frame.width, height: hinge.minY)
                b = CGRect(x: 0, y: hinge.maxY, width: frame.width, height: frame.height - hinge.maxY)
            }
            if preview, let second = subviews.dropFirst().first {
                place(editor, in: a)
                place(second, in: b)
            } else {
                place(editor, in: b.width * b.height > a.width * a.height ? b : a)
            }
        } else if preview, let second = subviews.dropFirst().first {
            let firstWidth = (frame.width - 1) * 0.54
            place(editor, in: CGRect(x: 0, y: 0, width: firstWidth, height: frame.height))
            place(second, in: CGRect(x: firstWidth + 1, y: 0, width: frame.width - firstWidth - 1, height: frame.height))
        } else {
            place(editor, in: frame)
        }
    }
}

@MainActor private final class EditorActions {
    weak var editor: UITextView?

    func findAndReplace() {
        editor?.findInteraction?.presentFindNavigator(showingReplace: true)
    }

    func goToLine(_ line: Int) {
        guard let editor, let offset = DocumentMetrics(editor.text ?? "").offset(forLine: line) else { return }
        editor.findInteraction?.dismissFindNavigator()
        editor.becomeFirstResponder()
        let range = NSRange(location: offset, length: 0)
        editor.selectedRange = range
        editor.scrollRangeToVisible(range)
    }
}

private struct NativeEditor: UIViewRepresentable {
    @Binding var text: String
    let actions: EditorActions

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    func makeUIView(context: Context) -> UITextView {
        let editor = UITextView(usingTextLayoutManager: true)
        editor.delegate = context.coordinator
        editor.isFindInteractionEnabled = true
        actions.editor = editor
        editor.text = text
        editor.font = .preferredFont(forTextStyle: .body)
        editor.adjustsFontForContentSizeCategory = true
        editor.backgroundColor = .clear
        editor.textColor = .label
        editor.textContainerInset = UIEdgeInsets(top: 16, left: 16, bottom: 26, right: 16)
        editor.keyboardDismissMode = .interactive
        editor.alwaysBounceVertical = true
        editor.smartQuotesType = .no
        editor.smartDashesType = .no
        editor.smartInsertDeleteType = .no
        editor.accessibilityLabel = "Document text"
        editor.accessibilityIdentifier = "document.editor"
        return editor
    }

    func updateUIView(_ editor: UITextView, context: Context) {
        context.coordinator.text = $text
        editor.isEditable = context.environment.isEnabled
        // UIKit owns the live selection, scroll view, and marked text during typing.
        if editor.markedTextRange == nil && !(editor.text ?? "").utf8.elementsEqual(text.utf8) { editor.text = text }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var text: Binding<String>
        init(text: Binding<String>) { self.text = text }
        func textViewDidChange(_ view: UITextView) { text.wrappedValue = view.text ?? "" }
    }
}
