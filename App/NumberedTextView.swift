import FolikTextCore
import UIKit

@MainActor final class NumberedTextView: UIView {
    static let preferenceKey = "editor.showLineNumbers"
    let editor = UITextView(usingTextLayoutManager: true)
    private let gutter = LineNumberGutter()
    private var lines = DocumentLines("")
    private let baseInset = UIEdgeInsets(top: 16, left: 16, bottom: 26, right: 16)
    private(set) var showsLineNumbers = false

    init() {
        super.init(frame: .zero)
        addSubview(editor)
        editor.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        editor.frame = bounds
        gutter.host = self
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: NumberedTextView, _) in
            view.setNeedsLayout()
        }
    }

    required init?(coder: NSCoder) { nil }

    func configureLineNumbers(_ enabled: Bool, textChanged: Bool) {
        guard enabled != showsLineNumbers || (enabled && textChanged) else { return }
        showsLineNumbers = enabled
        if enabled {
            if gutter.superview == nil {
                addSubview(gutter)
            }
            lines = DocumentLines(editor.text ?? "")
        } else {
            gutter.removeFromSuperview()
            lines = DocumentLines("")
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        editor.frame = bounds
        if showsLineNumbers {
            let font = gutter.numberFont
            let digits = max(2, String(lines.count).count)
            let width = ceil((String(repeating: "0", count: digits) as NSString).size(withAttributes: [.font: font]).width) + 16
            var inset = baseInset
            inset.left = max(baseInset.left, width + 6)
            if editor.textContainerInset != inset { editor.textContainerInset = inset }
        } else if editor.textContainerInset != baseInset {
            editor.textContainerInset = baseInset
        }
        if showsLineNumbers {
            gutter.frame = CGRect(x: 0, y: 0, width: editor.textContainerInset.left - 6, height: bounds.height)
            refreshGutter()
        }
    }

    func refreshGutter() { if showsLineNumbers { gutter.setNeedsDisplay() } }

    fileprivate func drawNumbers(in viewport: CGRect, font: UIFont) {
        let inset = editor.textContainerInset
        guard viewport.height > 0, bounds.width > inset.left else { return }
        let contentTop = editor.bounds.minY
        let probe = CGPoint(x: inset.left + editor.textContainer.lineFragmentPadding, y: max(inset.top, contentTop))
        let offset = editor.closestPosition(to: probe).map { editor.offset(from: editor.beginningOfDocument, to: $0) } ?? 0
        let first = max(1, lines.line(atUTF16Offset: offset) - 1)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.secondaryLabel]
        for line in first...lines.count {
            guard let start = lines.offset(forLine: line), let pos = editor.position(from: editor.beginningOfDocument, offset: start) else { continue }
            let caret = editor.caretRect(for: pos)
            guard !caret.isNull, caret.height > 0, caret.midY.isFinite else { continue }
            if caret.minY >= editor.bounds.maxY { break }
            if caret.maxY <= contentTop { continue }
            let number = String(line) as NSString
            let size = number.size(withAttributes: attrs)
            number.draw(at: CGPoint(x: viewport.width - 8 - size.width, y: caret.midY - contentTop - size.height / 2), withAttributes: attrs)
        }
    }
}

@MainActor private final class LineNumberGutter: UIView {
    weak var host: NumberedTextView?
    var numberFont: UIFont {
        let size = host?.editor.font?.pointSize ?? 17
        return .monospacedDigitSystemFont(ofSize: max(11, size * 0.78), weight: .regular)
    }

    init() {
        super.init(frame: .zero)
        isOpaque = false
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        contentMode = .redraw
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ rect: CGRect) {
        host?.drawNumbers(in: bounds, font: numberFont)
    }
}
