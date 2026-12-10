// Markdown in PDF — visualizzatore di file Markdown (anche note di Obsidian) e convertitore in PDF.
// Motori: Pandoc + Typst (temi Classico, GitHub, Moderno) oppure md2pdf.py (tema COLLAB).
// Anteprima: Pandoc -> HTML in una WKWebView.
// Autore: Michele De Carolis — https://github.com/micheleDeca/markdown-in-pdf
// Compilazione: build.sh
//
// Nota: niente @State, @StateObject né altre macro di SwiftUI, perché i Command Line Tools
// (senza Xcode completo) non includono il plugin che le compila.

import SwiftUI
import AppKit
import WebKit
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
    // Visualizzatore
    static let viewerMode = "viewerMode"            // preview | split | source
    static let previewFontSize = "previewFontSize"
    static let previewWidth = "previewWidth"        // px, 0 = tutta la finestra
    static let previewColumnWidth = "previewColumnWidth"  // larghezza a cui torna il pulsante "testo in colonna"
    static let editorFontSize = "editorFontSize"
    static let previewTheme = "previewTheme"        // github | classico | moderno | collab
    static let homeList = "homeList"                // recent | jobs
    static let settingsTab = "settingsTab"          // scheda aperta nelle Impostazioni
}

/// Identificatore comune: Home e documenti stanno nella stessa finestra, come schede.
let tabGroupID = "markdown-in-pdf"

let repositoryURL = "https://github.com/micheleDeca/markdown-in-pdf"
let authorName = "Michele De Carolis"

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
    Keys.viewerMode: "preview",
    Keys.previewFontSize: 16,
    Keys.previewWidth: 860,
    Keys.previewColumnWidth: 860,
    Keys.editorFontSize: 14,
    Keys.previewTheme: "github",
    Keys.homeList: "recent",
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
    /// Il PDF lo crea md2pdf.py del lab invece di Typst.
    var isCollab: Bool = false
    /// Solo per i template personali basati su COLLAB: foglio di stile al posto di quello del lab.
    var collabCSS: URL? = nil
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
    Theme(id: "collab", name: "COLLAB", font: "Manrope", usesGitHubSyntax: false, rules: "", isCollab: true),
]

func builtInTheme(_ id: String) -> Theme {
    themes.first { $0.id == id } ?? themes[0]
}

/// Tema incluso o template personale ("custom:<cartella>"). Se il template non c'è più, il tema Classico.
func theme(withID id: String) -> Theme {
    if let template = CustomTemplate.load(id: id) {
        let base = builtInTheme(template.basedOn)
        let rules = base.isCollab ? "" : ((try? String(contentsOf: template.pdfTypURL, encoding: .utf8)) ?? base.rules)
        return Theme(id: id, name: template.name, font: template.font.isEmpty ? base.font : template.font,
                     usesGitHubSyntax: base.usesGitHubSyntax, rules: rules,
                     isCollab: base.isCollab, collabCSS: base.isCollab ? template.pdfCSSURL : nil)
    }
    return builtInTheme(id)
}

/// Come `theme(withID:).isCollab`, senza leggere i file delle regole.
func themeIsCollab(_ id: String) -> Bool {
    if let template = CustomTemplate.load(id: id) { return template.isCollab }
    return builtInTheme(id).isCollab
}

// MARK: - Template personali

let customTemplatePrefix = "custom:"

/// Un template personale: una cartella con template.json, preview.css e pdf.typ (o pdf.css se è basato su COLLAB).
struct CustomTemplate: Identifiable, Equatable {
    let folder: URL
    let name: String
    let basedOn: String
    let font: String

    var id: String { customTemplatePrefix + folder.lastPathComponent }
    var infoURL: URL { folder.appendingPathComponent("template.json") }
    var previewCSSURL: URL { folder.appendingPathComponent("preview.css") }
    var pdfTypURL: URL { folder.appendingPathComponent("pdf.typ") }
    var pdfCSSURL: URL { folder.appendingPathComponent("pdf.css") }
    var isCollab: Bool { builtInTheme(basedOn).isCollab }
    var pdfStyleURL: URL { isCollab ? pdfCSSURL : pdfTypURL }
    var baseName: String { builtInTheme(basedOn).name }

    static var directory: URL {
        Converter.collabSupportDir.appendingPathComponent("Template", isDirectory: true)
    }

