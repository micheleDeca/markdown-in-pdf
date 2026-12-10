// Markdown in PDF — converte file Markdown (anche note di Obsidian) in PDF.
// Motori: Pandoc + Typst (temi Classico, GitHub, Moderno) oppure md2pdf.py (tema COLLAB).
// Compilazione: build.sh
//
// Nota: niente @State né altre macro di SwiftUI, perché i Command Line Tools
// (senza Xcode completo) non includono il plugin che le compila.

import SwiftUI
import AppKit
import UniformTypeIdentifiers

// MARK: - Chiavi delle impostazioni

enum Keys {
    // Generale
    static let outputMode = "outputMode"            // beside | folder | ask
    static let outputFolder = "outputFolder"
    static let overwriteMode = "overwriteMode"      // overwrite | number
    static let afterAction = "afterAction"          // none | open | reveal
    static let playSound = "playSound"
    // Documento
    static let theme = "theme"
    static let paper = "paper"
    static let landscape = "landscape"
    static let marginX = "marginX"
    static let marginY = "marginY"
    static let font = "font"
    static let customFont = "customFont"
    static let fontSize = "fontSize"
    static let lineSpacing = "lineSpacing"          // theme | compact | normal | wide
    static let justify = "justify"
    static let hyphenate = "hyphenate"
    static let language = "language"                // it | en
    // Struttura
    static let titleFromFilename = "titleFromFilename"
    static let author = "author"
    static let dateMode = "dateMode"                // none | today | custom
    static let customDate = "customDate"
    static let toc = "toc"
    static let tocDepth = "tocDepth"
    static let numberSections = "numberSections"
    static let chapterNewPage = "chapterNewPage"
    static let pageNumbers = "pageNumbers"          // none | center | right | total
    static let skipFirstPage = "skipFirstPage"
    static let headerLeft = "headerLeft"
    static let headerRight = "headerRight"
    // Obsidian
    static let obsCallouts = "obsCallouts"
    static let obsWikilinks = "obsWikilinks"
    static let obsSearchVault = "obsSearchVault"
    static let obsHighlights = "obsHighlights"
    static let obsComments = "obsComments"
    // Avanzate
    static let pandocPath = "pandocPath"
    static let typstPath = "typstPath"
    static let extraPandocArgs = "extraPandocArgs"
    static let keepTyp = "keepTyp"
}

let defaultFont = "Dal tema"
let availableFonts = [defaultFont, "Libertinus Serif", "Helvetica Neue", "Avenir Next", "Charter",
                      "Georgia", "Palatino", "Times New Roman"]

let defaultSettings: [String: Any] = [
    Keys.outputMode: "beside",
    Keys.outputFolder: "",
    Keys.overwriteMode: "overwrite",
    Keys.afterAction: "open",
    Keys.playSound: true,
    Keys.theme: "classico",
    Keys.paper: "a4",
    Keys.landscape: false,
    Keys.marginX: 2.5,
    Keys.marginY: 2.5,
    Keys.font: defaultFont,
    Keys.customFont: "",
    Keys.fontSize: 11,
    Keys.lineSpacing: "theme",
    Keys.justify: true,
    Keys.hyphenate: true,
    Keys.language: "it",
    Keys.titleFromFilename: true,
    Keys.author: "",
    Keys.dateMode: "none",
    Keys.customDate: "",
    Keys.toc: false,
    Keys.tocDepth: 3,
    Keys.numberSections: false,
    Keys.chapterNewPage: false,
    Keys.pageNumbers: "center",
    Keys.skipFirstPage: false,
    Keys.headerLeft: "",
    Keys.headerRight: "",
    Keys.obsCallouts: true,
    Keys.obsWikilinks: true,
    Keys.obsSearchVault: true,
    Keys.obsHighlights: true,
    Keys.obsComments: true,
    Keys.pandocPath: "",
    Keys.typstPath: "",
    Keys.extraPandocArgs: "",
    Keys.keepTyp: false,
]

func registerDefaults() {
    UserDefaults.standard.register(defaults: defaultSettings)
}

