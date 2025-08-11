// This file provides a minimal code editor component powered by
// TextKit 2. The editor supports line numbers, current line
// highlighting, simple search & replace and a minimap preview.

#if canImport(SwiftUI) && (canImport(UIKit) || canImport(AppKit))
import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// A SwiftUI wrapper around a TextKit 2 based code editor.
///
/// The editor exposes the underlying text via a binding and
/// provides some basic IDE style features. It is intended to be
/// demonstration quality rather than production ready.
public struct CodeEditor: View {
    @Binding private var text: String
    @State private var search: String = ""
    @State private var replace: String = ""

    public init(text: Binding<String>) {
        self._text = text
    }

    public var body: some View {
        VStack(spacing: 0) {
            SearchReplaceBar(search: $search, replace: $replace)
            HStack(spacing: 0) {
                EditorRepresentable(text: $text, search: $search, replace: $replace)
                Minimap(text: $text)
            }
        }
    }
}

// MARK: - Search & Replace UI

/// Simple search/replace controls shown above the editor.
fileprivate struct SearchReplaceBar: View {
    @Binding var search: String
    @Binding var replace: String

    var body: some View {
        HStack {
            TextField("Search", text: $search)
                .textFieldStyle(.roundedBorder)
            TextField("Replace", text: $replace)
                .textFieldStyle(.roundedBorder)
        }
        .padding(4)
        .background(Color.secondary.opacity(0.1))
    }
}

// MARK: - UIKit/AppKit bridging

#if canImport(UIKit)
/// UIKit backed editor view.
fileprivate struct EditorRepresentable: UIViewRepresentable {
    @Binding var text: String
    @Binding var search: String
    @Binding var replace: String

    func makeUIView(context: Context) -> UITextView {
        // TextKit 2 stack
        let contentStorage = NSTextContentStorage()
        let layoutManager = NSTextLayoutManager()
        contentStorage.addTextLayoutManager(layoutManager)
        let container = NSTextContainer(size: .zero)
        layoutManager.textContainer = container

        let textView = UITextView(frame: .zero, textContainer: container)
        textView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        textView.isEditable = true
        textView.font = UIFont.monospacedSystemFont(ofSize: 14, weight: .regular)
        textView.delegate = context.coordinator

        // Gutter for line numbers
        context.coordinator.textView = textView
        context.coordinator.addGutter()
        context.coordinator.updateHighlight()
        return textView
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
        context.coordinator.updateHighlight()
        context.coordinator.lineNumberView?.setNeedsDisplay()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, search: $search, replace: $replace)
    }

    // Coordinator handles UIKit delegate callbacks
    final class Coordinator: NSObject, UITextViewDelegate {
        @Binding var text: String
        @Binding var search: String
        @Binding var replace: String

        weak var textView: UITextView?
        var lineNumberView: LineNumberView?
        private let highlightView = UIView()

        init(text: Binding<String>, search: Binding<String>, replace: Binding<String>) {
            _text = text
            _search = search
            _replace = replace
        }

        func addGutter() {
            guard let tv = textView else { return }
            let gutter = LineNumberView(textView: tv)
            tv.addSubview(gutter)
            tv.textContainerInset.left = 44
            lineNumberView = gutter
        }

        func textViewDidChange(_ textView: UITextView) {
            text = textView.text
            lineNumberView?.setNeedsDisplay()
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            updateHighlight()
        }

        /// Highlights the line containing the current caret position.
        func updateHighlight() {
            guard let tv = textView,
                  let range = tv.selectedTextRange else { return }
            highlightView.removeFromSuperview()
            let caret = tv.caretRect(for: range.start)
            let frame = CGRect(x: 0, y: caret.minY, width: tv.bounds.width, height: caret.height)
            highlightView.frame = frame
            highlightView.backgroundColor = UIColor.systemYellow.withAlphaComponent(0.2)
            tv.insertSubview(highlightView, at: 0)
        }

        /// Finds the next occurrence of the search term.
        func findNext() {
            guard let tv = textView, !search.isEmpty else { return }
            let ns = tv.text as NSString
            let start = tv.selectedRange.upperBound
            let range = ns.range(of: search, options: [], range: NSRange(location: start, length: ns.length - start))
            if range.location != NSNotFound {
                tv.selectedRange = range
                tv.scrollRangeToVisible(range)
            }
        }

        /// Replaces the currently selected match with the replace string.
        func replaceCurrent() {
            guard let tv = textView else { return }
            if tv.selectedRange.length == 0 {
                findNext()
                return
            }
            let ns = tv.text as NSString
            let updated = ns.replacingCharacters(in: tv.selectedRange, with: replace)
            tv.text = updated
            text = updated
            lineNumberView?.setNeedsDisplay()
        }
    }
}

