//
//  ErosionRespringView.swift
//  Worse Poster
//
//  Adapted from jailbreakdotparty/Erosion.
//  Original WebView respring method: neonmodder123.
//  Swift implementation in Erosion: skadz108.
//  https://github.com/jailbreakdotparty/Erosion
//
//  This file is distributed under the repository's GPL-3.0 license.
//

import SwiftUI
import WebKit

/// The WebKit resource-exhaustion page used by Erosion to attempt a SpringBoard restart.
/// This is not a supported iOS API and can crash the app or restart the device.
private let erosionRespringDocument = """
<!DOCTYPE html>
<html>
    <body>
        <!-- Original WebView respring method by @neonmodder123. -->
        <iframe id="frame" srcdoc="" sandbox="allow-forms allow-modals allow-orientation-lock allow-pointer-lock allow-popups allow-presentation allow-scripts"></iframe>
        <script>
            const frame = document.getElementById('frame');
            const respringScript = `
                <html>
                <body>
                    <script>
                        const container = document.createElement('div');
                        container.style.cssText = 'perspective: 1px; perspective-origin: 9999999% 9999999%;';
                        document.body.appendChild(container);

                        for (let i = 0; i < 500; i++) {
                            let d = document.createElement('div');
                            d.style.cssText = 'position: absolute; width: 100vw; height: 100vh; backdrop-filter: blur(100px); -webkit-backdrop-filter: blur(100px); transform: translate3d(100000px, 100000px, ' + i + 'px) rotateY(90deg);';
                            container.appendChild(d);
                        }

                        setInterval(() => {
                            navigator.share({ title: 'R', text: 'R'.repeat(100000) }).catch(() => {});
                            let x = new Uint8Array(1024 * 1024 * 10);
                            crypto.getRandomValues(x);
                        }, 0);
                    <\\/script>
                </body>
                </html>
            `;

            frame.srcdoc = respringScript;
        </script>
    </body>
</html>
"""

struct ErosionRespringView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.loadHTMLString(erosionRespringDocument, baseURL: nil)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}
}

/// A deliberate two-step launch so the resource-intensive method cannot start accidentally.
struct ErosionRespringConfirmationView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isRunning = false

    var body: some View {
        NavigationStack {
            Group {
                if isRunning {
                    ErosionRespringView()
                        .ignoresSafeArea()
                } else {
                    VStack(spacing: 18) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 42))
                            .foregroundStyle(.orange)

                        Text("Erosion Respring")
                            .font(.title2.bold())

                        Text("This runs the WebKit method adapted from Erosion. It deliberately creates heavy rendering and memory pressure in an attempt to restart SpringBoard. It can fail, close Worse Poster, crash SpringBoard, or restart the device. There is no guarantee of a clean respring.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)

                        Button(role: .destructive) {
                            isRunning = true
                        } label: {
                            Label("Start Respring", systemImage: "arrow.clockwise")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)

                        Button("Cancel") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(24)
                }
            }
            .navigationTitle(isRunning ? "Respringing…" : "Confirm Respring")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isRunning {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Close") { dismiss() }
                    }
                }
            }
        }
    }
}