func resetSettings() {
    for key in defaultSettings.keys {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

// MARK: - Temi

struct Theme {
    let id: String
    let name: String
    let font: String
    let usesGitHubSyntax: Bool
    let rules: String
}

let themes: [Theme] = [
    Theme(id: "classico", name: "Classico", font: "Libertinus Serif", usesGitHubSyntax: false, rules: """
    #show raw.where(block: true): set block(fill: luma(246), inset: 10pt, radius: 4pt, width: 100%)
    #show raw.where(block: false): box.with(fill: luma(240), inset: (x: 3pt), outset: (y: 3pt), radius: 2pt)
    #show link: set text(fill: rgb("#1a4fa0"))
    """),
    Theme(id: "github", name: "GitHub", font: "Helvetica Neue", usesGitHubSyntax: true, rules: """
    #set text(fill: rgb("#1f2328"))
    #set par(leading: 0.75em)
    #show heading: set text(weight: "semibold", fill: rgb("#1f2328"))
    #show heading.where(level: 1): it => [#it #v(-0.45em) #line(length: 100%, stroke: 0.6pt + rgb("#d1d9e0")) #v(0.25em)]
    #show heading.where(level: 2): it => [#it #v(-0.45em) #line(length: 100%, stroke: 0.6pt + rgb("#d1d9e0")) #v(0.25em)]
    #show raw: set text(size: 0.9em)
    #show raw.where(block: true): set block(fill: rgb("#f6f8fa"), inset: 11pt, radius: 6pt, width: 100%)
    #show raw.where(block: false): box.with(fill: rgb("#eff1f3"), inset: (x: 3pt), outset: (y: 3pt), radius: 4pt)
    #show link: set text(fill: rgb("#0969da"))
    #show quote.where(block: true): it => block(stroke: (left: 3pt + rgb("#d1d9e0")), inset: (left: 12pt, top: 3pt, bottom: 3pt), text(fill: rgb("#59636e"), it.body))
    #set table(stroke: 0.6pt + rgb("#d1d9e0"), inset: 7pt, fill: (x, y) => if y == 0 { rgb("#f6f8fa") })
    #show table.cell.where(y: 0): set text(weight: "semibold")
    """),
    Theme(id: "moderno", name: "Moderno", font: "Avenir Next", usesGitHubSyntax: false, rules: """
    #set par(leading: 0.8em)
    #show heading: set text(fill: rgb("#1a4fa0"))
    #show raw: set text(size: 0.9em)
    #show raw.where(block: true): set block(fill: rgb("#f3f5f9"), stroke: (left: 3pt + rgb("#1a4fa0")), inset: 11pt, width: 100%)
    #show raw.where(block: false): box.with(fill: rgb("#eef1f6"), inset: (x: 3pt), outset: (y: 3pt), radius: 2pt)
    #show link: set text(fill: rgb("#1a4fa0"))
    #show quote.where(block: true): it => block(fill: rgb("#f3f5f9"), stroke: (left: 3pt + rgb("#1a4fa0")), inset: 10pt, width: 100%, it.body)
    #set table(stroke: 0.6pt + rgb("#c9d3e3"), inset: 7pt, fill: (x, y) => if y == 0 { rgb("#eef1f6") })
    """),
    // Il tema COLLAB non usa Typst: passa il file al programma md2pdf.py del lab.
    Theme(id: "collab", name: "COLLAB", font: "Manrope", usesGitHubSyntax: false, rules: ""),
]

func theme(withID id: String) -> Theme {
    themes.first { $0.id == id } ?? themes[0]
}

/// Colori della sintassi in stile GitHub (formato tmTheme, letto da Typst)
let gitHubSyntaxTheme = """
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
<key>name</key><string>GitHub Light</string>
<key>settings</key>
<array>
<dict><key>settings</key><dict><key>foreground</key><string>#1F2328</string><key>background</key><string>#F6F8FA</string></dict></dict>
<dict><key>scope</key><string>comment, punctuation.definition.comment</string><key>settings</key><dict><key>foreground</key><string>#6E7781</string><key>fontStyle</key><string>italic</string></dict></dict>
<dict><key>scope</key><string>keyword, storage, storage.type, storage.modifier, keyword.operator.word, keyword.control</string><key>settings</key><dict><key>foreground</key><string>#CF222E</string></dict></dict>
<dict><key>scope</key><string>string, punctuation.definition.string</string><key>settings</key><dict><key>foreground</key><string>#0A3069</string></dict></dict>
<dict><key>scope</key><string>constant, constant.numeric, constant.language, support.constant, variable.other.constant, entity.other.attribute-name</string><key>settings</key><dict><key>foreground</key><string>#0550AE</string></dict></dict>
<dict><key>scope</key><string>entity.name.function, support.function, meta.function-call, meta.decorator</string><key>settings</key><dict><key>foreground</key><string>#8250DF</string></dict></dict>
<dict><key>scope</key><string>entity.name.type, entity.name.class, support.class, support.type, entity.other.inherited-class, variable.parameter, variable.language</string><key>settings</key><dict><key>foreground</key><string>#953800</string></dict></dict>
<dict><key>scope</key><string>entity.name.tag</string><key>settings</key><dict><key>foreground</key><string>#116329</string></dict></dict>
</array>
</dict>
</plist>
"""

// MARK: - Opzioni di una conversione

struct ConversionOptions {
    var theme: String
    var paper: String
    var landscape: Bool
    var marginX: Double
    var marginY: Double
    var font: String
    var customFont: String
    var fontSize: Int
    var lineSpacing: String
    var justify: Bool
    var hyphenate: Bool
    var language: String
    var titleFromFilename: Bool
    var author: String
    var dateMode: String
    var customDate: String
    var toc: Bool
    var tocDepth: Int
    var numberSections: Bool
    var chapterNewPage: Bool
    var pageNumbers: String
    var skipFirstPage: Bool
    var headerLeft: String
    var headerRight: String
    var obsCallouts: Bool
    var obsWikilinks: Bool
    var obsSearchVault: Bool
    var obsHighlights: Bool
    var obsComments: Bool
    var pandocPath: String
    var typstPath: String
    var extraPandocArgs: String
    var keepTyp: Bool

    static func current() -> ConversionOptions {
        let d = UserDefaults.standard
        func s(_ key: String) -> String { d.string(forKey: key) ?? "" }
        func b(_ key: String) -> Bool { d.bool(forKey: key) }
        return ConversionOptions(
            theme: s(Keys.theme),
            paper: s(Keys.paper),
            landscape: b(Keys.landscape),
            marginX: d.double(forKey: Keys.marginX),
            marginY: d.double(forKey: Keys.marginY),
            font: s(Keys.font),
            customFont: s(Keys.customFont),
            fontSize: d.integer(forKey: Keys.fontSize),
            lineSpacing: s(Keys.lineSpacing),
            justify: b(Keys.justify),
            hyphenate: b(Keys.hyphenate),
            language: s(Keys.language),
            titleFromFilename: b(Keys.titleFromFilename),
            author: s(Keys.author),
            dateMode: s(Keys.dateMode),
            customDate: s(Keys.customDate),
            toc: b(Keys.toc),
            tocDepth: d.integer(forKey: Keys.tocDepth),
            numberSections: b(Keys.numberSections),
            chapterNewPage: b(Keys.chapterNewPage),
            pageNumbers: s(Keys.pageNumbers),
            skipFirstPage: b(Keys.skipFirstPage),
            headerLeft: s(Keys.headerLeft),
            headerRight: s(Keys.headerRight),
            obsCallouts: b(Keys.obsCallouts),
            obsWikilinks: b(Keys.obsWikilinks),
            obsSearchVault: b(Keys.obsSearchVault),
            obsHighlights: b(Keys.obsHighlights),
            obsComments: b(Keys.obsComments),
            pandocPath: s(Keys.pandocPath),
            typstPath: s(Keys.typstPath),
            extraPandocArgs: s(Keys.extraPandocArgs),
            keepTyp: b(Keys.keepTyp)
        )
    }
}

// MARK: - Preparazione del testo (sintassi di Obsidian -> Markdown standard)

final class Preprocessor {
    enum Mode {
        case typst   // per Pandoc + Typst
        case collab  // per md2pdf.py del COLLAB
    }

    let mdDir: URL
    let searchRoot: URL
    let mode: Mode
    let options: ConversionOptions
    private var index: [String: URL]? = nil

    static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "gif", "svg", "webp", "bmp", "tif", "tiff"]

    /// Tipi di callout di Obsidian -> avvisi capiti da md2pdf.py
    static let collabKinds: [String: String] = [
        "note": "NOTE", "info": "NOTE", "abstract": "NOTE", "summary": "NOTE", "tldr": "NOTE",
        "todo": "NOTE", "example": "NOTE", "quote": "NOTE", "cite": "NOTE",
        "tip": "TIP", "hint": "TIP", "success": "TIP", "check": "TIP", "done": "TIP",
        "important": "IMPORTANT",
        "warning": "WARNING", "attention": "WARNING", "question": "WARNING", "help": "WARNING", "faq": "WARNING",
        "caution": "CAUTION", "danger": "CAUTION", "error": "CAUTION", "failure": "CAUTION",
        "fail": "CAUTION", "missing": "CAUTION", "bug": "CAUTION",
    ]

    init(mdFile: URL, mode: Mode, options: ConversionOptions) {
        mdDir = mdFile.deletingLastPathComponent()
        if options.obsSearchVault {
            searchRoot = Preprocessor.vaultRoot(from: mdDir) ?? mdDir
        } else {
            searchRoot = mdDir
        }
        self.mode = mode
        self.options = options
    }

    /// Cartella del vault di Obsidian (quella che contiene .obsidian), se esiste.
    static func vaultRoot(from dir: URL) -> URL? {
        var current = dir
        for _ in 0..<12 {
            if FileManager.default.fileExists(atPath: current.appendingPathComponent(".obsidian").path) {
                return current
            }
            let parent = current.deletingLastPathComponent()
            if parent.path == current.path { break }
            current = parent
        }
        return nil
    }

    private func buildIndex() -> [String: URL] {
        if let index = index { return index }
        var result: [String: URL] = [:]
        if let en = FileManager.default.enumerator(at: searchRoot,
                                                   includingPropertiesForKeys: [.isRegularFileKey],
                                                   options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
            var count = 0
            for case let url as URL in en {
                count += 1
                if count > 100_000 { break }
                let key = url.lastPathComponent.lowercased()
                if result[key] == nil { result[key] = url }
            }
        }
        index = result
        return result
    }

    /// Trova un file indicato con percorso relativo o solo con il nome (come fa Obsidian).
    func resolve(_ raw: String) -> URL? {
        let name = raw.trimmingCharacters(in: .whitespaces)
        if name.isEmpty { return nil }
        let fm = FileManager.default
        for candidate in [mdDir.appendingPathComponent(name), searchRoot.appendingPathComponent(name)] {
            if fm.fileExists(atPath: candidate.path) { return candidate.standardizedFileURL }
        }
        if !options.obsSearchVault { return nil }
        let base = (name as NSString).lastPathComponent.lowercased()
        return buildIndex()[base]
    }

    static func isImage(_ name: String) -> Bool {
        imageExtensions.contains((name as NSString).pathExtension.lowercased())
    }

    /// Percorso assoluto scritto nel formato giusto per il programma che lo leggerà.
    private func formatPath(_ url: URL) -> String {
        switch mode {
        case .typst:
            return "<\(url.path)>"
        case .collab:
            return url.path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? url.path
        }
    }

    static func replace(_ text: String, pattern: String,
                        options: NSRegularExpression.Options = [],
                        transform: ([String?]) -> String?) -> String {
        guard let re = try? NSRegularExpression(pattern: pattern, options: options) else { return text }
        let ns = text as NSString
        var result = ""
        var last = 0
        for m in re.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            result += ns.substring(with: NSRange(location: last, length: m.range.location - last))
            var groups: [String?] = []
            for i in 0..<m.numberOfRanges {
                let r = m.range(at: i)
                groups.append(r.location == NSNotFound ? nil : ns.substring(with: r))
            }
            result += transform(groups) ?? ns.substring(with: m.range)
            last = m.range.location + m.range.length
        }
        result += ns.substring(from: last)
        return result
    }

    /// Applica le trasformazioni solo fuori dai blocchi di codice.
    func process(_ text: String) -> String {
        var output: [String] = []
        var buffer: [String] = []
        var inFence = false
        var fenceMarker = ""

        func flush() {
            if !buffer.isEmpty {
                output.append(transform(buffer.joined(separator: "\n")))
                buffer.removeAll()
            }
        }

        for line in text.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if !inFence, trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                flush()
                inFence = true
                fenceMarker = String(trimmed.prefix(3))
                output.append(line)
            } else if inFence {
                output.append(line)
                if trimmed.hasPrefix(fenceMarker) { inFence = false }
            } else {
                buffer.append(line)
            }
        }
        flush()
        return output.joined(separator: "\n")
    }

    private func transform(_ input: String) -> String {
        var text = input

        // Commenti di Obsidian:  %% ... %%
        if options.obsComments {
            text = Preprocessor.replace(text, pattern: #"%%[\s\S]*?%%"#) { _ in "" }
        }

        // Callout di Obsidian:  > [!note] Titolo
        if options.obsCallouts {
            text = Preprocessor.replace(text,
                                        pattern: #"^([ \t]*>[ \t>]*)\[!([A-Za-z-]+)\][+-]?[ \t]*(.*)$"#,
                                        options: [.anchorsMatchLines]) { g in
                let prefix = g[1] ?? "> "
                let kind = (g[2] ?? "").lowercased()
                let title = (g[3] ?? "").trimmingCharacters(in: .whitespaces)
                switch self.mode {
                case .collab:
                    let mapped = Preprocessor.collabKinds[kind] ?? "NOTE"
                    return "\(prefix)[!\(mapped)] \(title)"
                case .typst:
                    let shown = title.isEmpty ? kind.capitalized : title
                    return "\(prefix)**\(shown)**"
                }
            }
        }

        // Incorporamenti:  ![[immagine.png|300]]  oppure  ![[Altra nota]]
        text = Preprocessor.replace(text,
                                    pattern: #"!\[\[([^\]\|#]+)(#[^\]\|]*)?(\|([^\]]*))?\]\]"#) { g in
            let target = (g[1] ?? "").trimmingCharacters(in: .whitespaces)
            if Preprocessor.isImage(target) {
                guard let url = self.resolve(target) else {
                    return "*[immagine non trovata: \(target)]*"
                }
                var attributes = ""
                if self.mode == .typst,
                   let size = g[4]?.trimmingCharacters(in: .whitespaces),
                   let width = size.split(separator: "x").first,
                   !width.isEmpty, width.allSatisfy({ $0.isNumber }) {
                    attributes = "{width=\(width)px}"
                }
                return "![](\(self.formatPath(url)))\(attributes)"
            }
            if !self.options.obsWikilinks { return nil }
            let label = g[4] ?? target
            return "*\(label)*"
        }

        // Collegamenti interni:  [[Nota|alias]]  ->  alias
        if options.obsWikilinks {
            text = Preprocessor.replace(text,
                                        pattern: #"(?<!!)\[\[([^\]\|#]+)(#[^\]\|]*)?(\|([^\]]*))?\]\]"#) { g in
                if let alias = g[4], !alias.isEmpty { return alias }
                return (g[1] ?? "").trimmingCharacters(in: .whitespaces)
            }
        }

        // Evidenziato:  ==testo==
        if options.obsHighlights {
            text = Preprocessor.replace(text, pattern: #"==(?=\S)([^=\n]+?)(?<=\S)=="#) { g in
                let inner = g[1] ?? ""
                switch self.mode {
                case .collab:
                    return "<mark>\(inner)</mark>"
                case .typst:
                    if inner.contains("`") { return nil }
                    return "`#highlight(\(Converter.typstString(inner)))`{=typst}"
                }
            }
        }

        // Immagini Markdown con percorso relativo -> percorso assoluto
        text = Preprocessor.replace(text,
                                    pattern: #"!\[([^\]]*)\]\((<[^>]+>|[^)\s]+)([^)]*)\)"#) { g in
            var dest = g[2] ?? ""
            if dest.hasPrefix("<") && dest.hasSuffix(">") { dest = String(dest.dropFirst().dropLast()) }
            if dest.hasPrefix("/") || dest.contains("://") || dest.hasPrefix("data:") { return nil }
            let decoded = dest.removingPercentEncoding ?? dest
            guard let url = self.resolve(decoded) else { return nil }
            return "![\(g[1] ?? "")](\(self.formatPath(url))\(g[3] ?? ""))"
        }

        return text
    }
}

