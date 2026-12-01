import AppKit
import WebKit

private enum ConversionError: Error { case missingEntryPoint, invalidResult, timedOut }

@MainActor
private func convert(_ html: String, resources: URL) throws -> String {
    let library = try String(contentsOf: resources.appendingPathComponent("to-markdown.js"), encoding: .utf8)
    let site = try String(contentsOf: resources.appendingPathComponent("clipboard2markdown.js"), encoding: .utf8)
    // Reuse the converter verbatim and replace only the site's paste UI.
    guard let ui = site.range(of: "\n  var insert = function ") else {
        throw ConversionError.missingEntryPoint
    }
    let adapter = String(site[..<ui.lowerBound]) + "\nwindow.convertClipboardHTML = convert;\n})();"
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    for source in [library, adapter] {
        config.userContentController.addUserScript(WKUserScript(
            source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true
        ))
    }
    let web = WKWebView(frame: .zero, configuration: config)
    let htmlShell = """
        <!doctype html><meta charset="utf-8"><meta http-equiv="Content-Security-Policy"
        content="default-src 'none'; base-uri 'none'; form-action 'none'">
        """
    let deadline = Date().addingTimeInterval(10)
    web.loadHTMLString(htmlShell, baseURL: nil)

    // Queue the evaluation only after the local document and its user scripts load.
    while web.isLoading && Date() < deadline {
        _ = RunLoop.current.run(mode: .default, before: min(deadline, Date().addingTimeInterval(0.05)))
    }
    guard Date() < deadline else { throw ConversionError.timedOut }
    var result: Result<Any, Error>?
    web.callAsyncJavaScript("return window.convertClipboardHTML(html);",
                            arguments: ["html": html], in: nil, in: .page) { result = $0 }
    while result == nil && Date() < deadline {
        _ = RunLoop.current.run(mode: .default, before: min(deadline, Date().addingTimeInterval(0.05)))
    }
    guard let result else { throw ConversionError.timedOut }
    guard let markdown = try result.get() as? String else { throw ConversionError.invalidResult }
    return markdown
}

@MainActor
private func run(on board: NSPasteboard, resources: URL) -> String {
    let revision = board.changeCount
    guard let html = board.string(forType: .html), !html.isEmpty else {
        return board.string(forType: .string)?.isEmpty == false
            ? "No hay HTML en lo copiado. El portapapeles no se ha modificado."
            : "No hay HTML para convertir en el portapapeles."
    }
    guard let markdown = try? convert(html, resources: resources), !markdown.isEmpty else {
        return "No se pudo obtener Markdown. El portapapeles no se ha modificado."
    }
    guard board.changeCount == revision else { return "El portapapeles cambió. No se ha sobrescrito." }
    let result = NSPasteboardItem()
    guard result.setString(markdown, forType: .string) else { return "No se pudo preparar el Markdown." }
    board.clearContents()
    return board.writeObjects([result]) ? "Markdown copiado. Pégalo con ⌘V." : "No se pudo escribir en el portapapeles."
}

MainActor.assumeIsolated {
    let arguments = Array(CommandLine.arguments.dropFirst())
    guard let directory = arguments.first else { exit(2) }
    let resources = URL(fileURLWithPath: directory, isDirectory: true).appendingPathComponent("upstream", isDirectory: true)
    switch Array(arguments.dropFirst()) {
    case []:
        print(run(on: .general, resources: resources))
    case ["--html-stdin"]:
        let html = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)
        do {
            let markdown = try convert(html, resources: resources)
            FileHandle.standardOutput.write(Data(markdown.utf8))
        } catch {
            fputs("Conversion failed: \(error)\n", stderr)
            exit(1)
        }
    case let args where args.count == 2 && args[0] == "--test-pasteboard" && args[1] != NSPasteboard.Name.general.rawValue:
        print(run(on: NSPasteboard(name: .init(args[1])), resources: resources))
    default:
        exit(2)
    }
}
