//
//  RecipeListView.swift
//  cookbook
//
//  Created by Mazen El-Shaarawi on 18.12.25.
//

import SwiftUI

struct RecipeListView: View {
    private let service: RecipeService

    @StateObject private var favorites = FavoritesStore()

    @State private var allRecipes: [RecipeSummary] = []
    @State private var searchText: String = ""
    @State private var showFavoritesOnly: Bool = false
    @State private var isLoading: Bool = true
    @State private var loadError: String?

    init(service: RecipeService = TheMealDBService()) {
        self.service = service
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading recipes…")
                } else if let loadError {
                    ContentUnavailableView("Couldn’t load recipes", systemImage: "exclamationmark.triangle")
                        .overlay(alignment: .bottom) {
                            Text(loadError)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.bottom, 12)
                        }
                } else if filteredRecipes.isEmpty {
                    ContentUnavailableView("No recipes found", systemImage: "magnifyingglass")
                } else {
                    List {
                        ForEach(filteredRecipes) { recipe in
                            ZStack {
                                NavigationLink {
                                    RecipeDetailView(mealID: recipe.id, service: service)
                                        .environmentObject(favorites)
                                } label: {
                                    EmptyView()
                                }
                                .opacity(0)

                                RecipeRow(
                                    recipe: recipe,
                                    isFavorite: favorites.isFavorite(recipe.id),
                                    onToggleFavorite: { favorites.toggle(recipe.id) }
                                )
                            }
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Recipes")
            .searchable(text: $searchText, prompt: "Search recipes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showFavoritesOnly.toggle()
                    } label: {
                        Image(systemName: showFavoritesOnly ? "star.fill" : "star")
                    }
                    .accessibilityLabel(showFavoritesOnly ? "Showing favorites only" : "Showing all recipes")
                }
            }
            .task {
                await load()
            }
        }
    }

    private var filteredRecipes: [RecipeSummary] {
        let searched = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return allRecipes.filter { recipe in
            let matchesSearch = searched.isEmpty || recipe.name.localizedCaseInsensitiveContains(searched)
            let matchesFav = !showFavoritesOnly || favorites.isFavorite(recipe.id)
            return matchesSearch && matchesFav
        }
    }

    private func load() async {
        isLoading = true
        loadError = nil
        do {
            let recipes = try await service.fetchRecipes()
            self.allRecipes = recipes
        } catch {
            loadError = String(describing: error)
        }
        isLoading = false
    }
}
