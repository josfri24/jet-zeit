import SwiftUI
import Capacitor
import WebKit
import UIKit

public struct CapacitorView: UIViewControllerRepresentable {
    public func makeUIViewController(context: Context) -> CAPBridgeViewController {
        JetZeitBridgeViewController()
    }

    public func updateUIViewController(_ vc: CAPBridgeViewController, context: Context) {}
}

/// Jet-Zeit: Bruecke zwischen der HTML-App und iOS.
/// - Teilen/Sichern: navigator.share und Download-Links oeffnen das iOS-Teilen-Fenster
///   (dort "In Dateien sichern", AirDrop, Mail ...).
/// - Drucken: window.print() oeffnet den iOS-Druckdialog (AirPrint / als PDF sichern).
/// Die HTML-Datei selbst bleibt unveraendert.
final class JetZeitBridgeViewController: CAPBridgeViewController, WKScriptMessageHandler {

    // Helligkeit (ab Jet-Zeit V2.22): Jet-Zeit meldet ueber jzBright {level: 0.1} = dimmen, {level: -1} = normal
    private var normalBrightness: CGFloat?   // Helligkeit vor dem Dimmen, nil = nicht gedimmt
    private var dimLevel: CGFloat?

    private static let bridgeScript = """
    (function () {
      if (window.__jzNative) return;
      window.__jzNative = true;
      var post = function (name, msg) { window.webkit.messageHandlers[name].postMessage(msg); };
      function sendBlob(blob, name) {
        return new Promise(function (resolve, reject) {
          var r = new FileReader();
          r.onload = function () {
            post('jzShare', { name: name || 'Jet-Zeit-Datei', type: blob.type || 'application/octet-stream',
                              data: String(r.result).split(',')[1] || '' });
            resolve();
          };
          r.onerror = function () { reject(r.error); };
          r.readAsDataURL(blob);
        });
      }
      var def = function (o, k, v) { try { Object.defineProperty(o, k, { value: v, configurable: true, writable: true }); } catch (e) { o[k] = v; } };
      def(navigator, 'canShare', function (d) { return !!(d && ((d.files && d.files.length) || d.text || d.url)); });
      def(navigator, 'share', function (d) {
        d = d || {};
        if (d.files && d.files.length) {
          return Promise.all(Array.prototype.map.call(d.files, function (f) { return sendBlob(f, f.name); }));
        }
        post('jzShare', { text: [d.title, d.text, d.url].filter(Boolean).join('\\n') });
        return Promise.resolve();
      });
      var origClick = HTMLAnchorElement.prototype.click;
      HTMLAnchorElement.prototype.click = function () {
        var href = this.href || '';
        if (this.hasAttribute('download') && /^(blob:|data:)/.test(href)) {
          var name = this.getAttribute('download');
          fetch(href).then(function (r) { return r.blob(); }).then(function (b) { return sendBlob(b, name); });
          return;
        }
        return origClick.apply(this, arguments);
      };
      def(window, 'print', function () { post('jzPrint', {}); });
      // Vollbild gibt es in der App nicht (sie ist immer Vollbild); der Aufruf liess die App abstuerzen.
      // Ohne diese Funktionen blendet Jet-Zeit den Knopf "Vollbild" selbst aus.
      ['requestFullscreen', 'webkitRequestFullscreen', 'webkitRequestFullScreen'].forEach(function (k) {
        def(Element.prototype, k, undefined);
      });
    })();
    """

    override func capacitorDidLoad() {
        super.capacitorDidLoad()
        guard let controller = webView?.configuration.userContentController else { return }
        controller.addUserScript(WKUserScript(source: Self.bridgeScript,
                                              injectionTime: .atDocumentStart,
                                              forMainFrameOnly: true))
        controller.add(self, name: "jzShare")
        controller.add(self, name: "jzPrint")
        controller.add(self, name: "jzBright")
        NotificationCenter.default.addObserver(self, selector: #selector(leaveApp),
                                               name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(enterApp),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
        // Bildschirm bleibt an, solange die App offen ist (Stempel-Terminal)
        UIApplication.shared.isIdleTimerDisabled = true
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        switch message.name {
        case "jzShare": share(message.body as? [String: Any] ?? [:])
        case "jzPrint": printPage()
        case "jzBright":
            let level = ((message.body as? [String: Any])?["level"] as? NSNumber)?.doubleValue ?? -1
            dimLevel = level >= 0 ? CGFloat(min(level, 1)) : nil
            applyBrightness()
        default: break
        }
    }

    private func share(_ body: [String: Any]) {
        var items: [Any] = []
        if let b64 = body["data"] as? String, let data = Data(base64Encoded: b64) {
            let raw = (body["name"] as? String) ?? "Jet-Zeit-Datei"
            let name = raw.replacingOccurrences(of: "/", with: "-")
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
            do {
                try data.write(to: url, options: .atomic)
                items.append(url)
            } catch {
                return
            }
        } else if let text = body["text"] as? String, !text.isEmpty {
            items.append(text)
        }
        guard !items.isEmpty else { return }
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let pop = sheet.popoverPresentationController {   // iPad: Fenster mittig zeigen
            pop.sourceView = view
            pop.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            pop.permittedArrowDirections = []
        }
        topMost().present(sheet, animated: true)
    }

    private func printPage() {
        guard let webView = webView else { return }
        let info = UIPrintInfo(dictionary: nil)
        info.outputType = .general
        info.jobName = "Jet-Zeit"
        let pc = UIPrintInteractionController.shared
        pc.printInfo = info
        pc.printFormatter = webView.viewPrintFormatter()
        if UIDevice.current.userInterfaceIdiom == .pad {
            pc.present(from: CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1),
                       in: view, animated: true)
        } else {
            pc.present(animated: true)
        }
    }

    private func applyBrightness() {
        if let level = dimLevel {
            if normalBrightness == nil { normalBrightness = UIScreen.main.brightness }
            UIScreen.main.brightness = level
        } else if let normal = normalBrightness {
            UIScreen.main.brightness = normal
            normalBrightness = nil
        }
    }

    // Beim Verlassen der App die normale Helligkeit zurueckgeben, beim Zurueckkommen wieder dimmen
    @objc private func leaveApp() {
        if let normal = normalBrightness {
            UIScreen.main.brightness = normal
            normalBrightness = nil
        }
    }

    @objc private func enterApp() { applyBrightness() }

    private func topMost() -> UIViewController {
        var vc: UIViewController = self
        while let p = vc.presentedViewController { vc = p }
        return vc
    }
}
