//
//  RecipeDetail.swift
//  cookbook
//
//  Created by Mazen El-Shaarawi on 30.12.25.
//


import SwiftUI
import Combine
import AVFoundation

private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct RecipeDetailView: View {
    let mealID: String
    let service: RecipeService

    @EnvironmentObject private var favorites: FavoritesStore

    @State private var isLoading = true
    @State private var loadError: String?
    @State private var detail: RecipeDetail?

    // Collapsing header
    @State private var scrollOffset: CGFloat = 0
    private let headerMaxHeight: CGFloat = 260
    private let headerMinHeight: CGFloat = 0

    // TTS
    @StateObject private var tts = TTSController()

    init(mealID: String, service: RecipeService = TheMealDBService()) {
        self.mealID = mealID
        self.service = service
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if isLoading {
                    ProgressView("Loading recipe…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let loadError {
                    ContentUnavailableView("Couldn’t load recipe", systemImage: "exclamationmark.triangle")
                        .overlay(alignment: .bottom) {
                            Text(loadError)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.bottom, 12)
                        }
                } else if let detail {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            // Collapsing header spacer (the actual image is drawn as an overlay below)
                            Color.clear
                                .frame(height: currentHeaderHeight)
                                .overlay(alignment: .top) {
                                    GeometryReader { geo in
                                        Color.clear
                                            .preference(
                                                key: ScrollOffsetKey.self,
                                                value: geo.frame(in: .named("scroll")).minY
                                            )
                                    }
                                }

                            Text(detail.name)
                                .font(.title.bold())
                                .padding(.horizontal, 16)

                            VStack(alignment: .leading, spacing: 10) {
                                Text("Ingredients")
                                    .font(.headline)

                                ForEach(detail.ingredients) { line in
                                    Text("• \(line.displayText)")
                                        .font(.body)
                                }
                            }
                            .padding(.horizontal, 16)

                            VStack(alignment: .leading, spacing: 10) {
                                Text("Recipe")
                                    .font(.headline)

                                Text(detail.instructions.isEmpty ? "No instructions available." : detail.instructions)
                                    .font(.body)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.horizontal, 16)

                            // bottom padding so content doesn't sit behind the TTS bar
                            Color.clear.frame(height: 90)
                        }
                    }
                    .coordinateSpace(name: "scroll")
                    .onPreferenceChange(ScrollOffsetKey.self) { v in
                        scrollOffset = v
                    }
                    .overlay(alignment: .top) {
                        headerImage(detail.thumbnailURL)
                            .frame(height: currentHeaderHeight)
                            .opacity(currentHeaderHeight <= 2 ? 0 : 1)
                            .clipped()
                    }
                    .safeAreaInset(edge: .bottom) {
                        ttsBar(detail: detail)
                    }
                    .onAppear {
                        // update TTS text when detail changes
                        tts.setText(ttsText(from: detail))
                    }
                    .onChange(of: detail.id) { _ in
                        tts.setText(ttsText(from: detail))
                    }
                } else {
                    ContentUnavailableView("No recipe data", systemImage: "questionmark")
                }
            }

            // Sticky favorite star (always visible)
            if let detail {
                Button {
                    favorites.toggle(detail.id)
                } label: {
                    Image(systemName: favorites.isFavorite(detail.id) ? "star.fill" : "star")
                        .imageScale(.large)
                        .padding(10)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .padding(.trailing, 16)
                .padding(.top, 12)
                .accessibilityLabel(favorites.isFavorite(detail.id) ? "Remove from favorites" : "Add to favorites")
            }
        }
        .navigationTitle(" ")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
        }
        .onDisappear {
            tts.stop()
        }
    }

    // MARK: - Header behavior

    private var currentHeaderHeight: CGFloat {
        // When scrolling up, minY becomes negative.
        // We collapse height down towards 0.
        let collapse = max(0, -scrollOffset)
        let height = headerMaxHeight - collapse
        return max(headerMinHeight, min(headerMaxHeight, height))
    }

    @ViewBuilder
    private func headerImage(_ url: URL?) -> some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)

            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        Image(systemName: "photo")
                            .imageScale(.large)
                            .foregroundStyle(.secondary)
                    @unknown default:
                        Image(systemName: "photo")
                            .imageScale(.large)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Image(systemName: "photo")
                    .imageScale(.large)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - TTS

    private func ttsBar(detail: RecipeDetail) -> some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 12) {
                if !tts.hasStarted {
                    Button {
                        tts.setText(ttsText(from: detail))
                        tts.start()
                    } label: {
                        Label("Read aloud", systemImage: "speaker.wave.2.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button {
                        tts.restart()
                    } label: {
                        Label("Restart", systemImage: "backward.end.fill")
                    }
                    .buttonStyle(.bordered)

                    Spacer()

                    if tts.isPaused {
                        Button {
                            tts.resume()
                        } label: {
                            Label("Play", systemImage: "play.fill")
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        Button {
                            tts.pause()
                        } label: {
                            Label("Pause", systemImage: "pause.fill")
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    Spacer()

                    Button(role: .destructive) {
                        tts.stop()
                    } label: {
                        Label("Stop", systemImage: "stop.fill")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
        }
    }

    private func ttsText(from detail: RecipeDetail) -> String {
        var parts: [String] = []
        parts.append(detail.name)
        if !detail.ingredients.isEmpty {
            parts.append("Ingredients:")
            parts.append(detail.ingredients.map { $0.displayText }.joined(separator: ", "))
        }
        if !detail.instructions.isEmpty {
            parts.append("Recipe:")
            parts.append(detail.instructions)
        }
        return parts.joined(separator: "\n\n")
    }

    // MARK: - Loading

    private func load() async {
        isLoading = true
        loadError = nil
        do {
            let d = try await service.fetchRecipeDetail(mealID: mealID)
            self.detail = d
            tts.setText(ttsText(from: d))
        } catch {
            loadError = String(describing: error)
        }
        isLoading = false
    }
}

// MARK: - TTS Controller

@MainActor
final class TTSController: ObservableObject {
    private let synth = AVSpeechSynthesizer()
    private var currentText: String = ""

    @Published private(set) var hasStarted: Bool = false
    @Published private(set) var isPaused: Bool = false

    func setText(_ text: String) {
        currentText = text
    }

    func start() {
        stop()
        guard !currentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        let utterance = AVSpeechUtterance(string: currentText)
        utterance.voice = AVSpeechSynthesisVoice(language: Locale.current.identifier)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate

        hasStarted = true
        isPaused = false
        synth.speak(utterance)
    }

    func pause() {
        guard synth.isSpeaking else { return }
        synth.pauseSpeaking(at: .immediate)
        isPaused = true
    }

    func resume() {
        guard isPaused else { return }
        synth.continueSpeaking()
        isPaused = false
    }

    func restart() {
        start()
    }

    func stop() {
        if synth.isSpeaking || synth.isPaused {
            synth.stopSpeaking(at: .immediate)
        }
        hasStarted = false
        isPaused = false
    }
}
