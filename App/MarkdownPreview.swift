import SwiftUI
import FolikTextCore

struct MarkdownPreview: View {
    let source: String
    @State private var blocks: [PreviewBlock]?
    @State private var failed = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                if failed {
                    Text("Preview unavailable. Showing source.").font(.headline)
                    Text(verbatim: source)
                } else if let blocks {
                    ForEach(blocks.indices, id: \.self) { index in
                        row(blocks[index])
                    }
                } else { ProgressView("Preparing preview…") }
            }
            .textSelection(.enabled)
            .frame(maxWidth: 650, alignment: .leading)
            .padding(22)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemBackground))
        .accessibilityIdentifier("document.markdownPreview")
        .task(id: source) {
            do {
                if blocks != nil { try await Task.sleep(for: .milliseconds(180)) }
                let result = try await Self.render(source)
                try Task.checkCancellation()
                blocks = result
                failed = false
            } catch { if !Task.isCancelled { failed = true } }
        }
    }

    @concurrent private static func render(_ text: String) async throws -> [PreviewBlock] {
        try Task.checkCancellation()
        return try PreviewBlock.parse(text)
    }

    private func row(_ block: PreviewBlock) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            if let marker = block.marker { Text(marker).foregroundStyle(.tint) }
            if !block.rows.isEmpty {
                ScrollView(.horizontal) {
                    Grid(alignment: .leading, horizontalSpacing: 22, verticalSpacing: 8) {
                        ForEach(block.rows.indices, id: \.self) { i in
                            GridRow {
                                ForEach(block.rows[i].indices, id: \.self) { j in
                                    Text(block.rows[i][j]).fontWeight(i == 0 ? .semibold : .regular)
                                }
                            }
                            if i == 0 { Divider() }
                        }
                    }.padding(12)
                }.background(.quaternary, in: .rect(cornerRadius: 10))
            } else if block.code {
                ScrollView(.horizontal) {
                    Text(block.text).font(.system(.callout, design: .monospaced)).padding(12)
                }.background(.quaternary, in: .rect(cornerRadius: 10))
            } else if block.heading > 0 {
                Text(block.text).font(block.heading == 1 ? .title.bold() : block.heading == 2 ? .title2.bold() : .headline)
                    .accessibilityAddTraits(.isHeader)
            } else { Text(block.text).lineSpacing(3) }
        }
        .padding(.leading, block.quoted ? 14 : 0)
        .overlay(alignment: .leading) { if block.quoted { Capsule().fill(.tint).frame(width: 3) } }
        .padding(.leading, CGFloat(min(6, max(0, block.depth - 1))) * 16)
    }
}