// MARK: - Conversione

struct ConversionResult {
    let output: URL
    let log: String
}

struct ConversionError: Error {
    let message: String
    let log: String
}

enum Converter {

    // MARK: Strumenti

    static func tool(_ name: String, override: String) -> String? {
        let custom = override.trimmingCharacters(in: .whitespaces)
        if !custom.isEmpty {
            let expanded = (custom as NSString).expandingTildeInPath
            return FileManager.default.isExecutableFile(atPath: expanded) ? expanded : nil
        }
        for dir in ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin"] {
            let path = dir + "/" + name
            if FileManager.default.isExecutableFile(atPath: path) { return path }
        }
        return nil
    }

    static func run(_ executable: String, _ arguments: [String], in directory: URL) -> (Int32, String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.currentDirectoryURL = directory
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
        process.environment = env
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
        } catch {
            return (-1, "Impossibile avviare \(executable): \(error.localizedDescription)")
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }

    static func yamlString(_ s: String) -> String {
        let escaped = s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }

    static func typstString(_ s: String) -> String {
        let escaped = s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }

    static func trimmed(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: Valori derivati dalle opzioni

    static func effectiveFont(_ o: ConversionOptions) -> String {
        let custom = trimmed(o.customFont)
        if !custom.isEmpty { return custom }
        return o.font == defaultFont ? theme(withID: o.theme).font : o.font
    }

    static func dateText(_ o: ConversionOptions) -> String? {
        switch o.dateMode {
        case "today":
            let f = DateFormatter()
            f.locale = Locale(identifier: o.language == "en" ? "en_GB" : "it_IT")
            f.dateStyle = .long
            return f.string(from: Date())
        case "custom":
            let text = trimmed(o.customDate)
            return text.isEmpty ? nil : text
        default:
            return nil
        }
    }

    // MARK: Pandoc + Typst

    static func metadata(_ o: ConversionOptions, title: String?) -> String {
        var lines = [
            "papersize: \(o.paper)",
            "margin:",
            String(format: "  x: %.2fcm", o.marginX),
            String(format: "  y: %.2fcm", o.marginY),
            "fontsize: \(o.fontSize)pt",
            "lang: \(o.language)",
            "toc-title: " + (o.language == "en" ? "Contents" : "Indice"),
            "mainfont: " + yamlString(effectiveFont(o)),
        ]
        if o.numberSections { lines.append("section-numbering: \"1.1\"") }
        if let title = title { lines.append("title: " + yamlString(title)) }
        let author = trimmed(o.author)
        if !author.isEmpty {
            lines.append("author:")
            lines.append("  - name: " + yamlString(author))
        }
        if let date = dateText(o) { lines.append("date: " + yamlString(date)) }
        return lines.joined(separator: "\n") + "\n"
    }

    static func footerRule(_ o: ConversionOptions) -> String {
        let condition = o.skipFirstPage ? "counter(page).get().first() > 1" : "true"
        switch o.pageNumbers {
        case "none":
            return "none"
        case "right":
            return "context { if \(condition) { align(right, text(size: 9pt, fill: luma(110), counter(page).display(\"1\"))) } }"
        case "total":
            let word = o.language == "en" ? "Page " : "Pagina "
            let of = o.language == "en" ? " of " : " di "
            return "context { if \(condition) { align(center, text(size: 9pt, fill: luma(110), \(typstString(word)) + str(counter(page).get().first()) + \(typstString(of)) + str(counter(page).final().first()))) } }"
        default:
            return "context { if \(condition) { align(center, text(size: 9pt, fill: luma(110), counter(page).display(\"1\"))) } }"
        }
    }

    static func headerRule(_ o: ConversionOptions) -> String? {
        let left = trimmed(o.headerLeft)
        let right = trimmed(o.headerRight)
        if left.isEmpty && right.isEmpty { return nil }
        let condition = o.skipFirstPage ? "counter(page).get().first() > 1" : "true"
        return "context { if \(condition) { set text(size: 8.5pt, fill: luma(110)); \(typstString(left)); h(1fr); \(typstString(right)) } }"
    }

    /// Regole messe prima del modello di Pandoc (pagina, testo).
    static func header(_ o: ConversionOptions) -> String {
        var lines: [String] = []
        if o.landscape { lines.append("#set page(flipped: true)") }
        lines.append("#set par(justify: \(o.justify))")
        lines.append("#set text(hyphenate: \(o.hyphenate))")
        lines.append("#show raw: set text(font: (\"Menlo\", \"Courier New\"))")
        var page = "#set page(footer: \(footerRule(o))"
        if let headerContent = headerRule(o) { page += ", header: \(headerContent)" }
        page += ")"
        lines.append(page)
        return lines.joined(separator: "\n") + "\n"
    }

    /// Regole messe all'inizio del documento (tema e scelte dell'utente, hanno la precedenza).
    static func bodyRules(_ o: ConversionOptions, syntaxThemePath: String?) -> String {
        var rules = theme(withID: o.theme).rules + "\n"
        if let path = syntaxThemePath {
            rules += "#set raw(theme: \(typstString(path)))\n"
        }
        switch o.lineSpacing {
        case "compact": rules += "#set par(leading: 0.5em)\n"
        case "normal": rules += "#set par(leading: 0.65em)\n"
        case "wide": rules += "#set par(leading: 0.9em)\n"
        default: break
        }
        if o.chapterNewPage {
            rules += "#show heading.where(level: 1): it => { pagebreak(weak: true); it }\n"
        }
        return rules
    }

    // MARK: Tema COLLAB (md2pdf.py)

    static var collabSupportDir: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Markdown in PDF", isDirectory: true)
    }

    static func collabPaths() -> (python: String, script: String)? {
        let python = collabSupportDir.appendingPathComponent("venv/bin/python").path
        guard let resources = Bundle.main.resourceURL else { return nil }
        let script = resources.appendingPathComponent("collab-md2pdf/md2pdf.py").path
        let fm = FileManager.default
        guard fm.isExecutableFile(atPath: python), fm.fileExists(atPath: script) else { return nil }
        return (python, script)
    }

    /// Aggiunge al frontmatter le chiavi che mancano (senza toccare quelle già scritte).
    static func addFrontmatter(_ text: String, entries: [(keys: [String], line: String)]) -> String {
        if entries.isEmpty { return text }
        let lines = text.components(separatedBy: "\n")
        var front: [String] = []
        var bodyStart = 0
        if lines.first?.trimmingCharacters(in: .whitespaces) == "---",
           let end = lines.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) {
            front = Array(lines[1..<end])
            bodyStart = end + 1
        }
        var added: [String] = []
        for entry in entries {
            let present = front.contains { line in
                let key = line.split(separator: ":", maxSplits: 1).first
                    .map { $0.trimmingCharacters(in: .whitespaces).lowercased() } ?? ""
                return entry.keys.contains(key)
            }
            if !present { added.append(entry.line) }
        }
        if added.isEmpty { return text }
        let body = Array(lines[bodyStart...])
        return (["---"] + front + added + ["---"] + body).joined(separator: "\n")
    }

    static func convertCollab(text: String, input: URL, output: URL,
                              options o: ConversionOptions, tmp: URL) -> Result<ConversionResult, ConversionError> {
        guard let paths = collabPaths() else {
            return .failure(ConversionError(message: "Il tema COLLAB non è installato. Rilancia build.sh dal terminale.", log: ""))
        }
        var prepared = Preprocessor(mdFile: input, mode: .collab, options: o).process(text)

        var entries: [(keys: [String], line: String)] = []
        let hasHeading = prepared.components(separatedBy: "\n").contains { $0.hasPrefix("# ") }
        if o.titleFromFilename && !hasHeading {
            entries.append((keys: ["title", "titolo"], line: "title: " + input.deletingPathExtension().lastPathComponent))
        }
        let author = trimmed(o.author)
        if !author.isEmpty {
            entries.append((keys: ["author", "autore", "autori"], line: "author: " + author))
        }
        if let date = dateText(o) {
            entries.append((keys: ["date", "data"], line: "date: " + date))
        }
        if o.numberSections {
            entries.append((keys: ["numbers", "numeri"], line: "numbers: true"))
        }
        prepared = addFrontmatter(prepared, entries: entries)

        let tmpFile = tmp.appendingPathComponent(input.lastPathComponent)
        do {
            try prepared.write(to: tmpFile, atomically: true, encoding: .utf8)
        } catch {
            return .failure(ConversionError(message: "Impossibile scrivere i file temporanei.", log: ""))
        }
        let args = [paths.script, tmpFile.path, "-o", output.path, "--lang", o.language == "en" ? "en" : "it"]
        let (code, out) = run(paths.python, args, in: tmp)
        if code != 0 {
            return .failure(ConversionError(message: "Il tema COLLAB non è riuscito a creare il PDF.", log: trimmed(out)))
        }
        return .success(ConversionResult(output: output, log: trimmed(out)))
    }

    // MARK: Conversione principale

    static func convert(_ input: URL, to output: URL, options o: ConversionOptions) -> Result<ConversionResult, ConversionError> {
        let fm = FileManager.default
        try? fm.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)

        let tmp = fm.temporaryDirectory.appendingPathComponent("markdown-in-pdf-" + UUID().uuidString, isDirectory: true)
        do {
            try fm.createDirectory(at: tmp, withIntermediateDirectories: true)
        } catch {
            return .failure(ConversionError(message: "Impossibile creare la cartella temporanea.", log: ""))
        }
        defer { try? fm.removeItem(at: tmp) }

        guard let text = try? String(contentsOf: input, encoding: .utf8) else {
            return .failure(ConversionError(message: "Impossibile leggere il file (deve essere un testo UTF-8).", log: ""))
        }

        if o.theme == "collab" {
            return convertCollab(text: text, input: input, output: output, options: o, tmp: tmp)
        }

        guard let pandoc = tool("pandoc", override: o.pandocPath) else {
            return .failure(ConversionError(message: "Pandoc non trovato. Installalo con: brew install pandoc", log: ""))
        }
        guard let typst = tool("typst", override: o.typstPath) else {
            return .failure(ConversionError(message: "Typst non trovato. Installalo con: brew install typst", log: ""))
        }

        let prepared = Preprocessor(mdFile: input, mode: .typst, options: o).process(text)
        let title = o.titleFromFilename ? input.deletingPathExtension().lastPathComponent : nil

        do {
            try prepared.write(to: tmp.appendingPathComponent("input.md"), atomically: true, encoding: .utf8)
            try metadata(o, title: title).write(to: tmp.appendingPathComponent("meta.yaml"), atomically: true, encoding: .utf8)
            try header(o).write(to: tmp.appendingPathComponent("header.typ"), atomically: true, encoding: .utf8)
            var syntaxPath: String? = nil
            if theme(withID: o.theme).usesGitHubSyntax {
                let url = tmp.appendingPathComponent("github.tmTheme")
                try gitHubSyntaxTheme.write(to: url, atomically: true, encoding: .utf8)
                syntaxPath = url.path
            }
            try bodyRules(o, syntaxThemePath: syntaxPath).write(to: tmp.appendingPathComponent("theme.typ"), atomically: true, encoding: .utf8)
        } catch {
            return .failure(ConversionError(message: "Impossibile scrivere i file temporanei.", log: ""))
        }

        var args = ["input.md",
                    "-f", "commonmark_x+yaml_metadata_block",
                    "-t", "typst",
                    "-s",
                    "--wrap=none",
                    "--metadata-file", "meta.yaml",
                    "--include-in-header", "header.typ",
                    "--include-before-body", "theme.typ",
                    "-o", "doc.typ"]
        if o.toc { args += ["--toc", "--toc-depth=\(max(1, min(o.tocDepth, 6)))"] }
        if o.numberSections { args.append("--number-sections") }
        args += o.extraPandocArgs.split(whereSeparator: { $0.isWhitespace }).map(String.init)

        var log = ""
        let (pandocCode, pandocOut) = run(pandoc, args, in: tmp)
        if !trimmed(pandocOut).isEmpty { log += "Pandoc:\n" + trimmed(pandocOut) + "\n" }
        if pandocCode != 0 {
            return .failure(ConversionError(message: "Pandoc non è riuscito a leggere il documento.", log: trimmed(log)))
        }

        let (typstCode, typstOut) = run(typst, ["compile", "--root", "/", "doc.typ", output.path], in: tmp)
        if !trimmed(typstOut).isEmpty { log += "Typst:\n" + trimmed(typstOut) + "\n" }
        if typstCode != 0 {
            return .failure(ConversionError(message: "Typst non è riuscito a creare il PDF.", log: trimmed(log)))
        }

        if o.keepTyp {
            let typCopy = output.deletingPathExtension().appendingPathExtension("typ")
            try? fm.removeItem(at: typCopy)
            try? fm.copyItem(at: tmp.appendingPathComponent("doc.typ"), to: typCopy)
        }
        return .success(ConversionResult(output: output, log: trimmed(log)))
    }
}

