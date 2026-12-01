import AppKit
import Foundation

func styled(_ text: String, bold: Bool, italic: Bool, strike: Bool = false) -> String {
    var result = ""
    let bases: (UInt32, UInt32) = italic ? (bold ? 0x1D63C : 0x1D608, bold ? 0x1D656 : 0x1D622) : (0x1D5D4, 0x1D5EE)
    for character in text {
        let decomposed = String(character).decomposedStringWithCanonicalMapping.unicodeScalars
        if (bold || italic), let first = decomposed.first, decomposed.dropFirst().allSatisfy({ CharacterSet.nonBaseCharacters.contains($0) }) {
            let n = first.value
            let mapped: UInt32?
            switch n {
            case 65...90: mapped = bases.0 + n - 65
            case 97...122: mapped = bases.1 + n - 97
            case 48...57 where bold: mapped = 0x1D7EC + n - 48
            default: mapped = nil
            }
            if let mapped, let scalar = Unicode.Scalar(mapped) {
                result.unicodeScalars.append(scalar)
                result.unicodeScalars.append(contentsOf: decomposed.dropFirst())
            } else { result.append(character) }
        } else { result.append(character) }
        if strike && character.isLetter || strike && character.isNumber { result.append("\u{0336}") }
    }
    return result
}

func inline(_ text: String, bold: Bool = false) -> String {
    guard let parsed = try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) else { return text }
    var out = ""
    var destination: URL?
    var linkLabel = ""
    func finishLink() {
        if let destination, linkLabel != destination.absoluteString { out += " (\(destination.absoluteString))" }
        linkLabel = ""
    }
    for run in parsed.runs {
        if destination != run.link { finishLink(); destination = run.link }
        let s = String(parsed[run.range].characters)
        let intent = run.inlinePresentationIntent ?? []
        out += intent.contains(.code) ? s : styled(s, bold: bold || intent.contains(.stronglyEmphasized), italic: intent.contains(.emphasized), strike: intent.contains(.strikethrough))
        if destination != nil { linkLabel += s }
    }
    finishLink()
    return out
}

func regex(_ pattern: String) -> NSRegularExpression { try! NSRegularExpression(pattern: pattern) }
let heading = regex(#"^ {0,3}#{1,6}[ \t]+(.+?)(?:[ \t]+#+)?[ \t]*$"#)
let bullet = regex(#"^([ \t]*)[-+*][ \t]+(.*)$"#)
let quote = regex(#"^ {0,3}(>+)[ \t]?(.*)$"#)
let fence = regex(#"^ {0,3}(`{3,}|~{3,})(.*)$"#)
let rule = regex(#"^ {0,3}(?:(?:\*[ \t]*){3,}|(?:-[ \t]*){3,}|(?:_[ \t]*){3,})$"#)
let tableDelimiter = regex(#"^[ \t]*:?-{3,}:?[ \t]*$"#)

func captures(_ re: NSRegularExpression, _ line: String) -> [String]? {
    guard let match = re.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else { return nil }
    return (1..<match.numberOfRanges).map { i in Range(match.range(at: i), in: line).map { String(line[$0]) } ?? "" }
}

func cells(_ line: String) -> [String]? {
    var cols = [""]
    var escaped = false
    for c in line.trimmingCharacters(in: .whitespaces) {
        if c == "|", !escaped { cols.append("") }
        else { cols[cols.count - 1].append(c) }
        escaped = c == "\\" && !escaped
    }
    guard cols.count > 1 else { return nil }
    if cols.first == "" { cols.removeFirst() }
    if cols.last == "" { cols.removeLast() }
    return cols.count > 1 ? cols.map { $0.trimmingCharacters(in: .whitespaces) } : nil
}

func convert(_ source: String) -> String {
    let lines = source.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").components(separatedBy: "\n")
    var result: [String] = []
    var paragraph: [String] = []
    var opened: String?
    var i = 0
    func flush() {
        if !paragraph.isEmpty { result.append(inline(paragraph.joined(separator: "\n"))); paragraph.removeAll() }
    }
    while i < lines.count {
        let line = lines[i]
        i += 1
        let marker = captures(fence, line)
        if let open = opened {
            if let marker, marker[0].first == open.first, marker[0].count >= open.count, marker[1].trimmingCharacters(in: .whitespaces).isEmpty { opened = nil }
            else { result.append(line) }
            continue
        }
        if let marker { flush(); opened = marker[0]; continue }
        if i < lines.count, let titles = cells(line), let dividers = cells(lines[i]), titles.count == dividers.count, dividers.allSatisfy({ captures(tableDelimiter, $0) != nil }) {
            flush(); result.append(titles.map { inline($0, bold: true) }.joined(separator: " · "))
            i += 1
            while i < lines.count, let row = cells(lines[i]) {
                result.append(row.map { inline($0) }.joined(separator: " · ")); i += 1
            }
            continue
        }
        if let match = captures(heading, line) { flush(); result.append(inline(match[0], bold: true)) }
        else if captures(rule, line) != nil { flush(); result.append("─────") }
        else if let match = captures(bullet, line) { flush(); result.append(match[0] + "● " + inline(match[1])) }
        else if let match = captures(quote, line) { flush(); result.append("❝ " + inline(match[1])) }
        else if line.trimmingCharacters(in: .whitespaces).isEmpty { flush(); result.append(line) }
        else { paragraph.append(line) }
    }
    flush()
    return result.joined(separator: "\n")
}

func replaceMarkdown(on board: NSPasteboard) -> String {
    let count = board.changeCount
    guard let items = board.pasteboardItems, items.count == 1,
          !items[0].types.contains(.fileURL),
          let original = items[0].string(forType: .string),
          !original.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        return "Copia primero un bloque de Markdown. Portapapeles intacto."
    }
    let rendered = convert(original)
    guard !rendered.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return "Sin texto para convertir. Portapapeles intacto." }
    guard rendered != original else { return "El texto ya está listo. Portapapeles intacto." }
    guard board.changeCount == count else { return "El portapapeles cambió durante la conversión. Inténtalo de nuevo." }
    board.clearContents()
    guard board.setString(rendered, forType: .string) else { return "No se pudo copiar el resultado." }
    return "Texto listo para pegar en LinkedIn."
}

func testPasteboard() {
    let board = NSPasteboard.withUniqueName()
    defer { board.releaseGlobally() }
    board.setString("# Café\n- *Hola*", forType: .string)
    precondition(replaceMarkdown(on: board) == "Texto listo para pegar en LinkedIn.")
    precondition(board.string(forType: .string) == "𝗖𝗮𝗳𝗲́\n● 𝘏𝘰𝘭𝘢")
    let count = board.changeCount
    _ = replaceMarkdown(on: board)
    precondition(board.changeCount == count)
    board.clearContents()
    board.setString("file:///tmp/example.md", forType: .fileURL)
    board.setString("**No tocar**", forType: .string)
    let fileCount = board.changeCount
    _ = replaceMarkdown(on: board)
    precondition(board.changeCount == fileCount)
    precondition(board.string(forType: .fileURL) == "file:///tmp/example.md")
    print("OK")
}

switch CommandLine.arguments.dropFirst().first {
case "--stdin":
    let input = FileHandle.standardInput.readDataToEndOfFile()
    FileHandle.standardOutput.write(Data(convert(String(decoding: input, as: UTF8.self)).utf8))
case "--test-pasteboard": testPasteboard()
case nil: print(replaceMarkdown(on: .general))
default: exit(2)
}