/// Draws line numbers in a gutter alongside a `UITextView`.
fileprivate final class LineNumberView: UIView {
    weak var textView: UITextView?

    init(textView: UITextView) {
        self.textView = textView
        super.init(frame: .zero)
        self.isUserInteractionEnabled = false
        self.backgroundColor = UIColor.systemGray6
        self.autoresizingMask = [.flexibleHeight]
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_ rect: CGRect) {
        guard let tv = textView else { return }
        let layoutManager = tv.layoutManager
        let para = NSMutableParagraphStyle()
        para.alignment = .right
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedSystemFont(ofSize: tv.font?.pointSize ?? 14, weight: .regular),
            .paragraphStyle: para,
            .foregroundColor: UIColor.secondaryLabel
        ]

        var line = 1
        var glyphIndex = 0
        while glyphIndex < layoutManager.numberOfGlyphs {
            var range = NSRange()
            let rect = layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: &range)
            if rect.intersects(CGRect(x: 0, y: textView?.contentOffset.y ?? 0, width: tv.bounds.width, height: tv.bounds.height)) {
                ("\(line)" as NSString).draw(in: CGRect(x: 0, y: rect.minY, width: 40 - 4, height: rect.height), withAttributes: attrs)
            }
            glyphIndex = NSMaxRange(range)
            line += 1
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let tv = textView else { return }
        frame = CGRect(x: 0, y: 0, width: 40, height: tv.contentSize.height)
    }
}

/// A very small text preview shown to the right of the editor.
fileprivate struct Minimap: View {
    @Binding var text: String

    var body: some View {
        ScrollView {
            Text(text)
                .font(.system(size: 8, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 80)
        .background(Color.secondary.opacity(0.1))
    }
}

#elseif canImport(AppKit)

// MARK: - macOS implementation

fileprivate struct EditorRepresentable: NSViewRepresentable {
    @Binding var text: String
    @Binding var search: String
    @Binding var replace: String

    func makeNSView(context: Context) -> NSTextView {
        let contentStorage = NSTextContentStorage()
        let layoutManager = NSTextLayoutManager()
        contentStorage.addTextLayoutManager(layoutManager)
        let container = NSTextContainer(size: .zero)
        layoutManager.textContainer = container

        let textView = NSTextView(frame: .zero, textContainer: container)
        textView.isEditable = true
        textView.font = NSFont.monospacedSystemFont(ofSize: 14, weight: .regular)
        textView.delegate = context.coordinator

        context.coordinator.textView = textView
        context.coordinator.addGutter()
        context.coordinator.updateHighlight()
        return textView
    }

    func updateNSView(_ nsView: NSTextView, context: Context) {
        if nsView.string != text {
            nsView.string = text
        }
        context.coordinator.updateHighlight()
        context.coordinator.lineNumberView?.needsDisplay = true
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, search: $search, replace: $replace)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        @Binding var text: String
        @Binding var search: String
        @Binding var replace: String

        weak var textView: NSTextView?
        var lineNumberView: LineNumberRulerView?
        private let highlight = NSView()

        init(text: Binding<String>, search: Binding<String>, replace: Binding<String>) {
            _text = text
            _search = search
            _replace = replace
        }

        func addGutter() {
            guard let tv = textView else { return }
            let gutter = LineNumberRulerView(textView: tv)
            tv.enclosingScrollView?.verticalRulerView = gutter
            tv.enclosingScrollView?.hasVerticalRuler = true
            lineNumberView = gutter
        }

        func textDidChange(_ notification: Notification) {
            guard let tv = textView else { return }
            text = tv.string
            lineNumberView?.needsDisplay = true
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            updateHighlight()
        }

        func updateHighlight() {
            guard let tv = textView, let selected = tv.selectedRanges.first as? NSRange else { return }
            let rect = tv.layoutManager.boundingRect(forGlyphRange: selected, in: tv.textContainer!)
            highlight.removeFromSuperview()
            highlight.frame = CGRect(x: 0, y: rect.minY, width: tv.bounds.width, height: rect.height)
            highlight.wantsLayer = true
            highlight.layer?.backgroundColor = NSColor.selectedTextBackgroundColor.withAlphaComponent(0.2).cgColor
            tv.addSubview(highlight, positioned: .below, relativeTo: nil)
        }
    }
}

/// Line number view for macOS using `NSRulerView`.
fileprivate final class LineNumberRulerView: NSRulerView {
    weak var textView: NSTextView?

    init(textView: NSTextView) {
        self.textView = textView
        super.init(scrollView: textView.enclosingScrollView!, orientation: .verticalRuler)
        self.clientView = textView
        self.ruleThickness = 40
    }

    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func drawHashMarksAndLabels(in rect: NSRect) {
        guard let tv = textView else { return }
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: tv.font?.pointSize ?? 14, weight: .regular),
            .foregroundColor: NSColor.secondaryLabelColor
        ]

        let range = tv.visibleRect
        var lineNumber = 1
        var glyphIndex = 0
        while glyphIndex < tv.layoutManager!.numberOfGlyphs {
            var lineRange = NSRange()
            let lineRect = tv.layoutManager!.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: &lineRange)
            if lineRect.intersects(range) {
                let y = lineRect.minY + tv.textContainerOrigin.y
                let str = "\(lineNumber)" as NSString
                str.draw(in: CGRect(x: 0, y: y, width: ruleThickness - 4, height: lineRect.height), withAttributes: attrs)
            }
            glyphIndex = NSMaxRange(lineRange)
            lineNumber += 1
        }
    }
}

/// Minimal minimap for macOS implemented with `ScrollView`.
fileprivate struct Minimap: View {
    @Binding var text: String

    var body: some View {
        ScrollView {
            Text(text)
                .font(.system(size: 8, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 80)
        .background(Color.secondary.opacity(0.1))
    }
}

#endif // canImport(UIKit)

#else

// SwiftUI unavailable: expose a minimal stub so the package can be built on
// platforms like Linux for the purposes of running tests. The stub does not
// provide any functionality.
public struct CodeEditor {
    public init() {}
}

#endif