// MARK: - Modello

enum JobState: Equatable {
    case waiting
    case running
    case done
    case failed
}

struct Job: Identifiable {
    let id = UUID()
    let input: URL
    var output: URL
    var state: JobState
    var message: String = ""
    var log: String = ""
    var duration: Double = 0
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var jobs: [Job] = []
    @Published var missingTools: [String] = []
    @Published var collabInstalled = false
    @Published var isDropTargeted = false

    private var queue: [UUID] = []
    private var isRunning = false
    private var batchOutputs: [URL] = []
    private var batchFailures = 0

    init() {
        checkTools()
    }

    func checkTools() {
        let d = UserDefaults.standard
        var missing: [String] = []
        if Converter.tool("pandoc", override: d.string(forKey: Keys.pandocPath) ?? "") == nil { missing.append("pandoc") }
        if Converter.tool("typst", override: d.string(forKey: Keys.typstPath) ?? "") == nil { missing.append("typst") }
        missingTools = missing
        collabInstalled = Converter.collabPaths() != nil
    }

    var doneCount: Int { jobs.filter { $0.state == .done }.count }
    var failedCount: Int { jobs.filter { $0.state == .failed }.count }
    var activeCount: Int { jobs.filter { $0.state == .waiting || $0.state == .running }.count }

