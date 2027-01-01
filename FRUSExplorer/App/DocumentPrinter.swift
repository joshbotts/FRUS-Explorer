// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

#if os(macOS)

import AppKit
import WebKit

// MARK: - DocumentPrinter

/// The Mac's *File ▸ Print…* (⌘P): prints the document that a reader's page shows, with its highlights in their colors.
///
/// The page's own web view prints it (`WKWebView.printOperation(with:)`), so the paper has the reader's typography. WebKit
/// prints none of the highlights it draws, and a page in the dark in a pale gray, so the kit's `ReaderPrinting` adds a copy of
/// the page for the paper before the panel opens. The copy goes once the panel has closed and the job is over, whether the
/// reader printed, saved a PDF or canceled. The page on the screen isn't touched, and nothing is stored.
///
/// Each reader's page has a printer of its own (`MacDocumentView`), so two windows can each have their panel open. The job is given
/// no name, and then the panel names a PDF by the window's title, the volume and the document's number (`MacDocumentTitle`), which
/// tells two telegrams with one heading apart.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207; the owner's answers 1084 and 1098): from `MacDocumentView.printCurrentDocument()` (M-14), with
///          the highlights in their colors, and always in light mode
@MainActor
final class DocumentPrinter: NSObject {

    /// The page being printed, from the command until its panel has closed.
    private var webView: WKWebView?

    /// This printer, for as long as it prints. AppKit doesn't hold an operation's delegate, and the reader can leave the
    /// document while its panel is open.
    private var whilePrinting: DocumentPrinter?

    /// Opens the print panel over the window that `webView` is in, for the document on its page. Asked again while the panel is
    /// open, it does nothing.
    func printDocument(on webView: WKWebView) {
        guard whilePrinting == nil, webView.window != nil else { return }
        whilePrinting = self
        self.webView = webView
        Task {
            await untilLoaded(webView)
            // The setting is asked for now, since the menu's command can hold an older answer.
            let lines = NSWorkspace.shared.accessibilityDisplayShouldDifferentiateWithoutColor
            do {
                _ = try await webView.callAsyncJavaScript("return await \(ReaderPrinting.script(linesUnderHighlights: lines))",
                                                          arguments: [:], in: nil, contentWorld: .page)
            } catch {
                // The page prints as WebKit prints it, without the highlights.
                #if DEBUG
                print("[DocumentPrinter] the page has no copy to print: \(error)")
                #endif
            }
            guard let window = webView.window else { return finish() }
            operation(for: webView).runModal(for: window, delegate: self,
                                             didRun: #selector(printOperationDidRun(_:success:contextInfo:)), contextInfo: nil)
        }
    }

    /// Waits for a page that has just been opened, for five seconds at most. The reader paints a page's highlights once it has
    /// loaded, and it has loaded once its images are there.
    private func untilLoaded(_ webView: WKWebView) async {
        guard webView.isLoading else { return }
        let end = ContinuousClock.now + .seconds(5)
        while webView.isLoading, ContinuousClock.now < end { try? await Task.sleep(for: .milliseconds(50)) }
        // The end of the load has asked for the highlights, and they go to the page before this does.
        try? await Task.sleep(for: .milliseconds(50))
    }

    /// The operation that prints `webView`'s page, with the print panel and the progress panel.
    ///
    /// **The frame assignment is load-bearing.** `WKWebView.printOperation(with:)` returns an operation whose print view has a
    /// zero frame; run it bare and the sheet prints blank pages. Sizing it to the print info's imageable area is the documented
    /// workaround.
    private func operation(for webView: WKWebView) -> NSPrintOperation {
        let info = NSPrintInfo.shared.copy() as? NSPrintInfo ?? NSPrintInfo()
        info.horizontalPagination = .fit
        info.verticalPagination = .automatic
        let operation = webView.printOperation(with: info)
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        operation.view?.frame = NSRect(origin: .zero, size: info.imageablePageBounds.size)
        return operation
    }

    /// AppKit's word that the operation is over: printed, saved, canceled or failed.
    @objc private nonisolated func printOperationDidRun(_ operation: NSPrintOperation, success: Bool,
                                                        contextInfo: UnsafeMutableRawPointer?) {
        Task { @MainActor in finish() }
    }

    /// Takes the copy off the page, and lets go of the page and of this printer.
    private func finish() {
        webView?.evaluateJavaScript(ReaderPrinting.undoScript, completionHandler: nil)
        webView = nil
        whilePrinting = nil
    }
}

#endif // os(macOS)