    static func load(folder: URL) -> CustomTemplate? {
        guard let data = try? Data(contentsOf: folder.appendingPathComponent("template.json")),
              let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }
        let name = ((json["name"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let basedOn = (json["basedOn"] as? String) ?? "github"
        let font = ((json["font"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return CustomTemplate(folder: folder,
                              name: name.isEmpty ? folder.lastPathComponent : name,
                              basedOn: themes.contains { $0.id == basedOn } ? basedOn : "github",
                              font: font)
    }

    static func load(id: String) -> CustomTemplate? {
        guard id.hasPrefix(customTemplatePrefix) else { return nil }
        let folderName = String(id.dropFirst(customTemplatePrefix.count))
        guard !folderName.isEmpty, !folderName.contains("/"), !folderName.hasPrefix(".") else { return nil }
        return load(folder: directory.appendingPathComponent(folderName, isDirectory: true))
    }

    static func all() -> [CustomTemplate] {
        let folders = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        return folders.compactMap { load(folder: $0) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

/// Voci dei menu Tema e Stile: prima i temi inclusi, poi i template personali.
@ViewBuilder
func templateChoices(_ templates: [CustomTemplate]) -> some View {
    ForEach(themes, id: \.id) { item in
        Text(item.name).tag(item.id)
    }
    if !templates.isEmpty {
        Divider()
        ForEach(templates) { template in
            Text(template.name).tag(template.id)
        }
    }
}

/// I template personali e le azioni per crearli, modificarli ed eliminarli.
@MainActor
final class TemplateStore: ObservableObject {
    static let shared = TemplateStore()

    @Published private(set) var templates: [CustomTemplate] = []
    /// Cambia quando cambia un file dei template, così le anteprime si ridisegnano.
    @Published private(set) var revision = 0
    private var signature = ""

    private init() {
        reload()
    }

    func reload() {
        let list = CustomTemplate.all()
        if list != templates { templates = list }
        let newSignature = Self.signature(of: list)
        if newSignature != signature {
            signature = newSignature
            revision += 1
        }
    }

    private static func signature(of list: [CustomTemplate]) -> String {
        let fm = FileManager.default
        return list.map { template -> String in
            let stamps = [template.infoURL, template.previewCSSURL, template.pdfStyleURL].map { url -> String in
                let date = (try? fm.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
                return String(date?.timeIntervalSince1970 ?? 0)
            }
            return template.id + "=" + stamps.joined(separator: ",")
        }.joined(separator: "|")
    }

    // MARK: Azioni

    /// Crea un template copiando un tema incluso o un altro template, e lo sceglie per anteprima e PDF.
    @discardableResult
    func duplicate(_ sourceID: String) -> CustomTemplate? {
        let sourceName = theme(withID: sourceID).name
        guard let name = Self.askName(title: "Nuovo template",
                                      message: "Parte come copia di «\(sourceName)»: poi puoi cambiarne colori, caratteri e stili.",
                                      value: "\(sourceName) (copia)") else { return nil }
        do {
            let created = try create(name: name, from: sourceID)
            reload()
            UserDefaults.standard.set(created.id, forKey: Keys.previewTheme)
            UserDefaults.standard.set(created.id, forKey: Keys.theme)
            return created
        } catch {
            Self.showError("Impossibile creare il template.", detail: error.localizedDescription)
            return nil
        }
    }

    func rename(_ template: CustomTemplate) {
        guard let name = Self.askName(title: "Rinomina il template", message: "", value: template.name) else { return }
        do {
            try Self.updateInfo(["name": name], in: template.folder)
            reload()
        } catch {
            Self.showError("Impossibile rinominare il template.", detail: error.localizedDescription)
        }
    }

    func delete(_ template: CustomTemplate) {
        let alert = NSAlert()
        alert.messageText = "Eliminare il template «\(template.name)»?"
        alert.informativeText = "La sua cartella va nel Cestino: se cambi idea la recuperi da lì."
        alert.addButton(withTitle: "Elimina")
        alert.addButton(withTitle: "Annulla")
        alert.buttons.first?.hasDestructiveAction = true
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            try FileManager.default.trashItem(at: template.folder, resultingItemURL: nil)
        } catch {
            Self.showError("Impossibile eliminare il template.", detail: error.localizedDescription)
            return
        }
        let defaults = UserDefaults.standard
        if defaults.string(forKey: Keys.theme) == template.id { defaults.set("classico", forKey: Keys.theme) }
        if defaults.string(forKey: Keys.previewTheme) == template.id { defaults.set("github", forKey: Keys.previewTheme) }
        reload()
    }

    /// Apre un file del template in un editor per programmatori, se ce n'è uno, altrimenti in TextEdit.
    func edit(_ url: URL) {
        let ws = NSWorkspace.shared
        let editors = ["com.microsoft.VSCode", "dev.zed.Zed", "com.sublimetext.4",
                       "com.barebones.bbedit", "com.coteditor.CotEditor"]
        let app = editors.lazy.compactMap { ws.urlForApplication(withBundleIdentifier: $0) }.first
            ?? URL(fileURLWithPath: "/System/Applications/TextEdit.app")
        ws.open([url], withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
    }

    func reveal(_ template: CustomTemplate) {
        NSWorkspace.shared.activateFileViewerSelecting([template.previewCSSURL, template.pdfStyleURL])
    }

    func openFolder() {
        try? FileManager.default.createDirectory(at: CustomTemplate.directory, withIntermediateDirectories: true)
        NSWorkspace.shared.open(CustomTemplate.directory)
    }

    // MARK: Creazione dei file

    private func create(name: String, from sourceID: String) throws -> CustomTemplate {
        let fm = FileManager.default
        try fm.createDirectory(at: CustomTemplate.directory, withIntermediateDirectories: true)
        let folder = Self.newFolder(for: name)
        if let source = CustomTemplate.load(id: sourceID) {
            try fm.copyItem(at: source.folder, to: folder)
            try Self.updateInfo(["name": name], in: folder)
        } else {
            let base = builtInTheme(sourceID)
            try fm.createDirectory(at: folder, withIntermediateDirectories: true)
            try Self.updateInfo(["name": name, "basedOn": base.id, "font": base.font], in: folder)
            let preview = Self.previewHeader + PreviewRenderer.previewCSS + "\n" + PreviewRenderer.themeCSS(base.id) + "\n"
            try preview.write(to: folder.appendingPathComponent("preview.css"), atomically: true, encoding: .utf8)
            if base.isCollab {
                let lab = Bundle.main.resourceURL?.appendingPathComponent("collab-md2pdf/collab/style.css")
                let css = lab.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
                try (Self.collabHeader + css).write(to: folder.appendingPathComponent("pdf.css"), atomically: true, encoding: .utf8)
            } else {
                try (Self.typstHeader + base.rules + "\n").write(to: folder.appendingPathComponent("pdf.typ"), atomically: true, encoding: .utf8)
            }
        }
        guard let created = CustomTemplate.load(folder: folder) else { throw CocoaError(.fileReadCorruptFile) }
        return created
    }

    private static func newFolder(for name: String) -> URL {
        let cleaned: [Character] = name.map { ch in "/:\\".contains(ch) ? Character("-") : ch }
        var base = String(cleaned).trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: ".")))
        if base.isEmpty { base = "Template" }
        var folder = CustomTemplate.directory.appendingPathComponent(base, isDirectory: true)
        var number = 2
        while FileManager.default.fileExists(atPath: folder.path) {
            folder = CustomTemplate.directory.appendingPathComponent("\(base) \(number)", isDirectory: true)
            number += 1
        }
        return folder
    }

    /// Cambia alcune voci di template.json e lascia com'erano le altre (per esempio quelle dell'editor grafico).
    static func updateInfo(_ changes: [String: String], in folder: URL) throws {
        let url = folder.appendingPathComponent("template.json")
        var info: [String: Any] = [:]
        if let data = try? Data(contentsOf: url),
           let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            info = json
        }
        for (key, value) in changes { info[key] = value }
        let data = try JSONSerialization.data(withJSONObject: info, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: url)
    }

    private static func askName(title: String, message: String, value: String) -> String? {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        field.stringValue = value
        alert.accessoryView = field
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Annulla")
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    static func showError(_ message: String, detail: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = message
        alert.informativeText = detail
        alert.runModal()
    }

    private static let previewHeader = """
    /* Template personale: stile dell'anteprima nel visualizzatore (CSS).
       Salva il file e torna nell'app: l'anteprima si aggiorna da sola.
       Il documento sta dentro <article class="markdown-body">.
       Le regole dentro @media (prefers-color-scheme: dark) valgono quando il Mac usa l'aspetto scuro,
       quelle dentro @media (prefers-color-scheme: light) solo con l'aspetto chiaro.
       Caratteri del COLLAB sempre disponibili: "Manrope", "Outfit", "JetBrains Mono". */


    """

    private static let typstHeader = """
    // Template personale: stile del PDF, con regole Typst applicate a tutto il documento.
    // Sono quelle del tema da cui sei partito: cambiale come vuoi. Esempi:
    //   #show heading: set text(fill: rgb("#143d59"))
    //   #show link: set text(fill: rgb("#0969da"))
    // Guida alle regole: https://typst.app/docs/reference/styling/
    // Formato, margini, dimensione del testo e numeri di pagina restano nelle Impostazioni;
    // il carattere predefinito del template si cambia in template.json ("font").


    """

    private static let collabHeader = """
    /* Template personale basato su COLLAB: stile del PDF.
       È una copia del foglio di stile del tema COLLAB (md2pdf.py): il PDF usa questo al posto dell'originale.
       Cambia colori, caratteri, copertina e box come vuoi. */


    """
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
        case html    // per l'anteprima del visualizzatore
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
        case .collab, .html:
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
                case .typst, .html:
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
                if self.mode != .collab,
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
                let target = (g[1] ?? "").trimmingCharacters(in: .whitespaces)
                var label = target
                if let alias = g[4], !alias.isEmpty { label = alias }
                // Nell'anteprima il collegamento resta cliccabile e apre l'altra nota
                if self.mode == .html {
                    let file = target.lowercased().hasSuffix(".md") ? target : target + ".md"
                    if let url = self.resolve(file) {
                        return "[\(label)](\(self.formatPath(url)))"
                    }
                }
                return label
            }
        }

        // Evidenziato:  ==testo==
        if options.obsHighlights {
            text = Preprocessor.replace(text, pattern: #"==(?=\S)([^=\n]+?)(?<=\S)=="#) { g in
                let inner = g[1] ?? ""
                switch self.mode {
                case .collab, .html:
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

        // Anteprima: link relativi ad altri file -> percorso assoluto, così restano cliccabili
        if mode == .html {
            text = Preprocessor.replace(text, pattern: #"(?<!!)\[([^\]]*)\]\(([^)\s]+)\)"#) { g in
                let dest = g[2] ?? ""
                if dest.hasPrefix("/") || dest.hasPrefix("#") || dest.contains(":") { return nil }
                let decoded = dest.removingPercentEncoding ?? dest
                let url = self.mdDir.appendingPathComponent(decoded).standardizedFileURL
                guard FileManager.default.fileExists(atPath: url.path) else { return nil }
                return "[\(g[1] ?? "")](\(self.formatPath(url)))"
            }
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
        var args = [paths.script, tmpFile.path, "-o", output.path, "--lang", o.language == "en" ? "en" : "it"]
        if let css = theme(withID: o.theme).collabCSS, FileManager.default.fileExists(atPath: css.path) {
            args += ["--css", css.path]
        }
        let (code, out) = run(paths.python, args, in: tmp)
        if code != 0 {
            return .failure(ConversionError(message: "Il tema COLLAB non è riuscito a creare il PDF.", log: trimmed(out)))
        }
        return .success(ConversionResult(output: output, log: trimmed(out)))
    }

    // MARK: Conversione principale

    /// `textOverride`: testo da usare al posto del contenuto del file (export dal visualizzatore).
    static func convert(_ input: URL, to output: URL, options o: ConversionOptions,
                        textOverride: String? = nil) -> Result<ConversionResult, ConversionError> {
        let fm = FileManager.default
        try? fm.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)

        let tmp = fm.temporaryDirectory.appendingPathComponent("markdown-in-pdf-" + UUID().uuidString, isDirectory: true)
        do {
            try fm.createDirectory(at: tmp, withIntermediateDirectories: true)
        } catch {
            return .failure(ConversionError(message: "Impossibile creare la cartella temporanea.", log: ""))
        }
        defer { try? fm.removeItem(at: tmp) }

        guard let text = textOverride ?? (try? String(contentsOf: input, encoding: .utf8)) else {
            return .failure(ConversionError(message: "Impossibile leggere il file (deve essere un testo UTF-8).", log: ""))
        }

        if themeIsCollab(o.theme) {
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
    var textOverride: String? = nil
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var jobs: [Job] = []
    @Published var missingTools: [String] = []
    @Published var collabInstalled = false
    @Published var isDropTargeted = false
    @Published var isOpenDropTargeted = false
    @Published var recents: [URL] = []

    /// La finestra Home, per il pulsante "Home" dei documenti.
    weak var homeWindow: NSWindow?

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

    // MARK: Visualizzatore

    /// Apre i file nel visualizzatore (ognuno in una nuova scheda).
    func open(_ urls: [URL]) {
        for file in AppModel.markdownFiles(in: urls) {
            NSDocumentController.shared.openDocument(withContentsOf: file, display: true) { _, _, _ in }
        }
    }

    /// Finestra standard "Apri…" del visualizzatore.
    func showOpenPanel() {
        NSDocumentController.shared.openDocument(nil)
    }

    func refreshRecents() {
        recents = NSDocumentController.shared.recentDocumentURLs
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    func clearRecents() {
        NSDocumentController.shared.clearRecentDocuments(nil)
        refreshRecents()
    }

    // MARK: Coda di conversione

    func add(_ urls: [URL]) {
        let files = AppModel.markdownFiles(in: urls)
        if !files.isEmpty {
            UserDefaults.standard.set("jobs", forKey: Keys.homeList)   // mostra l'elenco delle conversioni
        }
        for file in files {
            guard let output = plannedOutput(for: file) else { continue }
            let job = Job(input: file, output: output, state: .waiting)
            jobs.insert(job, at: 0)
            queue.append(job.id)
        }
        runNext()
    }

    /// Esporta in PDF il testo aperto nel visualizzatore.
    func export(text: String, source: URL) {
        guard let output = plannedOutput(for: source) else { return }
        UserDefaults.standard.set("jobs", forKey: Keys.homeList)
        var job = Job(input: source, output: output, state: .waiting)
        job.textOverride = text
        jobs.insert(job, at: 0)
        queue.append(job.id)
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
        let textOverride = jobs[index].textOverride
        let options = ConversionOptions.current()
        let start = Date()
        isRunning = true
        Task.detached(priority: .userInitiated) {
            let result = Converter.convert(input, to: output, options: options, textOverride: textOverride)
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
    @AppStorage(Keys.homeList) private var homeList = "recent"
    @ObservedObject private var templateStore = TemplateStore.shared

    private var isCollab: Bool { themeIsCollab(themeID) }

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
            dropZones
            quickSettings
            bottomSection
        }
        .padding(16)
        .frame(minWidth: 700, minHeight: 700)
        .background(TabGroupJoiner(role: .home))
        .onAppear { model.refreshRecents() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            model.refreshRecents()
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    model.showOpenPanel()
                } label: {
                    Label("Apri…", systemImage: "doc.text.magnifyingglass")
                }
                .help("Apri un file .md nel visualizzatore (⌘O)")
                Button {
                    model.chooseFiles()
                } label: {
                    Label("Converti file…", systemImage: "arrow.down.doc")
                }
                .help("Scegli i file .md da convertire (⌘⇧O)")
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

    private func dropCard(title: String, subtitle: String, icon: String, buttonTitle: String,
                          targeted: Bool, action: @escaping () -> Void) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14)
                .fill(targeted ? Color.accentColor.opacity(0.10) : Color.secondary.opacity(0.04))
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(targeted ? Color.accentColor : Color.secondary.opacity(0.45),
                              style: StrokeStyle(lineWidth: 2, dash: [7]))
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 30))
                    .foregroundStyle(targeted ? Color.accentColor : Color.secondary)
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button(buttonTitle, action: action)
                    .padding(.top, 2)
            }
            .padding(12)
        }
        .frame(height: 150)
    }

    private var dropZones: some View {
        HStack(spacing: 12) {
            dropCard(title: "Apri e leggi",
                     subtitle: "Trascina qui i file .md: ognuno si apre in una nuova scheda",
                     icon: "doc.text.magnifyingglass",
                     buttonTitle: "Apri…",
                     targeted: model.isOpenDropTargeted) {
                model.showOpenPanel()
            }
            .dropDestination(for: URL.self) { urls, _ in
                model.open(urls)
                return true
            } isTargeted: { targeted in
                model.isOpenDropTargeted = targeted
            }

            dropCard(title: "Converti in PDF",
                     subtitle: "Trascina qui i file .md o una cartella",
                     icon: "arrow.down.doc",
                     buttonTitle: "Scegli file…",
                     targeted: model.isDropTargeted) {
                model.chooseFiles()
            }
            .dropDestination(for: URL.self) { urls, _ in
                model.add(urls)
                return true
            } isTargeted: { targeted in
                model.isDropTargeted = targeted
            }
        }
    }

    private var bottomSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("", selection: $homeList) {
                Text("File recenti").tag("recent")
                Text(model.jobs.isEmpty ? "Conversioni" : "Conversioni (\(model.jobs.count))").tag("jobs")
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .frame(width: 320)
            if homeList == "jobs" {
                results
            } else {
                recentList
            }
        }
    }

    @ViewBuilder
    private var recentList: some View {
        if model.recents.isEmpty {
            VStack(spacing: 6) {
                Spacer()
                Image(systemName: "clock")
                    .font(.system(size: 26))
                    .foregroundStyle(.tertiary)
                Text("Nessun file aperto di recente")
                    .foregroundStyle(.secondary)
                Text("I file che apri nel visualizzatore compaiono qui.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else {
            List {
                ForEach(model.recents, id: \.self) { url in
                    RecentRow(url: url, model: model)
                }
            }
            .listStyle(.inset)
            HStack {
                Spacer()
                Button("Svuota l'elenco dei recenti") { model.clearRecents() }
            }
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
                    if templateStore.templates.isEmpty {
                        Picker("", selection: $themeID) {
                            templateChoices([])
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 400)
                    } else {
                        // Con i template personali le voci sono troppe per i pulsanti affiancati.
                        Picker("", selection: $themeID) {
                            templateChoices(templateStore.templates)
                        }
                        .labelsHidden()
                        .frame(maxWidth: 260)
                    }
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
                Text("Trascina i file nel riquadro «Converti in PDF» qui sopra.")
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

struct RecentRow: View {
    let url: URL
    let model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "doc.text")
                .foregroundStyle(.secondary)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(url.deletingPathExtension().lastPathComponent)
                    .fontWeight(.medium)
                    .lineLimit(1)
                Text((url.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer(minLength: 8)
            Button("Apri") { model.open([url]) }
            Button {
                model.add([url])
            } label: {
                Image(systemName: "arrow.down.doc")
            }
            .help("Converti in PDF")
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { model.open([url]) }
        .contextMenu {
            Button("Apri nel visualizzatore") { model.open([url]) }
            Button("Converti in PDF") { model.add([url]) }
            Button("Mostra nel Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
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
            Button("Apri il file Markdown nel visualizzatore") {
                NSDocumentController.shared.openDocument(withContentsOf: job.input, display: true) { _, _, _ in }
            }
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

// MARK: - Schede: Home e documenti nella stessa finestra

enum WindowRole {
    case home
    case document
}

/// Vista invisibile che, appena entra in una finestra, la mette nel gruppo di schede dell'app.
struct TabGroupJoiner: NSViewRepresentable {
    let role: WindowRole

    func makeNSView(context: Context) -> TabGroupView {
        TabGroupView(role: role)
    }

    func updateNSView(_ nsView: TabGroupView, context: Context) {}
}

final class TabGroupView: NSView {
    let role: WindowRole

    init(role: WindowRole) {
        self.role = role
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) non usato")
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window = window else { return }
        window.tabbingIdentifier = tabGroupID
        window.tabbingMode = .preferred
        if role == .home {
            AppModel.shared.homeWindow = window
        }
        Task { @MainActor in
            self.joinTabGroup(window)
        }
    }

    private func joinTabGroup(_ window: NSWindow) {
        if let siblings = window.tabbedWindows, siblings.count > 1 { return }   // è già in un gruppo
        let others = NSApp.windows.filter {
            $0 !== window && $0.tabbingIdentifier == tabGroupID && $0.isVisible
        }
        guard let host = others.first(where: { $0.isKeyWindow }) ?? others.first else { return }
        host.addTabbedWindow(window, ordered: .above)
        window.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Visualizzatore: documento

extension UTType {
    static var markdownText: UTType {
        UTType(importedAs: "net.daringfireball.markdown", conformingTo: .plainText)
    }
}

struct MarkdownDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.markdownText, .plainText] }
    static var writableContentTypes: [UTType] { [.markdownText] }

    var text: String

    init(text: String = "") {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let text = String(data: data, encoding: .utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.text = text
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

// MARK: - Visualizzatore: Markdown -> HTML

enum PreviewRenderer {
    static func escapeHTML(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    /// `custom`: CSS da usare al posto di quello del tema (l'editor grafico mostra così le modifiche non salvate).
    static func page(body: String, fontSize: Int, maxWidth: Int, theme: String, css custom: String? = nil) -> String {
        let width = maxWidth > 0 ? "\(maxWidth)px" : "none"
        return "<!DOCTYPE html><html><head><meta charset=\"utf-8\"><style>:root { --font-size: \(fontSize)px; --max-width: \(width); }\n"
            + fontFaces + "\n" + (custom ?? css(for: theme))
            + "</style></head><body><article class=\"markdown-body\">"
            + body
            + "</article></body></html>"
    }

    /// Indirizzo di un font del tema COLLAB incluso nell'app.
    static func collabFont(_ file: String) -> String {
        guard let resources = Bundle.main.resourceURL else { return "" }
        return resources.appendingPathComponent("collab-md2pdf/collab/fonts/" + file).absoluteString
    }

    /// Caratteri del COLLAB inclusi nell'app: si possono usare in ogni stile, anche nei template personali.
    static var fontFaces: String {
        """
        @font-face { font-family: "Manrope"; font-weight: 200 800; src: url("\(collabFont("manrope-latin.woff2"))") format("woff2"); }
        @font-face { font-family: "Manrope"; font-weight: 200 800; src: url("\(collabFont("manrope-latin-ext.woff2"))") format("woff2"); unicode-range: U+0100-024F, U+1E00-1EFF; }
        @font-face { font-family: "Outfit"; font-weight: 100 900; src: url("\(collabFont("outfit-latin.woff2"))") format("woff2"); }
        @font-face { font-family: "Outfit"; font-weight: 100 900; src: url("\(collabFont("outfit-latin-ext.woff2"))") format("woff2"); unicode-range: U+0100-024F, U+1E00-1EFF; }
        @font-face { font-family: "JetBrains Mono"; font-weight: 100 800; src: url("\(collabFont("jetbrains-mono-latin.woff2"))") format("woff2"); }
        """
    }

    /// CSS completo dell'anteprima: quello di un tema incluso, o il preview.css di un template personale.
    static func css(for theme: String) -> String {
        if let template = CustomTemplate.load(id: theme),
           let text = try? String(contentsOf: template.previewCSSURL, encoding: .utf8) {
            return text
        }
        let id = themes.contains { $0.id == theme } ? theme : "github"
        return previewCSS + "\n" + themeCSS(id)
    }

    /// Modelli di visualizzazione dell'anteprima (in aggiunta allo stile di base, simile a GitHub).
    static func themeCSS(_ theme: String) -> String {
        switch theme {
        case "classico":
            return """
            body, h1, h2, h3, h4, h5, h6 { font-family: "Charter", "Georgia", "Times New Roman", serif; }
            h1, h2 { border-bottom: none; }
            pre { border-radius: 4px; }
            @media (prefers-color-scheme: light) {
              a { color: #1a4fa0; }
              pre { background: #f5f5f4; }
            }
            @media (prefers-color-scheme: dark) {
              a { color: #79a6ff; }
              pre { background: #1c1c1e; }
            }
            """
        case "moderno":
            return """
            body { font-family: "Avenir Next", "Helvetica Neue", sans-serif; }
            h1, h2 { border-bottom: none; }
            pre { border-radius: 0 8px 8px 0; border-left: 3px solid; }
            blockquote { border-left: 3px solid; padding: .6em 1em; border-radius: 0 8px 8px 0; }
            @media (prefers-color-scheme: light) {
              h1, h2, h3, h4, h5, h6, a { color: #1a4fa0; }
              pre, blockquote { background: #f3f5f9; border-color: #1a4fa0; color: inherit; }
              th { background: #eef1f6; }
            }
            @media (prefers-color-scheme: dark) {
              h1, h2, h3, h4, h5, h6, a { color: #7fb0ff; }
              pre, blockquote { background: #161d29; border-color: #4a7fd6; color: inherit; }
              th { background: #161d29; }
            }
            """
        case "collab":
            return """
            body { font-family: "Manrope", -apple-system, sans-serif; font-variant-numeric: tabular-nums; }
            h1, h2, h3, h4, h5, h6, th { font-family: "Outfit", -apple-system, sans-serif; letter-spacing: -0.015em; }
            h1 { font-size: 2.3em; border-bottom: none; }
            h2 { border-bottom: 2px solid #f4b41c; }
            code { font-family: "JetBrains Mono", "SF Mono", Menlo, monospace; }
            pre { border-radius: 14px; }
            blockquote { border-left: 4px solid #f4b41c; padding: .6em 1em; border-radius: 0 14px 14px 0; }
            th, td { border: none; border-bottom: 1px solid; }
            @media (prefers-color-scheme: light) {
              body { color: #3d4c57; }
              h1, h2, h3, h4, h5, h6 { color: #143d59; }
              strong { color: #0e1a24; }
              a { color: #1d5077; }
              code { background: #e8f0f6; color: #0a2537; }
              pre { background: #e8f0f6; }
              blockquote { background: #f1f4f6; color: #3d4c57; }
              th { background: #e8f0f6; color: #143d59; }
              th, td { border-color: #e2e8ec; }
              mark { background: #fdeec4; }
              ol li::marker { color: #143d59; font-weight: 700; }
              ul li::marker { color: #5a8fb5; }
              code span.kw { color: #0000ff; } code span.cf { color: #af00db; }
              code span.fu { color: #795e26; } code span.dt { color: #267f99; }
              code span.st, code span.ch { color: #a31515; }
              code span.dv, code span.bn, code span.fl { color: #098658; }
              code span.co { color: #008000; } code span.va { color: #001080; }
            }
            @media (prefers-color-scheme: dark) {
              body { background: #0a2537; color: #c6cfd5; }
              h1, h2, h3, h4, h5, h6, strong { color: #ffffff; }
              a { color: #9cbbd1; }
              code, pre { background: #0f3149; color: #e8f0f6; }
              blockquote { background: #0f3149; color: #c6cfd5; }
              th { background: #0f3149; color: #ffffff; }
              th, td { border-color: #1d5077; }
            }
            """
        default:
            return ""
        }
    }

    static func html(for text: String, fileURL: URL?, fontSize: Int, maxWidth: Int, theme: String,
                     css custom: String? = nil) -> String {
        let options = ConversionOptions.current()
        guard let pandoc = Converter.tool("pandoc", override: options.pandocPath) else {
            return page(body: "<p class=\"error\">Per l'anteprima serve Pandoc. Nel Terminale: <code>brew install pandoc</code></p>",
                        fontSize: fontSize, maxWidth: maxWidth, theme: theme, css: custom)
        }
        let fm = FileManager.default
        let work = fm.temporaryDirectory.appendingPathComponent("markdown-in-pdf-render-" + UUID().uuidString, isDirectory: true)
        try? fm.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: work) }

        let base = fileURL ?? work.appendingPathComponent("senza-titolo.md")
        let prepared = Preprocessor(mdFile: base, mode: .html, options: options).process(text)
        do {
            try prepared.write(to: work.appendingPathComponent("input.md"), atomically: true, encoding: .utf8)
        } catch {
            return page(body: "<p class=\"error\">Impossibile preparare l'anteprima.</p>", fontSize: fontSize, maxWidth: maxWidth, theme: theme, css: custom)
        }
        let args = ["input.md", "-f", "commonmark_x+yaml_metadata_block", "-t", "html5",
                    "--mathml", "--wrap=none", "-o", "output.html"]
        let (code, log) = Converter.run(pandoc, args, in: work)
        guard code == 0,
              let body = try? String(contentsOf: work.appendingPathComponent("output.html"), encoding: .utf8) else {
            return page(body: "<pre class=\"error\">" + escapeHTML(Converter.trimmed(log)) + "</pre>",
                        fontSize: fontSize, maxWidth: maxWidth, theme: theme, css: custom)
        }
        return page(body: body, fontSize: fontSize, maxWidth: maxWidth, theme: theme, css: custom)
    }

    /// Stile dell'anteprima, simile a GitHub, chiaro o scuro come il sistema.
    static let previewCSS = """
    :root { color-scheme: light dark; }
    body { margin: 0; padding: 32px 40px 96px; font-family: -apple-system, BlinkMacSystemFont, "Helvetica Neue", sans-serif;
           font-size: var(--font-size); line-height: 1.6; color: #1f2328; background: #ffffff; }
    .markdown-body { max-width: var(--max-width); margin: 0 auto; }
    .markdown-body > :first-child { margin-top: 0; }
    h1, h2, h3, h4, h5, h6 { font-weight: 600; line-height: 1.25; margin: 1.5em 0 0.6em; }
    h1 { font-size: 2em; padding-bottom: .3em; border-bottom: 1px solid #d1d9e0; }
    h2 { font-size: 1.5em; padding-bottom: .3em; border-bottom: 1px solid #d1d9e0; }
    h3 { font-size: 1.25em; } h4 { font-size: 1em; } h5, h6 { font-size: .9em; }
    p, ul, ol, dl, blockquote, table, pre, figure { margin: 0 0 1em; }
    li + li { margin-top: .25em; }
    a { color: #0969da; text-decoration: none; } a:hover { text-decoration: underline; }
    code { font-family: "SF Mono", Menlo, monospace; font-size: .86em; background: rgba(175,184,193,.2);
           padding: .15em .35em; border-radius: 6px; }
    pre { background: #f6f8fa; padding: 14px 16px; border-radius: 8px; overflow-x: auto; line-height: 1.45; }
    pre code { background: none; padding: 0; font-size: .86em; }
    div.sourceCode { margin: 0 0 1em; } div.sourceCode pre { margin: 0; }
    pre > code.sourceCode > span > a:first-child { display: none; }
    blockquote { margin-left: 0; padding: 0 1em; color: #59636e; border-left: 4px solid #d1d9e0; }
    table { border-collapse: collapse; display: block; overflow-x: auto; }
    th, td { border: 1px solid #d1d9e0; padding: 6px 13px; } th { background: #f6f8fa; font-weight: 600; }
    img { max-width: 100%; border-radius: 6px; }
    figure { text-align: center; } figcaption { color: #59636e; font-size: .9em; margin-top: .4em; }
    hr { border: none; height: 1px; background: #d1d9e0; margin: 2em 0; }
    mark { background: #fff8c5; padding: 0 .15em; border-radius: 3px; }
    ul.task-list { list-style: none; padding-left: 1.2em; }
    ul.task-list input[type="checkbox"] { margin: 0 .5em 0 0; vertical-align: -.1em; }
    section.footnotes { font-size: .9em; color: #59636e; border-top: 1px solid #d1d9e0; margin-top: 2em; padding-top: 1em; }
    .error { color: #cf222e; white-space: pre-wrap; }
    code span.kw, code span.cf, code span.im, code span.pp { color: #cf222e; }
    code span.dt, code span.va { color: #953800; }
    code span.dv, code span.bn, code span.fl, code span.cn, code span.bu, code span.at { color: #0550ae; }
    code span.st, code span.ch, code span.ss, code span.vs, code span.sc { color: #0a3069; }
    code span.co, code span.do, code span.cv, code span.an, code span.in { color: #6e7781; font-style: italic; }
    code span.fu { color: #8250df; }
    code span.al, code span.er { color: #cf222e; font-weight: bold; }
    code span.wa { color: #9a6700; }
    @media (prefers-color-scheme: dark) {
      body { color: #e6edf3; background: #0d1117; }
      h1, h2 { border-color: #3d444d; }
      a { color: #4493f8; }
      code { background: rgba(101,108,118,.2); }
      pre { background: #151b23; }
      blockquote { color: #9198a1; border-color: #3d444d; }
      th, td { border-color: #3d444d; } th { background: #151b23; }
      hr { background: #3d444d; }
      mark { background: rgba(187,128,9,.35); color: inherit; }
      section.footnotes, figcaption { color: #9198a1; border-color: #3d444d; }
      code span.kw, code span.cf, code span.im, code span.pp { color: #ff7b72; }
      code span.dt, code span.va { color: #ffa657; }
      code span.dv, code span.bn, code span.fl, code span.cn, code span.bu, code span.at { color: #79c0ff; }
      code span.st, code span.ch, code span.ss, code span.vs, code span.sc { color: #a5d6ff; }
      code span.co, code span.do, code span.cv, code span.an, code span.in { color: #8b949e; }
      code span.fu { color: #d2a8ff; }
      .error { color: #ff7b72; }
    }
    """
}

// MARK: - Visualizzatore: anteprima (WKWebView)

@MainActor
final class PreviewCoordinator: NSObject, WKNavigationDelegate {
    weak var webView: WKWebView?
    private var lastKey: String? = nil
    private var pending: Task<Void, Never>? = nil
    private var generation = 0
    private var savedScroll: Double = 0
    private let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("markdown-in-pdf-preview-" + UUID().uuidString, isDirectory: true)

    /// `revision` cambia quando si modifica un template: l'anteprima si ricrea.
    func update(text: String, fileURL: URL?, fontSize: Int, maxWidth: Int, theme: String, revision: Int, css: String? = nil) {
        let key = "\(fileURL?.path ?? "")|\(fontSize)|\(maxWidth)|\(theme)|\(revision)|\(css ?? "")|\(text)"
        if key == lastKey { return }
        let first = lastKey == nil
        lastKey = key
        pending?.cancel()
        pending = Task { @MainActor [weak self] in
            if !first {
                try? await Task.sleep(nanoseconds: 300_000_000)   // aspetta che finisci di scrivere
            }
            if Task.isCancelled { return }
            self?.render(text: text, fileURL: fileURL, fontSize: fontSize, maxWidth: maxWidth, theme: theme, css: css)
        }
    }

    private func render(text: String, fileURL: URL?, fontSize: Int, maxWidth: Int, theme: String, css: String?) {
        generation += 1
        let current = generation
        let folder = self.folder
        Task.detached(priority: .userInitiated) { [weak self] in
            let html = PreviewRenderer.html(for: text, fileURL: fileURL, fontSize: fontSize, maxWidth: maxWidth,
                                            theme: theme, css: css)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let page = folder.appendingPathComponent("anteprima-\(current).html")
            try? html.write(to: page, atomically: true, encoding: .utf8)
            await self?.show(page: page, generation: current)
        }
    }

    private func show(page: URL, generation current: Int) async {
        guard current == generation, let web = webView else { return }
        if let y = try? await web.evaluateJavaScript("window.scrollY") as? Double {
            savedScroll = y
        }
        guard current == generation else { return }
        web.loadFileURL(page, allowingReadAccessTo: URL(fileURLWithPath: "/"))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if savedScroll > 0 {
            webView.evaluateJavaScript("window.scrollTo(0, \(savedScroll))", completionHandler: nil)
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url else {
            return .allow
        }
        if url.isFileURL && ["md", "markdown"].contains(url.pathExtension.lowercased()) {
            NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { _, _, _ in }
            return .cancel
        }
        if let scheme = url.scheme, ["http", "https", "mailto"].contains(scheme) {
            NSWorkspace.shared.open(url)
            return .cancel
        }
        if url.isFileURL && url.fragment == nil {
            NSWorkspace.shared.open(url)
            return .cancel
        }
        return .allow
    }
}

struct MarkdownPreview: NSViewRepresentable {
    let text: String
    let fileURL: URL?
    let fontSize: Int
    let maxWidth: Int
    let theme: String
    let revision: Int
    /// CSS al posto di quello del tema: lo usa l'editor grafico dei template.
    var css: String? = nil

    func makeCoordinator() -> PreviewCoordinator {
        PreviewCoordinator()
    }

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        webView.navigationDelegate = context.coordinator
        context.coordinator.webView = webView
        context.coordinator.update(text: text, fileURL: fileURL, fontSize: fontSize, maxWidth: maxWidth,
                                   theme: theme, revision: revision, css: css)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.update(text: text, fileURL: fileURL, fontSize: fontSize, maxWidth: maxWidth,
                                   theme: theme, revision: revision, css: css)
    }
}

// MARK: - Visualizzatore: finestra del documento

struct MarkdownDocumentView: View {
    @Binding var document: MarkdownDocument
    let fileURL: URL?

    @AppStorage(Keys.viewerMode) private var mode = "preview"
    @AppStorage(Keys.previewFontSize) private var previewFontSize = 16
    @AppStorage(Keys.previewWidth) private var previewWidth = 860
    @AppStorage(Keys.previewColumnWidth) private var columnWidth = 860
    @AppStorage(Keys.editorFontSize) private var editorFontSize = 14
    @AppStorage(Keys.previewTheme) private var previewTheme = "github"
    @ObservedObject private var templateStore = TemplateStore.shared

    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    /// Un documento nuovo, mai salvato, si apre sempre con il testo visibile.
    private var shownMode: String {
        (fileURL == nil && mode == "preview") ? "split" : mode
    }

    var body: some View {
        content
            .frame(minWidth: 520, minHeight: 420)
            .background(TabGroupJoiner(role: .document))
            .toolbar {
                ToolbarItem(placement: .navigation) {
                    Button {
                        goHome()
                    } label: {
                        Label("Home", systemImage: "house")
                    }
                    .help("Torna alla Home: apri altri file o converti in PDF")
                }
                ToolbarItem(placement: .principal) {
                    Picker("Vista", selection: $mode) {
                        Label("Lettura", systemImage: "doc.richtext").tag("preview")
                        Label("Testo e anteprima", systemImage: "rectangle.split.2x1").tag("split")
                        Label("Solo testo", systemImage: "chevron.left.forwardslash.chevron.right").tag("source")
                    }
                    .pickerStyle(.segmented)
                    .help("Lettura · Testo e anteprima affiancati · Solo testo")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        toggleFullWidth()
                    } label: {
                        Label(previewWidth == 0 ? "Testo in colonna" : "Testo a tutta larghezza",
                              systemImage: previewWidth == 0 ? "arrow.right.and.line.vertical.and.arrow.left"
                                                             : "arrow.left.and.right")
                    }
                    .keyboardShortcut("l", modifiers: [.command, .option])
                    .help(previewWidth == 0 ? "Riporta il testo in una colonna (⌥⌘L)" : "Allarga il testo a tutta la finestra (⌥⌘L)")
                    .disabled(shownMode == "source")
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Picker("Stile dell'anteprima", selection: $previewTheme) {
                            templateChoices(templateStore.templates)
                        }
                        .pickerStyle(.inline)
                        Divider()
                        if let current = CustomTemplate.load(id: previewTheme) {
                            Button("Editor grafico di «\(current.name)»…") {
                                TemplateEditorModel.shared.open(current)
                                openWindow(id: "template-editor")
                            }
                        }
                        Button("Crea o modifica un template…") {
                            UserDefaults.standard.set("templates", forKey: Keys.settingsTab)
                            openSettings()
                        }
                    } label: {
                        Label("Stile", systemImage: "paintpalette")
                    }
                    .help("Cambia lo stile dell'anteprima")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        exportPDF()
                    } label: {
                        Label("Esporta PDF", systemImage: "arrow.down.doc")
                    }
                    .help(fileURL == nil ? "Salva prima il file (⌘S)" : "Crea il PDF con le impostazioni attuali")
                    .disabled(fileURL == nil)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch shownMode {
        case "source":
            editor
        case "split":
            HSplitView {
                editor
                    .frame(minWidth: 240, maxWidth: .infinity, maxHeight: .infinity)
                preview
                    .frame(minWidth: 240, maxWidth: .infinity, maxHeight: .infinity)
            }
        default:
            preview
        }
    }

    private var editor: some View {
        TextEditor(text: $document.text)
            .font(.system(size: CGFloat(editorFontSize), design: .monospaced))
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(nsColor: .textBackgroundColor))
    }

    private var preview: some View {
        MarkdownPreview(text: document.text, fileURL: fileURL, fontSize: previewFontSize,
                        maxWidth: previewWidth, theme: previewTheme, revision: templateStore.revision)
    }

    /// Passa dal testo in colonna al testo largo quanto la finestra, e viceversa.
    private func toggleFullWidth() {
        if previewWidth == 0 {
            previewWidth = columnWidth > 0 ? columnWidth : 860
        } else {
            columnWidth = previewWidth
            previewWidth = 0
        }
    }

    private func goHome() {
        if let home = AppModel.shared.homeWindow,
           home.isVisible || (home.tabGroup?.windows.contains(home) ?? false) {
            home.tabGroup?.selectedWindow = home
            home.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }
    }

    private func exportPDF() {
        guard let url = fileURL else { return }
        AppModel.shared.export(text: document.text, source: url)
    }
}

// MARK: - Editor grafico dei template

extension NSColor {
    /// Colore da una stringa come "#143d59"; nil se la stringa non è un colore.
    static func fromHex(_ hex: String) -> NSColor? {
        var digits = hex.trimmingCharacters(in: .whitespaces)
        if digits.hasPrefix("#") { digits.removeFirst() }
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        return NSColor(srgbRed: CGFloat((value >> 16) & 0xff) / 255,
                       green: CGFloat((value >> 8) & 0xff) / 255,
                       blue: CGFloat(value & 0xff) / 255,
                       alpha: 1)
    }

    var hexString: String {
        guard let c = usingColorSpace(.sRGB) else { return "#000000" }
        func byte(_ v: CGFloat) -> Int { max(0, min(255, Int((v * 255).rounded()))) }
        return String(format: "#%02x%02x%02x", byte(c.redComponent), byte(c.greenComponent), byte(c.blueComponent))
    }
}

/// Valori dell'editor grafico. Una stringa vuota vuol dire "come il tema di partenza".
@MainActor
final class TemplateEditorModel: ObservableObject {
    static let shared = TemplateEditorModel()

    @Published private(set) var template: CustomTemplate? = nil
    @Published var font = ""
    @Published var headingFont = ""
    @Published var codeFont = ""
    @Published var textColor = ""
    @Published var headingColor = ""
    @Published var linkColor = ""
    @Published var codeBackground = ""
    @Published var tableHeaderBackground = ""
    @Published private(set) var isTestingPDF = false
    @Published private(set) var savedValues: [String: String] = [:]
    /// preview.css senza la parte scritta dall'editor.
    private var basePreviewCSS = ""

    static let fontFamilies: [String] = NSFontManager.shared.availableFontFamilies
        .sorted { $0.localizedStandardCompare($1) == .orderedAscending }

    static let colorKeys = ["textColor", "headingColor", "linkColor", "codeBackground", "tableHeaderBackground"]

    var values: [String: String] {
        ["font": font, "headingFont": headingFont, "codeFont": codeFont,
         "textColor": textColor, "headingColor": headingColor, "linkColor": linkColor,
         "codeBackground": codeBackground, "tableHeaderBackground": tableHeaderBackground]
    }

    var hasChanges: Bool { template != nil && values != savedValues }

    /// CSS completo per l'anteprima dell'editor, con le modifiche non ancora salvate.
    var previewCSS: String {
        basePreviewCSS + "\n" + Self.cssBlock(values, forPDF: false)
    }

    func open(_ template: CustomTemplate) {
        self.template = template
        var loaded: [String: String] = [:]
        if let data = try? Data(contentsOf: template.infoURL),
           let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            for key in values.keys { loaded[key] = (json[key] as? String) ?? "" }
        }
        // Il carattere uguale a quello del tema di partenza vale "come il tema".
        if loaded["font"] == builtInTheme(template.basedOn).font { loaded["font"] = "" }
        for key in Self.colorKeys where NSColor.fromHex(loaded[key] ?? "") == nil { loaded[key] = "" }
        apply(loaded)
        savedValues = values
        let text = (try? String(contentsOf: template.previewCSSURL, encoding: .utf8)) ?? ""
        basePreviewCSS = Self.replacingBlock(in: text, with: "")
    }

    func revert() {
        apply(savedValues)
    }

    private func apply(_ v: [String: String]) {
        font = v["font"] ?? ""
        headingFont = v["headingFont"] ?? ""
        codeFont = v["codeFont"] ?? ""
        textColor = v["textColor"] ?? ""
        headingColor = v["headingColor"] ?? ""
        linkColor = v["linkColor"] ?? ""
        codeBackground = v["codeBackground"] ?? ""
        tableHeaderBackground = v["tableHeaderBackground"] ?? ""
    }

    @discardableResult
    func save() -> Bool {
        guard let template else { return false }
        let v = values
        do {
            var info = v
            info["font"] = v["font"]?.isEmpty == false ? v["font"] : builtInTheme(template.basedOn).font
            try TemplateStore.updateInfo(info, in: template.folder)
            let preview = (try? String(contentsOf: template.previewCSSURL, encoding: .utf8)) ?? ""
            try Self.replacingBlock(in: preview, with: Self.cssBlock(v, forPDF: false))
                .write(to: template.previewCSSURL, atomically: true, encoding: .utf8)
            let pdf = (try? String(contentsOf: template.pdfStyleURL, encoding: .utf8)) ?? ""
            let pdfBlock = template.isCollab ? Self.cssBlock(v, forPDF: true) : Self.typstBlock(v)
            try Self.replacingBlock(in: pdf, with: pdfBlock)
                .write(to: template.pdfStyleURL, atomically: true, encoding: .utf8)
        } catch {
            TemplateStore.showError("Impossibile salvare il template.", detail: error.localizedDescription)
            return false
        }
        savedValues = v
        TemplateStore.shared.reload()
        if let updated = CustomTemplate.load(folder: template.folder) { self.template = updated }
        return true
    }

    /// Salva e converte un documento di prova con questo template, poi apre il PDF.
    func testPDF() {
        guard let template, !isTestingPDF else { return }
        if hasChanges && !save() { return }
        isTestingPDF = true
        let text = Self.sampleText
        let id = template.id
        Task { @MainActor in
            let outcome = await Task.detached(priority: .userInitiated) { () -> (URL?, String, String) in
                let fm = FileManager.default
                let folder = fm.temporaryDirectory.appendingPathComponent("markdown-in-pdf-prova-" + UUID().uuidString, isDirectory: true)
                try? fm.createDirectory(at: folder, withIntermediateDirectories: true)
                let input = folder.appendingPathComponent("Prova del template.md")
                try? text.write(to: input, atomically: true, encoding: .utf8)
                var options = ConversionOptions.current()
                options.theme = id
                switch Converter.convert(input, to: folder.appendingPathComponent("Prova del template.pdf"), options: options) {
                case .success(let result): return (result.output, "", result.log)
                case .failure(let error): return (nil, error.message, error.log)
                }
            }.value
            self.isTestingPDF = false
            if let pdf = outcome.0 {
                NSWorkspace.shared.open(pdf)
            } else {
                TemplateStore.showError(outcome.1, detail: outcome.2)
            }
        }
    }

    // MARK: Testo generato

    static let blockStartTag = "Editor grafico: inizio"
    static let blockEndTag = "Editor grafico: fine"

    /// Toglie la parte scritta dall'editor (se c'è) e mette in fondo quella nuova.
    static func replacingBlock(in text: String, with block: String) -> String {
        var base = text
        if let start = base.range(of: blockStartTag),
           let end = base.range(of: blockEndTag, range: start.upperBound..<base.endIndex) {
            let lineStart = base[..<start.lowerBound].lastIndex(of: "\n").map { base.index(after: $0) } ?? base.startIndex
            let lineEnd = base[end.upperBound...].firstIndex(of: "\n").map { base.index(after: $0) } ?? base.endIndex
            base.removeSubrange(lineStart..<lineEnd)
        }
        while base.hasSuffix("\n\n") { base.removeLast() }
        if block.isEmpty { return base }
        if !base.isEmpty && !base.hasSuffix("\n") { base += "\n" }
        return base + "\n" + block + "\n"
    }

    private static func cssFont(_ name: String, fallback: String) -> String {
        let escaped = name.replacingOccurrences(of: "\\", with: "").replacingOccurrences(of: "\"", with: "")
        return "\"\(escaped)\", \(fallback)"
    }

    private static func color(_ v: [String: String], _ key: String) -> String? {
        guard let value = v[key], let parsed = NSColor.fromHex(value) else { return nil }
        return parsed.hexString
    }

    /// CSS dell'editor. Per l'anteprima i colori valgono solo con l'aspetto chiaro;
    /// per il PDF di un template COLLAB valgono sempre e hanno la precedenza sul foglio di stile del lab.
    static func cssBlock(_ v: [String: String], forPDF: Bool) -> String {
        let important = forPDF ? " !important" : ""
        let headings = forPDF ? "main h1, main h2, main h3, main h4, main h5, main h6, .cover h1" : "h1, h2, h3, h4, h5, h6"
        let tableHeader = forPDF ? "thead th, th" : "th"
        var fonts: [String] = []
        if let f = v["font"], !f.isEmpty { fonts.append("body { font-family: \(cssFont(f, fallback: "sans-serif"))\(important); }") }
        if let f = v["headingFont"], !f.isEmpty { fonts.append("\(headings) { font-family: \(cssFont(f, fallback: "sans-serif"))\(important); }") }
        if let f = v["codeFont"], !f.isEmpty { fonts.append("code, pre, kbd { font-family: \(cssFont(f, fallback: "monospace"))\(important); }") }
        var colors: [String] = []
        if let c = color(v, "textColor") { colors.append("body { color: \(c)\(important); }") }
        if let c = color(v, "headingColor") { colors.append("\(headings) { color: \(c)\(important); }") }
        if let c = color(v, "linkColor") { colors.append("a { color: \(c)\(important); }") }
        if let c = color(v, "codeBackground") { colors.append("pre, code { background: \(c)\(important); }") }
        if let c = color(v, "tableHeaderBackground") { colors.append("\(tableHeader) { background: \(c)\(important); }") }
        if fonts.isEmpty && colors.isEmpty { return "" }
        var lines = ["/* ===== \(blockStartTag) (questa parte la riscrive l'editor grafico) ===== */"]
        lines += fonts
        if !colors.isEmpty {
            if forPDF {
                lines += colors
            } else {
                lines.append("@media (prefers-color-scheme: light) {")
                lines += colors.map { "  " + $0 }
                lines.append("}")
            }
        }
        lines.append("/* ===== \(blockEndTag) ===== */")
        return lines.joined(separator: "\n")
    }

    /// Regole Typst dell'editor (il carattere del testo va invece in template.json).
    static func typstBlock(_ v: [String: String]) -> String {
        var rules: [String] = []
        if let f = v["headingFont"], !f.isEmpty { rules.append("#show heading: set text(font: \(Converter.typstString(f)))") }
        if let f = v["codeFont"], !f.isEmpty { rules.append("#show raw: set text(font: \(Converter.typstString(f)))") }
        if let c = color(v, "textColor") { rules.append("#set text(fill: rgb(\"\(c)\"))") }
        if let c = color(v, "headingColor") { rules.append("#show heading: set text(fill: rgb(\"\(c)\"))") }
        if let c = color(v, "linkColor") { rules.append("#show link: set text(fill: rgb(\"\(c)\"))") }
        if let c = color(v, "codeBackground") { rules.append("#show raw.where(block: true): set block(fill: rgb(\"\(c)\"))") }
        if let c = color(v, "tableHeaderBackground") { rules.append("#set table(fill: (x, y) => if y == 0 { rgb(\"\(c)\") })") }
        if rules.isEmpty { return "" }
        return (["// ===== \(blockStartTag) (questa parte la riscrive l'editor grafico) ====="]
                + rules + ["// ===== \(blockEndTag) ====="]).joined(separator: "\n")
    }

    static let sampleText = """
    # Titolo del documento

    Un paragrafo di testo normale, con parole in **grassetto**, in *corsivo*, un `codice nel testo` \
    e un [link a una pagina](https://github.com/micheleDeca/markdown-in-pdf).

    ## Sezione

    > Una citazione: serve a vedere il colore della barra e dello sfondo.

    1. Primo punto di un elenco numerato
    2. Secondo punto, con un elenco dentro:
       - prima voce
       - seconda voce

    ### Codice

    ```python
    def saluta(nome):
        # Un commento
        return f"Ciao, {nome}!"
    ```

    ### Tabella

    | Colonna | Valore |
    |---|---|
    | Prima riga | 1 |
    | Seconda riga | 2 |
    """
}

struct TemplateEditorView: View {
    @ObservedObject private var model = TemplateEditorModel.shared
    @ObservedObject private var store = TemplateStore.shared

    var body: some View {
        if let template = model.template {
            HSplitView {
                controls(template)
                    .frame(minWidth: 330, idealWidth: 370, maxWidth: 440, maxHeight: .infinity)
                MarkdownPreview(text: TemplateEditorModel.sampleText, fileURL: nil, fontSize: 15, maxWidth: 0,
                                theme: template.id, revision: store.revision, css: model.previewCSS)
                    .frame(minWidth: 420, maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(minWidth: 820, minHeight: 560)
            .navigationTitle("Editor del template: \(template.name)")
        } else {
            VStack(spacing: 8) {
                Image(systemName: "paintbrush")
                    .font(.system(size: 36))
                    .foregroundStyle(.secondary)
                Text("Nessun template aperto")
                    .font(.headline)
                Text("Apri l'editor da Impostazioni → Template → Modifica → Editor grafico.")
                    .foregroundStyle(.secondary)
            }
            .frame(minWidth: 520, minHeight: 320)
        }
    }

    private func controls(_ template: CustomTemplate) -> some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    Picker("Template", selection: Binding(
                        get: { template.id },
                        set: { id in
                            if let other = store.templates.first(where: { $0.id == id }) { model.open(other) }
                        })) {
                        ForEach(store.templates) { item in
                            Text(item.name).tag(item.id)
                        }
                    }
                } footer: {
                    Text("Basato su \(template.baseName). Quello che non cambi qui resta come nel tema di partenza.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Caratteri") {
                    fontPicker("Testo", selection: $model.font)
                    fontPicker("Titoli", selection: $model.headingFont)
                    fontPicker("Codice", selection: $model.codeFont)
                }
                Section {
                    colorRow("Testo", value: $model.textColor, start: "#1f2328")
                    colorRow("Titoli", value: $model.headingColor, start: "#143d59")
                    colorRow("Link", value: $model.linkColor, start: "#0969da")
                    colorRow("Sfondo del codice", value: $model.codeBackground, start: "#f6f8fa")
                    colorRow("Intestazione delle tabelle", value: $model.tableHeaderBackground, start: "#eef1f6")
                } header: {
                    Text("Colori")
                } footer: {
                    Text("Valgono nel PDF e nell'anteprima con l'aspetto chiaro; con l'aspetto scuro l'anteprima tiene i colori del tema.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section {
                    Menu("Modifica i file a mano") {
                        Button("Stile dell'anteprima (preview.css)") { store.edit(template.previewCSSURL) }
                        Button("Stile del PDF (\(template.pdfStyleURL.lastPathComponent))") { store.edit(template.pdfStyleURL) }
                        Divider()
                        Button("Mostra nel Finder") { store.reveal(template) }
                    }
                } footer: {
                    Text("L'editor scrive le sue regole in fondo ai file, tra due righe di commento \"Editor grafico\": il resto dei file non lo tocca.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            Divider()
            HStack {
                Button {
                    model.testPDF()
                } label: {
                    Label(model.isTestingPDF ? "Creo il PDF…" : "Prova il PDF", systemImage: "doc.richtext")
                }
                .disabled(model.isTestingPDF)
                .help("Salva e crea un PDF di prova con questo template")
                Spacer()
                Button("Annulla modifiche") { model.revert() }
                    .disabled(!model.hasChanges)
                Button("Salva") { model.save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!model.hasChanges)
            }
            .padding(12)
        }
    }

    private func fontPicker(_ title: String, selection: Binding<String>) -> some View {
        Picker(title, selection: selection) {
            Text("Come il tema").tag("")
            Divider()
            if !selection.wrappedValue.isEmpty && !TemplateEditorModel.fontFamilies.contains(selection.wrappedValue) {
                Text(selection.wrappedValue).tag(selection.wrappedValue)
            }
            ForEach(TemplateEditorModel.fontFamilies, id: \.self) { family in
                Text(family).tag(family)
            }
        }
    }

    private func colorRow(_ title: String, value: Binding<String>, start: String) -> some View {
        HStack {
            Toggle(title, isOn: Binding(
                get: { !value.wrappedValue.isEmpty },
                set: { value.wrappedValue = $0 ? start : "" }))
            Spacer()
            ColorPicker(title, selection: Binding(
                get: { Color(nsColor: NSColor.fromHex(value.wrappedValue) ?? NSColor.fromHex(start) ?? .black) },
                set: { value.wrappedValue = NSColor($0).hexString }),
                supportsOpacity: false)
                .labelsHidden()
                .disabled(value.wrappedValue.isEmpty)
        }
    }
}

// MARK: - Impostazioni

struct SettingsView: View {
    @AppStorage(Keys.settingsTab) private var tab = "general"

    var body: some View {
        TabView(selection: $tab) {
            GeneralSettingsView()
                .tabItem { Label("Generale", systemImage: "gearshape") }
                .tag("general")
            DocumentSettingsView()
                .tabItem { Label("Documento", systemImage: "doc.richtext") }
                .tag("document")
            StructureSettingsView()
                .tabItem { Label("Struttura", systemImage: "list.bullet.indent") }
                .tag("structure")
            ObsidianSettingsView()
                .tabItem { Label("Obsidian", systemImage: "link") }
                .tag("obsidian")
            ViewerSettingsView()
                .tabItem { Label("Visualizzatore", systemImage: "eye") }
                .tag("viewer")
            TemplatesSettingsView()
                .tabItem { Label("Template", systemImage: "paintbrush") }
                .tag("templates")
            AdvancedSettingsView()
                .tabItem { Label("Avanzate", systemImage: "wrench.and.screwdriver") }
                .tag("advanced")
            AboutSettingsView()
                .tabItem { Label("Informazioni", systemImage: "info.circle") }
                .tag("about")
        }
        .frame(width: 640, height: 560)
    }
}

struct ViewerSettingsView: View {
    @AppStorage(Keys.viewerMode) private var viewerMode = "preview"
    @AppStorage(Keys.previewFontSize) private var previewFontSize = 16
    @AppStorage(Keys.previewWidth) private var previewWidth = 860
    @AppStorage(Keys.editorFontSize) private var editorFontSize = 14
    @AppStorage(Keys.previewTheme) private var previewTheme = "github"
    @ObservedObject private var templateStore = TemplateStore.shared

    var body: some View {
        Form {
            Section {
                Picker("All'apertura mostra", selection: $viewerMode) {
                    Text("Solo l'anteprima (lettura)").tag("preview")
                    Text("Testo e anteprima affiancati").tag("split")
                    Text("Solo il testo").tag("source")
                }
            } header: {
                Text("Apertura dei file")
            } footer: {
                Text("Ogni file .md si apre in una nuova scheda: dalla Home, con ⌘O, con Apri con, trascinandolo sull'icona nel Dock o con un doppio clic (se l'app è quella predefinita). Le modifiche si salvano da sole.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Anteprima") {
                Picker("Stile", selection: $previewTheme) {
                    templateChoices(templateStore.templates)
                }
                Stepper("Dimensione del testo: \(previewFontSize) px", value: $previewFontSize, in: 12...24)
                Picker("Larghezza del testo", selection: $previewWidth) {
                    Text("Stretta").tag(700)
                    Text("Media").tag(860)
                    Text("Ampia").tag(1100)
                    Text("Tutta la finestra").tag(0)
                }
            }
            Section("Editor") {
                Stepper("Dimensione del testo: \(editorFontSize) pt", value: $editorFontSize, in: 10...24)
            }
        }
        .formStyle(.grouped)
    }
}

struct TemplatesSettingsView: View {
    @ObservedObject private var store = TemplateStore.shared
    @AppStorage(Keys.theme) private var themeID = "classico"
    @AppStorage(Keys.previewTheme) private var previewTheme = "github"
    @Environment(\.openWindow) private var openWindow

    private func openEditor(_ template: CustomTemplate) {
        TemplateEditorModel.shared.open(template)
        openWindow(id: "template-editor")
    }

    var body: some View {
        Form {
            Section {
                if store.templates.isEmpty {
                    Text("Non hai ancora template tuoi: duplica uno di quelli inclusi, qui sotto.")
                        .foregroundStyle(.secondary)
                }
                ForEach(store.templates) { template in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(template.name)
                            Text(detail(for: template))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Menu("Modifica") {
                            Button("Editor grafico…") { openEditor(template) }
                            Divider()
                            Button("Stile dell'anteprima (preview.css)") { store.edit(template.previewCSSURL) }
                            Button("Stile del PDF (\(template.pdfStyleURL.lastPathComponent))") { store.edit(template.pdfStyleURL) }
                            Button("Nome e carattere (template.json)") { store.edit(template.infoURL) }
                            Divider()
                            Button("Mostra nel Finder") { store.reveal(template) }
                            Button("Rinomina…") { store.rename(template) }
                            Button("Duplica…") {
                                if let copy = store.duplicate(template.id) { openEditor(copy) }
                            }
                            Divider()
                            Button("Elimina…", role: .destructive) { store.delete(template) }
                        }
                        .fixedSize()
                    }
                }
            } header: {
                Text("I tuoi template")
            } footer: {
                Text("Ogni template ha uno stile per l'anteprima e uno per il PDF. Caratteri e colori si cambiano con l'editor grafico; per tutto il resto modifica i file nel tuo editor e salva: tornando nell'app l'anteprima si aggiorna, e il PDF usa sempre l'ultima versione salvata.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section {
                ForEach(themes, id: \.id) { item in
                    HStack {
                        Text(item.name)
                        Spacer()
                        Button("Duplica…") {
                            if let copy = store.duplicate(item.id) { openEditor(copy) }
                        }
                    }
                }
            } header: {
                Text("Template inclusi")
            } footer: {
                Text("Quelli inclusi non si modificano: duplicane uno e cambia la copia. La copia si apre nell'editor grafico e diventa subito il tema dei PDF e lo stile dell'anteprima.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section {
                HStack {
                    Button("Apri la cartella dei template") { store.openFolder() }
                    Spacer()
                    Button("Aggiorna l'elenco") { store.reload() }
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { store.reload() }
    }

    private func detail(for template: CustomTemplate) -> String {
        var parts = ["basato su \(template.baseName)"]
        if themeID == template.id { parts.append("tema dei PDF") }
        if previewTheme == template.id { parts.append("stile dell'anteprima") }
        return parts.joined(separator: " · ")
    }
}

struct AboutSettingsView: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    private var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
    }

    var body: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 112, height: 112)
            Text("Markdown in PDF")
                .font(.largeTitle)
                .fontWeight(.semibold)
            Text("Versione \(version) (\(build))")
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            Divider()
                .frame(width: 280)
                .padding(.vertical, 6)
            Text("Creata da")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(authorName)
                .font(.title3)
                .fontWeight(.medium)
            if let url = URL(string: repositoryURL) {
                Link("github.com/micheleDeca/markdown-in-pdf", destination: url)
                    .padding(.top, 4)
            }
            Spacer()
            Text("Anteprima e conversione con Pandoc e Typst · Tema COLLAB con md2pdf.py")
                .font(.caption)
                .foregroundStyle(.tertiary)
            Text("© 2026 \(authorName)")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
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
    @ObservedObject private var templateStore = TemplateStore.shared

    private var isCollab: Bool { themeIsCollab(themeID) }

    var body: some View {
        Form {
            Section {
                Picker("Tema", selection: $themeID) {
                    templateChoices(templateStore.templates)
                }
                Picker("Lingua del documento", selection: $language) {
                    Text("Italiano").tag("it")
                    Text("English").tag("en")
                }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if isCollab {
                        Text("Il tema COLLAB ha impaginazione e caratteri propri: le opzioni qui sotto non si applicano.")
                    }
                    Text("Per un tema tuo, o per cambiare colori e stili di uno esistente: scheda Template.")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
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

    private var isCollab: Bool { themeIsCollab(themeID) }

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

    // I file .md aperti dal Finder vanno al visualizzatore (DocumentGroup).
    // All'avvio non serve un documento vuoto: si apre la finestra del convertitore.
    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    // Tornando nell'app dopo aver modificato un template in un editor, l'anteprima si aggiorna.
    func applicationDidBecomeActive(_ notification: Notification) {
        Task { @MainActor in TemplateStore.shared.reload() }
    }
}

@main
struct MarkdownInPDFApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    init() {
        registerDefaults()
    }

    var body: some Scene {
        Window("Home", id: "main") {
            ContentView()
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Converti in PDF…") {
                    Task { @MainActor in AppModel.shared.chooseFiles() }
                }
                .keyboardShortcut("o", modifiers: [.command, .shift])
            }
        }

        DocumentGroup(newDocument: MarkdownDocument()) { file in
            MarkdownDocumentView(document: file.$document, fileURL: file.fileURL)
        }

        Window("Editor del template", id: "template-editor") {
            TemplateEditorView()
        }
        .defaultSize(width: 1100, height: 720)

        Settings {
            SettingsView()
        }
    }
}