    // MARK: Scelta di file e cartelle

    static func markdownFiles(in urls: [URL]) -> [URL] {
        let extensions: Set<String> = ["md", "markdown"]
        var files: [URL] = []
        for url in urls {
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                let content = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil,
                                                                             options: [.skipsHiddenFiles])) ?? []
                files += content
                    .filter { extensions.contains($0.pathExtension.lowercased()) }
                    .sorted { $0.lastPathComponent < $1.lastPathComponent }
            } else if extensions.contains(url.pathExtension.lowercased()) {
                files.append(url)
            }
        }
        return files
    }

    func chooseFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        var types: [UTType] = []
        if let md = UTType(filenameExtension: "md") { types.append(md) }
        if let markdown = UTType("net.daringfireball.markdown") { types.append(markdown) }
        types.append(.folder)
        panel.allowedContentTypes = types
        panel.prompt = "Converti"
        panel.message = "Scegli i file Markdown (o una cartella) da convertire in PDF"
        if panel.runModal() == .OK {
            add(panel.urls)
        }
    }

    static func chooseFolder() -> String? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Scegli"
        panel.message = "Cartella in cui salvare i PDF"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return url.path
    }

    // MARK: Dove salvare

    private func plannedOutput(for input: URL) -> URL? {
        let d = UserDefaults.standard
        let name = input.deletingPathExtension().lastPathComponent + ".pdf"
        var url = input.deletingLastPathComponent().appendingPathComponent(name)

        switch d.string(forKey: Keys.outputMode) ?? "beside" {
        case "folder":
            let path = d.string(forKey: Keys.outputFolder) ?? ""
            if !path.isEmpty {
                url = URL(fileURLWithPath: path, isDirectory: true).appendingPathComponent(name)
            }
        case "ask":
            let panel = NSSavePanel()
            panel.allowedContentTypes = [.pdf]
            panel.nameFieldStringValue = name
            panel.directoryURL = input.deletingLastPathComponent()
            panel.canCreateDirectories = true
            panel.message = "Dove vuoi salvare il PDF di «\(input.lastPathComponent)»?"
            guard panel.runModal() == .OK, let chosen = panel.url else { return nil }
            return chosen
        default:
            break
        }

        if d.string(forKey: Keys.overwriteMode) == "number" {
            url = uniqueURL(url)
        }
        return url
    }

    private func uniqueURL(_ url: URL) -> URL {
        let fm = FileManager.default
        let reserved = Set(jobs.filter { $0.state == .waiting || $0.state == .running }.map { $0.output.path })
        if !fm.fileExists(atPath: url.path) && !reserved.contains(url.path) { return url }
        let base = url.deletingPathExtension().lastPathComponent
        let dir = url.deletingLastPathComponent()
        var n = 2
        while true {
            let candidate = dir.appendingPathComponent("\(base) \(n).pdf")
            if !fm.fileExists(atPath: candidate.path) && !reserved.contains(candidate.path) { return candidate }
            n += 1
        }
    }

    // MARK: Coda di conversione

    func add(_ urls: [URL]) {
        for file in AppModel.markdownFiles(in: urls) {
            guard let output = plannedOutput(for: file) else { continue }
            let job = Job(input: file, output: output, state: .waiting)
            jobs.insert(job, at: 0)
            queue.append(job.id)
        }
        runNext()
    }

    func retry(_ job: Job) {
        guard let index = jobs.firstIndex(where: { $0.id == job.id }) else { return }
        guard jobs[index].state == .done || jobs[index].state == .failed else { return }
        jobs[index].state = .waiting
        jobs[index].message = ""
        jobs[index].log = ""
        queue.append(job.id)
        runNext()
    }

    func remove(_ job: Job) {
        jobs.removeAll { $0.id == job.id && ($0.state == .done || $0.state == .failed) }
    }

    func clearFinished() {
        jobs.removeAll { $0.state == .done || $0.state == .failed }
    }

    private func runNext() {
        guard !isRunning else { return }
        guard !queue.isEmpty else {
            finishBatch()
            return
        }
        let id = queue.removeFirst()
        guard let index = jobs.firstIndex(where: { $0.id == id }) else {
            runNext()
            return
        }
        jobs[index].state = .running
        let input = jobs[index].input
        let output = jobs[index].output
        let options = ConversionOptions.current()
        let start = Date()
        isRunning = true
        Task.detached(priority: .userInitiated) {
            let result = Converter.convert(input, to: output, options: options)
            let elapsed = Date().timeIntervalSince(start)
            await MainActor.run {
                AppModel.shared.finish(id: id, result: result, duration: elapsed)
            }
        }
    }

    private func finish(id: UUID, result: Result<ConversionResult, ConversionError>, duration: Double) {
        isRunning = false
        if let index = jobs.firstIndex(where: { $0.id == id }) {
            jobs[index].duration = duration
            switch result {
            case .success(let r):
                jobs[index].state = .done
                jobs[index].log = r.log
                batchOutputs.append(r.output)
            case .failure(let e):
                jobs[index].state = .failed
                jobs[index].message = e.message
                jobs[index].log = e.log
                batchFailures += 1
            }
        }
        runNext()
    }

    private func finishBatch() {
        if batchOutputs.isEmpty && batchFailures == 0 { return }
        let d = UserDefaults.standard
        if d.bool(forKey: Keys.playSound) {
            if batchFailures > 0 {
                NSSound(named: "Basso")?.play()
            } else {
                NSSound(named: "Glass")?.play()
            }
        }
        if !batchOutputs.isEmpty {
            switch d.string(forKey: Keys.afterAction) ?? "open" {
            case "open":
                if batchOutputs.count <= 3 {
                    for url in batchOutputs { NSWorkspace.shared.open(url) }
                } else {
                    NSWorkspace.shared.activateFileViewerSelecting(batchOutputs)
                }
            case "reveal":
                NSWorkspace.shared.activateFileViewerSelecting(batchOutputs)
            default:
                break
            }
        }
        batchOutputs = []
        batchFailures = 0
    }
}

