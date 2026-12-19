// Renders index.html to an A1 PDF and a PNG with macOS WebKit.
// Run from this folder:  swift export.swift
import AppKit
import WebKit

let here = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let page = here.appendingPathComponent("index.html")
let cssW: CGFloat = 594 / 25.4 * 96   // 594 mm in CSS px
let cssH: CGFloat = 841 / 25.4 * 96   // 841 mm in CSS px

final class Exporter: NSObject, WKNavigationDelegate {
    let web = WKWebView(frame: NSRect(x: 0, y: 0, width: cssW, height: cssH))
    func start() {
        web.navigationDelegate = self
        web.loadFileURL(page, allowingReadAccessTo: here)
    }
    func webView(_ w: WKWebView, didFinish _: WKNavigation!) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.pdf() }
    }
    func pdf() {
        let cfg = WKPDFConfiguration()
        cfg.rect = CGRect(x: 0, y: 0, width: cssW, height: cssH)
        web.createPDF(configuration: cfg) { result in
            guard case .success(let data) = result,
                  let src = CGPDFDocument(CGDataProvider(data: data as CFData)!),
                  let pg = src.page(at: 1) else { print("PDF failed"); exit(1) }
            // Rescale to true A1 in points (1 pt = 1/72 in).
            var box = CGRect(x: 0, y: 0, width: 594 / 25.4 * 72, height: 841 / 25.4 * 72)
            let out = here.appendingPathComponent("BrewClock_FYP2_Poster_A1.pdf") as CFURL
            let ctx = CGContext(out, mediaBox: &box, nil)!
            ctx.beginPDFPage(nil)
            let s = box.width / pg.getBoxRect(.mediaBox).width
            ctx.scaleBy(x: s, y: s)
            ctx.drawPDFPage(pg)
            ctx.endPDFPage(); ctx.closePDF()
            print("wrote BrewClock_FYP2_Poster_A1.pdf")
            self.png()
        }
    }
    func png() {
        let cfg = WKSnapshotConfiguration()
        cfg.rect = CGRect(x: 0, y: 0, width: cssW, height: cssH)
        cfg.snapshotWidth = NSNumber(value: Double(cssW))
        web.takeSnapshot(with: cfg) { img, _ in
            guard let img, let tiff = img.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff),
                  let png = rep.representation(using: .png, properties: [:]) else { print("PNG failed"); exit(1) }
            try! png.write(to: here.appendingPathComponent("BrewClock_FYP2_Poster.png"))
            print("wrote BrewClock_FYP2_Poster.png")
            exit(0)
        }
    }
}

let app = NSApplication.shared
let ex = Exporter()
ex.start()
app.run()
