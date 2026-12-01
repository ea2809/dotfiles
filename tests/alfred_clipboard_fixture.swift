import AppKit
import Foundation

let board = NSPasteboard.withUniqueName()
defer { board.releaseGlobally() }
func run() throws -> String {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: CommandLine.arguments[1])
    task.arguments = ["--test-pasteboard", board.name.rawValue]
    let output = Pipe()
    task.standardOutput = output
    try task.run()
    let value = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    task.waitUntilExit()
    precondition(task.terminationStatus == 0)
    return value
}
let html = NSPasteboardItem()
precondition(html.setString("<h1>Título</h1><p><strong>café</strong></p>", forType: .html))
precondition(html.setString("fallback", forType: .string))
precondition(board.writeObjects([html]))
let converted = try run()
precondition(converted.contains("Markdown copiado"))
precondition(board.string(forType: .html) == nil, "Original HTML must not remain")
precondition(board.string(forType: .string) == "Título\n======\n\n**café**")
let revision = board.changeCount
let noHTML = try run()
precondition(noHTML.contains("No hay HTML") && board.changeCount == revision)
board.clearContents()
precondition(board.setString("<p>&nbsp;</p>", forType: .html))
let emptyRevision = board.changeCount
let empty = try run()
precondition(empty.contains("No se pudo obtener") && board.changeCount == emptyRevision)
print("PASS: HTML replaces clipboard; plain text and empty output do not")
