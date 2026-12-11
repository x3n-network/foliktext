import FolikTextCore
import SwiftUI

struct DocumentInfoSheet: View {
    let metrics: DocumentMetrics
    let headings: [MarkdownHeading]
    let jump: (Int) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var line = ""

    private var target: Int? {
        guard let number = Int(line.trimmingCharacters(in: .whitespacesAndNewlines)),
              metrics.offset(forLine: number) != nil else { return nil }
        return number
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Counts") {
                    LabeledContent("Words", value: metrics.wordCount.formatted())
                        .accessibilityIdentifier("document.info.words")
                    LabeledContent("Characters", value: metrics.characterCount.formatted())
                    LabeledContent("Lines", value: metrics.lineCount.formatted())
                }
                if !headings.isEmpty {
                    Section("Outline") {
                        ForEach(headings) { heading in
                            Button {
                                go(to: heading.line)
                            } label: {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(heading.title).foregroundStyle(.primary)
                                        .padding(.leading, CGFloat(heading.level - 1) * 9)
                                    Spacer(minLength: 8)
                                    Text(heading.line.formatted()).font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                .contentShape(Rectangle())
                            }
                            .accessibilityLabel("\(heading.title), level \(heading.level), line \(heading.line)")
                            .accessibilityIdentifier("document.outline.\(heading.line)")
                        }
                    }
                }
                Section {
                    TextField("Line Number", text: $line)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("document.info.line")
                    Button("Go to Line", action: go)
                        .disabled(target == nil)
                        .accessibilityIdentifier("document.info.go")
                } header: {
                    Text("Go to Line")
                } footer: {
                    Text("Enter a line number from 1 to \(metrics.lineCount.formatted()).")
                }
            }
            .navigationTitle("Document Info")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Label("Done", systemImage: "checkmark") }
                }
            }
        }
    }

    private func go() {
        guard let target else { return }
        go(to: target)
    }

    private func go(to line: Int) {
        jump(line)
        dismiss()
    }
}