// MARK: - Finestra principale

struct ContentView: View {
    @ObservedObject var model = AppModel.shared

    @AppStorage(Keys.theme) private var themeID = "classico"
    @AppStorage(Keys.outputMode) private var outputMode = "beside"
    @AppStorage(Keys.outputFolder) private var outputFolder = ""
    @AppStorage(Keys.paper) private var paper = "a4"
    @AppStorage(Keys.landscape) private var landscape = false
    @AppStorage(Keys.marginX) private var marginX = 2.5
    @AppStorage(Keys.marginY) private var marginY = 2.5
    @AppStorage(Keys.font) private var font = defaultFont
    @AppStorage(Keys.customFont) private var customFont = ""
    @AppStorage(Keys.fontSize) private var fontSize = 11
    @AppStorage(Keys.toc) private var toc = false
    @AppStorage(Keys.numberSections) private var numberSections = false

    private var isCollab: Bool { themeID == "collab" }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !isCollab && !model.missingTools.isEmpty {
                banner(icon: "exclamationmark.triangle.fill",
                       title: "Mancano: \(model.missingTools.joined(separator: ", "))",
                       detail: "Nel terminale: brew install \(model.missingTools.joined(separator: " "))")
            }
            if isCollab && !model.collabInstalled {
                banner(icon: "exclamationmark.triangle.fill",
                       title: "Il tema COLLAB non è installato",
                       detail: "Rilancia build.sh dal terminale per installarlo.")
            }
            dropZone
            quickSettings
            results
        }
        .padding(16)
        .frame(minWidth: 660, minHeight: 620)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    model.chooseFiles()
                } label: {
                    Label("Converti file…", systemImage: "doc.badge.plus")
                }
                .help("Scegli i file .md da convertire (⌘O)")
                SettingsLink {
                    Label("Impostazioni", systemImage: "gearshape")
                }
                .help("Impostazioni (⌘,)")
            }
        }
        .onChange(of: outputMode) { _, newValue in
            if newValue == "folder" && outputFolder.isEmpty {
                if let path = AppModel.chooseFolder() {
                    outputFolder = path
                } else {
                    outputMode = "beside"
                }
            }
        }
    }

    // MARK: Parti della finestra

    private func banner(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(detail).font(.caption).textSelection(.enabled)
            }
            Spacer()
            Button("Ricontrolla") { model.checkTools() }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.12)))
    }

    private var dropZone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14)
                .fill(model.isDropTargeted ? Color.accentColor.opacity(0.10) : Color.clear)
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(model.isDropTargeted ? Color.accentColor : Color.secondary.opacity(0.5),
                              style: StrokeStyle(lineWidth: 2, dash: [7]))
            VStack(spacing: 8) {
                Image(systemName: "doc.richtext")
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)
                Text("Trascina qui i file .md o una cartella")
                    .font(.headline)
                Button("Scegli file…") { model.chooseFiles() }
            }
        }
        .frame(height: 140)
        .dropDestination(for: URL.self) { urls, _ in
            model.add(urls)
            return true
        } isTargeted: { targeted in
            model.isDropTargeted = targeted
        }
    }

    private var folderLabel: String {
        outputFolder.isEmpty ? "In una cartella fissa…" : "Nella cartella «\((outputFolder as NSString).lastPathComponent)»"
    }

    private var fontLabel: String {
        let custom = customFont.trimmingCharacters(in: .whitespaces)
        if !custom.isEmpty { return custom }
        return font == defaultFont ? theme(withID: themeID).font : font
    }

    private var paperLabel: String {
        switch paper {
        case "a5": return "A5"
        case "us-letter": return "Letter"
        default: return "A4"
        }
    }

    private var summary: String {
        if isCollab {
            return "Tema COLLAB: copertina, indice e box seguono lo stile del lab. Titolo, autore e numeri si possono impostare anche nel frontmatter."
        }
        var parts: [String] = []
        parts.append(paperLabel + (landscape ? " orizzontale" : ""))
        parts.append(String(format: "margini %.1f × %.1f cm", marginX, marginY))
        parts.append("\(fontLabel) \(fontSize) pt")
        if toc { parts.append("indice") }
        if numberSections { parts.append("sezioni numerate") }
        return parts.joined(separator: " · ")
    }

    private var quickSettings: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Text("Tema").frame(width: 64, alignment: .leading)
                    Picker("", selection: $themeID) {
                        ForEach(themes, id: \.id) { item in
                            Text(item.name).tag(item.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 400)
                    Spacer()
                }
                HStack(spacing: 10) {
                    Text("Salva").frame(width: 64, alignment: .leading)
                    Picker("", selection: $outputMode) {
                        Text("Nella stessa cartella del file .md").tag("beside")
                        Text(folderLabel).tag("folder")
                        Text("Chiedi ogni volta").tag("ask")
                    }
                    .labelsHidden()
                    .frame(maxWidth: 320)
                    if outputMode == "folder" {
                        Button("Cambia…") {
                            if let path = AppModel.chooseFolder() { outputFolder = path }
                        }
                        Button {
                            NSWorkspace.shared.open(URL(fileURLWithPath: outputFolder, isDirectory: true))
                        } label: {
                            Image(systemName: "folder")
                        }
                        .help("Apri la cartella")
                        .disabled(outputFolder.isEmpty)
                    }
                    Spacer()
                }
                HStack(alignment: .firstTextBaseline) {
                    Text(summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    Spacer()
                    SettingsLink {
                        Text("Altre impostazioni…")
                    }
                }
            }
            .padding(4)
        }
    }

    @ViewBuilder
    private var results: some View {
        if model.jobs.isEmpty {
            VStack(spacing: 6) {
                Spacer()
                Image(systemName: "tray")
                    .font(.system(size: 26))
                    .foregroundStyle(.tertiary)
                Text("Nessuna conversione per ora")
                    .foregroundStyle(.secondary)
                Text("Puoi anche trascinare i file sull'icona nel Dock o usare il clic destro → Apri con.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else {
            List {
                ForEach(model.jobs) { job in
                    JobRow(job: job, model: model)
                }
            }
            .listStyle(.inset)
            HStack {
                if model.activeCount > 0 {
                    ProgressView().controlSize(.small)
                    Text("In corso: \(model.activeCount)").font(.caption).foregroundStyle(.secondary)
                }
                Text("Convertiti: \(model.doneCount)").font(.caption).foregroundStyle(.secondary)
                if model.failedCount > 0 {
                    Text("Con errori: \(model.failedCount)").font(.caption).foregroundStyle(.red)
                }
                Spacer()
                Button("Svuota elenco") { model.clearFinished() }
                    .disabled(model.doneCount + model.failedCount == 0)
            }
        }
    }
}

struct JobRow: View {
    let job: Job
    let model: AppModel

    private var canRetry: Bool { job.state == .done || job.state == .failed }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            statusIcon
                .frame(width: 20)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(job.input.lastPathComponent)
                    .fontWeight(.medium)
                    .lineLimit(1)
                    .truncationMode(.middle)
                detail
            }
            Spacer(minLength: 8)
            if job.state == .done {
                Button("Apri") { NSWorkspace.shared.open(job.output) }
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([job.output])
                } label: {
                    Image(systemName: "folder")
                }
                .help("Mostra nel Finder")
            }
            if canRetry {
                Button {
                    model.retry(job)
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Converti di nuovo con le impostazioni attuali")
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            if job.state == .done { NSWorkspace.shared.open(job.output) }
        }
        .contextMenu {
            Button("Apri il PDF") { NSWorkspace.shared.open(job.output) }
                .disabled(job.state != .done)
            Button("Mostra nel Finder") { NSWorkspace.shared.activateFileViewerSelecting([job.output]) }
                .disabled(job.state != .done)
            Button("Apri il file Markdown") { NSWorkspace.shared.open(job.input) }
            Divider()
            Button("Converti di nuovo") { model.retry(job) }
                .disabled(!canRetry)
            Button("Copia il percorso del PDF") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(job.output.path, forType: .string)
            }
            Divider()
            Button("Togli dall'elenco") { model.remove(job) }
                .disabled(!canRetry)
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch job.state {
        case .waiting:
            Image(systemName: "clock").foregroundStyle(.secondary)
        case .running:
            ProgressView().controlSize(.small)
        case .done:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        case .failed:
            Image(systemName: "xmark.octagon.fill").foregroundStyle(.red)
        }
    }

    private var outputDescription: String {
        (job.output.path as NSString).abbreviatingWithTildeInPath
    }

    @ViewBuilder
    private var detail: some View {
        switch job.state {
        case .waiting:
            Text("In attesa…").font(.caption).foregroundStyle(.secondary)
        case .running:
            Text("Conversione in corso…").font(.caption).foregroundStyle(.secondary)
        case .done:
            Text("→ \(outputDescription)  ·  \(String(format: "%.1f s", job.duration))")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            if !job.log.isEmpty {
                DisclosureGroup("Avvisi") {
                    Text(job.log)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.caption)
            }
        case .failed:
            Text(job.message)
                .font(.caption)
                .foregroundStyle(.red)
            if !job.log.isEmpty {
                DisclosureGroup("Dettagli dell'errore") {
                    Text(job.log)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.caption)
            }
        }
    }
}

