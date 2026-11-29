//
//  SettingsView.swift
//  Pocket Poster
//
//  Created by lemin on 6/1/25.
//

import SwiftUI

struct SettingsView: View {
    // Prefs
    @AppStorage("pbHash") var pbHash: String = "" // PosterBoard hash
    @AppStorage("cpHash") var cpHash: String = "" // CarPlay hash
    @AppStorage("ignoreDurationLimit") var ignoreDurationLimit: Bool = false
    
    @State var checkingForHash: Bool = false
    @State var hashCheckTask: Task<Void, any Error>? = nil
    
    var body: some View {
        List {
            Section {
                VStack {
                    TextField("Enter PosterBoard App Hash", text: $pbHash)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .font(.system(.body, design: .monospaced))
                    if CarPlayManager.supportsCarPlay() {
                        TextField("Enter CarPlayWallpaper App Hash", text: $cpHash)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .font(.system(.body, design: .monospaced))
                    }
                    HStack {
                        Spacer()
                        Button(action: {
                            startWaitForHash()
                        }) {
                            if checkingForHash {
                                ProgressView()
                                    .padding(.trailing, 4)
                                Text("Detecting…")
                            } else {
                                Label("Detect On-Device", systemImage: "viewfinder")
                            }
                        }
                        .foregroundStyle(.green)
                        .disabled(checkingForHash)
                        .buttonStyle(TintedButton(color: .green))
                    }
                }
            } header: {
                Label("App Hash", systemImage: "lock.app.dashed")
            }
            
            Section {
                Toggle(isOn: $ignoreDurationLimit, label: {
                    Label("Disable Video Duration Limit", systemImage: "ruler")
                })
            } header: {
                Label("Preferences", systemImage: "gear")
            }
            
            Section {
                Button(action: {
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    UserDefaults.standard.set(false, forKey: "finishedTutorial")
                }) {
                    Label("Replay Tutorial", systemImage: "questionmark.circle")
                }
                .buttonStyle(TintedButton(color: .blue))

                Button(action: {
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    do {
                        try PosterBoardManager.clearCache()
                        Haptic.shared.notify(.success)
                        UIApplication.shared.alert(title: NSLocalizedString("App Cache Successfully Cleared!", comment: ""), body: "")
                    } catch {
                        Haptic.shared.notify(.error)
                        UIApplication.shared.alert(body: error.localizedDescription)
                    }
                }) {
                    Label("Clear App Cache", systemImage: "trash.circle")
                }
                .foregroundStyle(.red)
                .buttonStyle(TintedButton(color: .red))

                Button(action: {
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    UserDefaults.standard.set(nil, forKey: "ActiveCarPlayWallpapers")
                    try? FileManager.default.removeItem(at: CarPlayManager.getCarPlayPhotosURL())
                    Haptic.shared.notify(.success)
                    UIApplication.shared.alert(title: NSLocalizedString("CarPlay Applied Wallpapers Successfully Cleared!", comment: ""), body: "")
                }) {
                    Label("Reset CarPlay Applied Wallpapers", systemImage: "trash.circle")
                }
                .foregroundStyle(.red)
                .buttonStyle(TintedButton(color: .red))
            } header: {
                Label("Actions", systemImage: "gear")
            }
            
            // MARK: Links
            Section {
                if let scURL = URL(string: PosterBoardManager.ShortcutURL) {
                    Link(destination: scURL) {
                        Label("Download Fallback Shortcut", systemImage: "arrow.down.circle")
                    }
                }
                if let fbURL = URL(string: "shortcuts://run-shortcut?name=PosterBoard&input=text&text=troubleshoot") {
                    Link(destination: fbURL) {
                        Label("Create Additional Fallback Method", systemImage: "appclip")
                    }
                }
                if let nURL = URL(string: "https://github.com/leminlimez/Nugget") {
                    Link(destination: nURL) {
                        Label("Nugget GitHub", image: "github.fill")
                    }
                }
                if let erosionURL = URL(string: "https://github.com/jailbreakdotparty/Erosion") {
                    Link(destination: erosionURL) {
                        Label("Erosion Respring Method", systemImage: "arrow.up.right.square")
                    }
                }
            } header: {
                Label("Links", systemImage: "link")
            }
            
            // MARK: Socials
            Section {
                Link(destination: URL(string: "https://github.com/catmelonllc/worse_poster")!) {
                    Label("View on GitHub", image: "github.fill")
                }
                Link(destination: URL(string: "https://discord.gg/MN8JgqSAqT")!) {
                    Label("Join the Discord", image: "discord.fill")
                }
                Link(destination: URL(string: "https://ko-fi.com/leminlimez")!) {
                    Label("Support on Ko-Fi", image: "ko-fi")
                }
            } header: {
                Label("Socials", systemImage: "globe")
            }
            
            // MARK: Credits
            Section {
                LinkCell(imageName: "", url: "https://github.com/catmelonllc", title: "catmelonllc", contribution: "Worse Poster Developer & Maintainer", circle: true, avatarURL: "https://github.com/catmelonllc.png?size=96")
                LinkCell(imageName: "", url: "https://github.com/forcequitOS", title: "forcequit", contribution: "worse_query Exploit Author", circle: true, avatarURL: "https://github.com/forcequitOS.png?size=96")
                LinkCell(imageName: "leminlimez", url: "https://github.com/leminlimez", title: "LeminLimez", contribution: NSLocalizedString("Main Developer", comment: "leminlimez's contribution"), circle: true)
                LinkCell(imageName: "serstars", url: "https://github.com/SerStars", title: "SerStars", contribution: NSLocalizedString("Website Designer", comment: ""), circle: true)
                LinkCell(imageName: "Nathan", url: "https://github.com/verygenericname", title: "Nathan", contribution: NSLocalizedString("Exploit", comment: ""), circle: true)
                LinkCell(imageName: "duy", url: "https://github.com/khanhduytran0", title: "DuyKhanhTran", contribution: NSLocalizedString("Exploit", comment: ""), circle: true)
                LinkCell(imageName: "sky", url: "https://bsky.app/profile/did:plc:xykfeb7ieeo335g3aly6vev4", title: "dootskyre", contribution: NSLocalizedString("Fallback Shortcut Creator", comment: ""), circle: true)
                LinkCell(imageName: "POEditor", url: "https://poeditor.com/join/project/MPZOsunwVj", title: NSLocalizedString("Community Translators", comment: ""), contribution: "POEditor")
            } header: {
                Label("Credits", systemImage: "wrench.and.screwdriver")
            }
        }
    }
    
