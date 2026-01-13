//
//  RecipeSummary.swift
//  cookbook
//
//  Created by Mazen El-Shaarawi on 18.12.25.
//

import Foundation
import Combine

struct RecipeSummary: Identifiable, Hashable {
    let id: String
    let name: String
    let thumbnailURL: URL?
}

protocol RecipeService {
    func fetchRecipes() async throws -> [RecipeSummary]
    func fetchRecipeDetail(mealID: String) async throws -> RecipeDetail
}

@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var favoriteIDs: Set<String>

    private let key = "favorite_recipe_ids"

    init() {
        if let arr = UserDefaults.standard.array(forKey: key) as? [String] {
            self.favoriteIDs = Set(arr)
        } else {
            self.favoriteIDs = []
        }
    }

    func isFavorite(_ id: String) -> Bool {
        favoriteIDs.contains(id)
    }

    func toggle(_ id: String) {
        if favoriteIDs.contains(id) {
            favoriteIDs.remove(id)
        } else {
            favoriteIDs.insert(id)
        }
        UserDefaults.standard.set(Array(favoriteIDs), forKey: key)
    }
}
