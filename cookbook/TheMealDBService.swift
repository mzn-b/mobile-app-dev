//
//  TheMealDBService.swift
//  cookbook
//
//  Created by Mazen El-Shaarawi on 30.12.25.
//

import Foundation

// MARK: - Public domain models used by the app

struct RecipeDetail: Identifiable, Hashable {
    struct IngredientLine: Identifiable, Hashable {
        let id = UUID()
        let ingredient: String
        let measure: String?

        var displayText: String {
            let m = (measure ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if m.isEmpty { return ingredient }
            return "\(m) \(ingredient)"
        }
    }

    let id: String
    let name: String
    let thumbnailURL: URL?
    let instructions: String
    let ingredients: [IngredientLine]
}


struct RecipeSummary: Identifiable, Hashable {
    let id: String
    let name: String
    let thumbnailURL: URL?
}

// MARK: - TheMealDB service

protocol RecipeService {
    func fetchRecipes() async throws -> [RecipeSummary]
    func fetchRecipeDetail(mealID: String) async throws -> RecipeDetail
}

final class TheMealDBService: RecipeService {
    private let baseURL = URL(string: "https://www.themealdb.com/api/json/v1/1/")!

    /// Strategy for free tier:
    /// Fetch a decent "browse" list by querying first-letter endpoints and merging results.
    func fetchRecipes() async throws -> [RecipeSummary] {
        let letters = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "q", "r", "s", "t", "u", "v", "w", "x", "y", "z"]
        var merged: [RecipeSummary] = []
        merged.reserveCapacity(150)

        try await withThrowingTaskGroup(of: [RecipeSummary].self) { group in
            for letter in letters {
                group.addTask {
                    try await self.fetchMealsByFirstLetter(letter)
                }
            }
            for try await chunk in group {
                merged.append(contentsOf: chunk)
            }
        }

        // Deduplicate by id + sort by name
        let unique = Dictionary(grouping: merged, by: { $0.id })
            .compactMap { $0.value.first }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        return unique
    }

    func fetchRecipeDetail(mealID: String) async throws -> RecipeDetail {
        let url = baseURL.appendingPathComponent("lookup.php")
        var comps = URLComponents(url: url, resolvingAgainstBaseURL: true)
        comps?.queryItems = [URLQueryItem(name: "i", value: mealID)]

        guard let finalURL = comps?.url else { throw URLError(.badURL) }

        let dto: MealsResponseDTO = try await getJSON(finalURL)
        guard let meal = dto.meals?.first else {
            throw URLError(.cannotParseResponse)
        }
        return meal.toDetail()
    }

    // MARK: - Internals

    private func fetchMealsByFirstLetter(_ letter: String) async throws -> [RecipeSummary] {
        let url = baseURL.appendingPathComponent("search.php")
        var comps = URLComponents(url: url, resolvingAgainstBaseURL: true)
        comps?.queryItems = [URLQueryItem(name: "f", value: letter)]

        guard let finalURL = comps?.url else { throw URLError(.badURL) }

        let dto: MealsResponseDTO = try await getJSON(finalURL)
        let meals = dto.meals ?? []
        return meals.map {
            RecipeSummary(
                id: $0.idMeal,
                name: $0.strMeal,
                thumbnailURL: URL(string: $0.strMealThumb ?? "")
            )
        }
    }

    private func getJSON<T: Decodable>(_ url: URL) async throws -> T {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

// MARK: - DTOs

private struct MealsResponseDTO: Decodable {
    let meals: [MealDTO]?
}

private struct MealDTO: Decodable {
    let idMeal: String
    let strMeal: String
    let strMealThumb: String?
    let strInstructions: String?

    // TheMealDB has up to 20 ingredient/measure pairs
    let strIngredient1: String?
    let strIngredient2: String?
    let strIngredient3: String?
    let strIngredient4: String?
    let strIngredient5: String?
    let strIngredient6: String?
    let strIngredient7: String?
    let strIngredient8: String?
    let strIngredient9: String?
    let strIngredient10: String?
    let strIngredient11: String?
    let strIngredient12: String?
    let strIngredient13: String?
    let strIngredient14: String?
    let strIngredient15: String?
    let strIngredient16: String?
    let strIngredient17: String?
    let strIngredient18: String?
    let strIngredient19: String?
    let strIngredient20: String?

    let strMeasure1: String?
    let strMeasure2: String?
    let strMeasure3: String?
    let strMeasure4: String?
    let strMeasure5: String?
    let strMeasure6: String?
    let strMeasure7: String?
    let strMeasure8: String?
    let strMeasure9: String?
    let strMeasure10: String?
    let strMeasure11: String?
    let strMeasure12: String?
    let strMeasure13: String?
    let strMeasure14: String?
    let strMeasure15: String?
    let strMeasure16: String?
    let strMeasure17: String?
    let strMeasure18: String?
    let strMeasure19: String?
    let strMeasure20: String?
}

private extension MealDTO {
    func toDetail() -> RecipeDetail {
        let thumb = URL(string: strMealThumb ?? "")

        let ingredients: [String?] = [
            strIngredient1, strIngredient2, strIngredient3, strIngredient4, strIngredient5,
            strIngredient6, strIngredient7, strIngredient8, strIngredient9, strIngredient10,
            strIngredient11, strIngredient12, strIngredient13, strIngredient14, strIngredient15,
            strIngredient16, strIngredient17, strIngredient18, strIngredient19, strIngredient20
        ]

        let measures: [String?] = [
            strMeasure1, strMeasure2, strMeasure3, strMeasure4, strMeasure5,
            strMeasure6, strMeasure7, strMeasure8, strMeasure9, strMeasure10,
            strMeasure11, strMeasure12, strMeasure13, strMeasure14, strMeasure15,
            strMeasure16, strMeasure17, strMeasure18, strMeasure19, strMeasure20
        ]

        var lines: [RecipeDetail.IngredientLine] = []
        lines.reserveCapacity(20)

        for i in 0..<20 {
            let ing = (ingredients[i] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if ing.isEmpty { continue }

            let meas = (measures[i] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            lines.append(.init(ingredient: ing, measure: meas.isEmpty ? nil : meas))
        }

        return RecipeDetail(
            id: idMeal,
            name: strMeal,
            thumbnailURL: thumb,
            instructions: (strInstructions ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            ingredients: lines
        )
    }
}