// MARK: - Impostazioni

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem { Label("Generale", systemImage: "gearshape") }
            DocumentSettingsView()
                .tabItem { Label("Documento", systemImage: "doc.richtext") }
            StructureSettingsView()
                .tabItem { Label("Struttura", systemImage: "list.bullet.indent") }
            ObsidianSettingsView()
                .tabItem { Label("Obsidian", systemImage: "link") }
            AdvancedSettingsView()
                .tabItem { Label("Avanzate", systemImage: "wrench.and.screwdriver") }
        }
        .frame(width: 600, height: 540)
    }
}

struct GeneralSettingsView: View {
    @AppStorage(Keys.outputMode) private var outputMode = "beside"
    @AppStorage(Keys.outputFolder) private var outputFolder = ""
    @AppStorage(Keys.overwriteMode) private var overwriteMode = "overwrite"
    @AppStorage(Keys.afterAction) private var afterAction = "open"
    @AppStorage(Keys.playSound) private var playSound = true

    var body: some View {
        Form {
            Section("Dove salvare i PDF") {
                Picker("Salva", selection: $outputMode) {
                    Text("Nella stessa cartella del file .md").tag("beside")
                    Text("In una cartella fissa").tag("folder")
                    Text("Chiedi ogni volta").tag("ask")
                }
                if outputMode == "folder" {
                    HStack {
                        Text(outputFolder.isEmpty ? "Nessuna cartella scelta" : (outputFolder as NSString).abbreviatingWithTildeInPath)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Button("Scegli…") {
                            if let path = AppModel.chooseFolder() { outputFolder = path }
                        }
                    }
                }
                Picker("Se il PDF esiste già", selection: $overwriteMode) {
                    Text("Sostituiscilo").tag("overwrite")
                    Text("Crea una copia numerata").tag("number")
                }
            }
            Section("Al termine") {
                Picker("Dopo la conversione", selection: $afterAction) {
                    Text("Non fare niente").tag("none")
                    Text("Apri il PDF").tag("open")
                    Text("Mostra nel Finder").tag("reveal")
                }
                Toggle("Suono quando ha finito", isOn: $playSound)
            }
        }
        .formStyle(.grouped)
    }
}

struct DocumentSettingsView: View {
    @AppStorage(Keys.theme) private var themeID = "classico"
    @AppStorage(Keys.language) private var language = "it"
    @AppStorage(Keys.paper) private var paper = "a4"
    @AppStorage(Keys.landscape) private var landscape = false
    @AppStorage(Keys.marginX) private var marginX = 2.5
    @AppStorage(Keys.marginY) private var marginY = 2.5
    @AppStorage(Keys.font) private var font = defaultFont
    @AppStorage(Keys.customFont) private var customFont = ""
    @AppStorage(Keys.fontSize) private var fontSize = 11
    @AppStorage(Keys.lineSpacing) private var lineSpacing = "theme"
    @AppStorage(Keys.justify) private var justify = true
    @AppStorage(Keys.hyphenate) private var hyphenate = true

    private var isCollab: Bool { themeID == "collab" }

