//
//  RootView.swift
//  Pocket Poster
//
//  Created by lemin on 6/11/25.
//

import SwiftUI
import UIKit

struct RootView: View {
    private enum Tab: Hashable {
        case home
        case videos
        case carPlay
        case explore
        case logs
    }

    @State private var selectedTab: Tab = .home
    @State private var showingRespringRunner = false

    var body: some View {
        TabView(selection: $selectedTab) {
            ContentView(showingRespringRunner: $showingRespringRunner)
                .tag(Tab.home)
            VideoView()
                .tag(Tab.videos)
            if CarPlayManager.supportsCarPlay() {
                CarPlayView()
                    .tag(Tab.carPlay)
            }
            ExploreView()
                .tag(Tab.explore)
            DiagnosticLogsView()
                .tag(Tab.logs)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 4) {
                tabButton(.home, title: "Home", systemImage: "house")
                tabButton(.videos, title: "Videos", systemImage: "camera")
                if CarPlayManager.supportsCarPlay() {
                    tabButton(.carPlay, title: "CarPlay", systemImage: "car")
                }
                tabButton(.explore, title: "Explore", systemImage: "safari")
                tabButton(.logs, title: "Logs", systemImage: "doc.text.magnifyingglass")
            }
            .padding(7)
            .background {
                #if compiler(>=6.2)
                if #available(iOS 26.0, *) {
                    Capsule()
                        .fill(.clear)
                        .glassEffect(.regular, in: Capsule())
                } else {
                    Capsule().fill(.ultraThinMaterial)
                }
                #else
                Capsule().fill(.ultraThinMaterial)
                #endif
            }
            .overlay {
                Capsule()
                    .strokeBorder(.white.opacity(0.12), lineWidth: 0.8)
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 4)
        }
        // Give standard app buttons the shared adaptive Liquid Glass treatment.
        .buttonStyle(TintedButton(color: .blue))
        .toggleStyle(LiquidGlassToggleStyle())
        // Match Erosion: present the respring WebView above the entire app window.
        .overlay {
            if showingRespringRunner {
                ErosionRespringView()
                    .brightness(-1.0)
                    .ignoresSafeArea()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func tabButton(_ tab: Tab, title: String, systemImage: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 17, weight: selectedTab == tab ? .semibold : .regular))
                Text(title)
                    .font(.system(size: 10, weight: selectedTab == tab ? .semibold : .medium))
            }
            .foregroundStyle(selectedTab == tab ? Color.blue : Color.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background {
                if selectedTab == tab {
                    Capsule()
                        .fill(Color.blue.opacity(0.13))
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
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
