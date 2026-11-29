//
//  RootView.swift
//  Pocket Poster
//
//  Created by lemin on 6/11/25.
//

import SwiftUI
import UIKit

struct RootView: View {
    var body: some View {
        TabView {
            ContentView()
                .tabItem {
                    Label("Home", systemImage: "house")
                }
            VideoView()
                .tabItem {
                    Label("Videos", systemImage: "camera")
                }
            if CarPlayManager.supportsCarPlay() {
                CarPlayView()
                    .tabItem {
                        Label("CarPlay", systemImage: "car")
                    }
            }
            ExploreView()
                .tabItem {
                    Label("Explore", systemImage: "safari")
                }
            DiagnosticLogsView()
                .tabItem {
                    Label("Logs", systemImage: "doc.text.magnifyingglass")
                }
        }
        // Give every standard app button the shared adaptive Liquid Glass treatment.
        .buttonStyle(TintedButton(color: .blue))
    }
}


/// On-device diagnostic console. Logs stay local in the app's UserDefaults.
struct DiagnosticLogsView: View {
    @State private var logs: [String] = []
    @State private var showingClearConfirmation = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Group {
                    if logs.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "doc.text.magnifyingglass")
                                .font(.system(size: 36))
                                .foregroundStyle(.secondary)
                            Text("No Diagnostic Logs")
                                .font(.headline)
                            Text("Run Detect On-Device in Settings, then return here to inspect the detailed detection trace.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List {
                            Section {
                                ForEach(Array(logs.enumerated()), id: \.offset) { index, entry in
                                    Text(entry)
                                        .font(.system(.caption, design: .monospaced))
                                        .textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.vertical, 2)
                                        .id(index)
                                }
                            } header: {
                                Text("\(logs.count) entries · Stored on this device")
                            }
                        }
                    }
                }
                .onChange(of: logs.count) { newCount in
                    guard newCount > 0 else { return }
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo(newCount - 1, anchor: .bottom)
                    }
                }
            }
            .navigationTitle("Diagnostic Logs")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        refreshLogs()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Refresh Logs")

                    Button {
                        UIPasteboard.general.string = DiagnosticLogStore.exportText()
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .disabled(logs.isEmpty)
                    .accessibilityLabel("Copy Logs")

                    Button(role: .destructive) {
                        showingClearConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .disabled(logs.isEmpty)
                    .accessibilityLabel("Clear Logs")
                }
            }
            .confirmationDialog("Clear all diagnostic logs?", isPresented: $showingClearConfirmation, titleVisibility: .visible) {
                Button("Clear Logs", role: .destructive) {
                    DiagnosticLogStore.clear()
                    refreshLogs()
                }
                Button("Cancel", role: .cancel) {}
            }
            .task {
                // Follow the diagnostic stream while this tab is visible.
                // Polling only reads the local log store; it does not add log entries.
                while !Task.isCancelled {
                    refreshLogs()
                    try? await Task.sleep(nanoseconds: 500_000_000)
                }
            }
        }
    }

    private func refreshLogs() {
        let latest = DiagnosticLogStore.entries()
        if latest != logs {
            logs = latest
        }
    }
}