    var body: some View {
        Form {
            Section {
                Picker("Tema", selection: $themeID) {
                    ForEach(themes, id: \.id) { item in
                        Text(item.name).tag(item.id)
                    }
                }
                Picker("Lingua del documento", selection: $language) {
                    Text("Italiano").tag("it")
                    Text("English").tag("en")
                }
            } footer: {
                if isCollab {
                    Text("Il tema COLLAB ha impaginazione e caratteri propri: le opzioni qui sotto non si applicano.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Section("Pagina") {
                Picker("Formato", selection: $paper) {
                    Text("A4").tag("a4")
                    Text("A5").tag("a5")
                    Text("Letter (USA)").tag("us-letter")
                }
                Toggle("Orizzontale", isOn: $landscape)
                Stepper(value: $marginX, in: 0.5...5.0, step: 0.25) {
                    Text(String(format: "Margini laterali: %.2f cm", marginX))
                }
                Stepper(value: $marginY, in: 0.5...5.0, step: 0.25) {
                    Text(String(format: "Margini sopra e sotto: %.2f cm", marginY))
                }
            }
            .disabled(isCollab)
            Section("Testo") {
                Picker("Carattere", selection: $font) {
                    ForEach(availableFonts, id: \.self) { name in
                        Text(name == defaultFont ? "Dal tema (\(theme(withID: themeID).font))" : name).tag(name)
                    }
                }
                TextField("Altro carattere", text: $customFont, prompt: Text("nome di un carattere installato"))
                Stepper("Dimensione: \(fontSize) pt", value: $fontSize, in: 8...16)
                Picker("Interlinea", selection: $lineSpacing) {
                    Text("Dal tema").tag("theme")
                    Text("Compatta").tag("compact")
                    Text("Normale").tag("normal")
                    Text("Ampia").tag("wide")
                }
                Toggle("Testo giustificato", isOn: $justify)
                Toggle("Sillabazione automatica", isOn: $hyphenate)
            }
            .disabled(isCollab)
        }
        .formStyle(.grouped)
    }
}

struct StructureSettingsView: View {
    @AppStorage(Keys.theme) private var themeID = "classico"
    @AppStorage(Keys.titleFromFilename) private var titleFromFilename = true
    @AppStorage(Keys.author) private var author = ""
    @AppStorage(Keys.dateMode) private var dateMode = "none"
    @AppStorage(Keys.customDate) private var customDate = ""
    @AppStorage(Keys.toc) private var toc = false
    @AppStorage(Keys.tocDepth) private var tocDepth = 3
    @AppStorage(Keys.numberSections) private var numberSections = false
    @AppStorage(Keys.chapterNewPage) private var chapterNewPage = false
    @AppStorage(Keys.pageNumbers) private var pageNumbers = "center"
    @AppStorage(Keys.skipFirstPage) private var skipFirstPage = false
    @AppStorage(Keys.headerLeft) private var headerLeft = ""
    @AppStorage(Keys.headerRight) private var headerRight = ""

    private var isCollab: Bool { themeID == "collab" }

    var body: some View {
        Form {
            Section("Titolo, autore e data") {
                Toggle("Usa il nome del file come titolo (se il documento non ne ha uno)", isOn: $titleFromFilename)
                TextField("Autore", text: $author, prompt: Text("facoltativo"))
                Picker("Data", selection: $dateMode) {
                    Text("Nessuna").tag("none")
                    Text("Oggi").tag("today")
                    Text("Scritta da me").tag("custom")
                }
                if dateMode == "custom" {
                    TextField("Testo della data", text: $customDate, prompt: Text("es. Dicembre 2026"))
                }
            }
            Section("Indice e sezioni") {
                Toggle("Indice all'inizio", isOn: $toc)
                    .disabled(isCollab)
                Picker("Livelli nell'indice", selection: $tocDepth) {
                    ForEach(1...4, id: \.self) { level in
                        Text("\(level)").tag(level)
                    }
                }
                .disabled(isCollab || !toc)
                Toggle("Numera le sezioni (1, 1.1, 1.2…)", isOn: $numberSections)
                Toggle("Ogni capitolo (titolo #) su una nuova pagina", isOn: $chapterNewPage)
                    .disabled(isCollab)
            }
            Section("Numeri di pagina e intestazione") {
                Picker("Numeri di pagina", selection: $pageNumbers) {
                    Text("Nessuno").tag("none")
                    Text("In basso al centro").tag("center")
                    Text("In basso a destra").tag("right")
                    Text("«Pagina 2 di 10»").tag("total")
                }
                Toggle("Niente numero e intestazione sulla prima pagina", isOn: $skipFirstPage)
                TextField("Intestazione a sinistra", text: $headerLeft, prompt: Text("es. Corso di ROS 2"))
                TextField("Intestazione a destra", text: $headerRight, prompt: Text("es. COLLAB · UniBa"))
            }
            .disabled(isCollab)
        }
        .formStyle(.grouped)
    }
}

struct ObsidianSettingsView: View {
    @AppStorage(Keys.obsCallouts) private var callouts = true
    @AppStorage(Keys.obsWikilinks) private var wikilinks = true
    @AppStorage(Keys.obsSearchVault) private var searchVault = true
    @AppStorage(Keys.obsHighlights) private var highlights = true
    @AppStorage(Keys.obsComments) private var comments = true

    var body: some View {
        Form {
            Section {
                Toggle("Converti i callout  > [!note]", isOn: $callouts)
                Toggle("Converti i collegamenti  [[Nota|alias]]  in testo", isOn: $wikilinks)
                Toggle("Cerca le immagini  ![[foto.png]]  in tutto il vault", isOn: $searchVault)
                Toggle("Converti l'evidenziato  ==testo==", isOn: $highlights)
                Toggle("Togli i commenti  %% … %%", isOn: $comments)
            } footer: {
                Text("Il vault è la cartella che contiene la cartella nascosta .obsidian. Le immagini vengono cercate prima accanto al file, poi in tutto il vault.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct AdvancedSettingsView: View {
    @ObservedObject var model = AppModel.shared
    @AppStorage(Keys.pandocPath) private var pandocPath = ""
    @AppStorage(Keys.typstPath) private var typstPath = ""
    @AppStorage(Keys.extraPandocArgs) private var extraPandocArgs = ""
    @AppStorage(Keys.keepTyp) private var keepTyp = false

    private func found(_ name: String) -> String {
        Converter.tool(name, override: "") ?? "non trovato"
    }

    var body: some View {
        Form {
            Section("Programmi") {
                TextField("Pandoc", text: $pandocPath, prompt: Text(found("pandoc")))
                TextField("Typst", text: $typstPath, prompt: Text(found("typst")))
                LabeledContent("Tema COLLAB", value: model.collabInstalled ? "installato" : "non installato (rilancia build.sh)")
                HStack {
                    Text(model.missingTools.isEmpty ? "Pandoc e Typst trovati." : "Mancano: \(model.missingTools.joined(separator: ", "))")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Ricontrolla") { model.checkTools() }
                }
            }
            Section {
                TextField("Opzioni in più per Pandoc", text: $extraPandocArgs, prompt: Text("es. --shift-heading-level-by=-1"))
                Toggle("Conserva il file .typ accanto al PDF", isOn: $keepTyp)
            } header: {
                Text("Per esperti")
            } footer: {
                Text("Il file .typ è il documento intermedio di Typst: utile per capire un problema di impaginazione.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section {
                Button("Ripristina le impostazioni predefinite") {
                    resetSettings()
                    model.checkTools()
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Servizi del Finder (clic destro → Servizi → Converti in PDF)

final class ServiceProvider: NSObject {
    @objc(convertFiles:userData:error:)
    func convertFiles(_ pboard: NSPasteboard, userData: String, error: AutoreleasingUnsafeMutablePointer<NSString>) {
        let urls = (pboard.readObjects(forClasses: [NSURL.self],
                                       options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
        Task { @MainActor in
            NSApp.activate(ignoringOtherApps: true)
            AppModel.shared.add(urls)
        }
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    let services = ServiceProvider()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = services
        NSUpdateDynamicServices()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        Task { @MainActor in
            AppModel.shared.add(urls)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct MarkdownInPDFApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    init() {
        registerDefaults()
    }

    var body: some Scene {
        Window("Markdown in PDF", id: "main") {
            ContentView()
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Converti file…") {
                    Task { @MainActor in AppModel.shared.chooseFiles() }
                }
                .keyboardShortcut("o", modifiers: .command)
            }
        }

        Settings {
            SettingsView()
        }
    }
}