    func startWaitForHash() {
        guard !checkingForHash else { return }
        checkingForHash = true
        DiagnosticLogStore.log("Detect On-Device tapped from Settings.")
        DiagnosticLogStore.log("App version: \(Bundle.main.releaseVersionNumber ?? "unknown") (build \(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "unknown")).")
        hashCheckTask = Task<Void, any Error> {
            do {
                let detectedHash = try await Task.detached(priority: .userInitiated) {
                    try SymHandler.detectPosterBoardAppHash()
                }.value

                await MainActor.run {
                    DiagnosticLogStore.log("Detection completed successfully; PosterBoard hash saved.")
                    pbHash = detectedHash
                    checkingForHash = false
                    hashCheckTask = nil
                    Haptic.shared.notify(.success)
                    UIApplication.shared.alert(
                        title: NSLocalizedString("PosterBoard App Hash Found", comment: ""),
                        body: detectedHash
                    )
                }
            } catch {
                DiagnosticLogStore.log("Detection FAILED: \(error.localizedDescription)")
                await MainActor.run {
                    checkingForHash = false
                    hashCheckTask = nil
                    Haptic.shared.notify(.error)
                    UIApplication.shared.alert(
                        title: NSLocalizedString("Automatic Detection Failed", comment: ""),
                        body: error.localizedDescription + "\n\nYou can still enter the app hash manually."
                    )
                }
            }
        }
    }
    
    func cancelWaitForHash() {
        hashCheckTask?.cancel()
        hashCheckTask = nil
        checkingForHash = false
    }
}
