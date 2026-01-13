//
//  RecipeRow.swift
//  cookbook
//
//  Created by Mazen El-Shaarawi on 30.12.25.
//


import SwiftUI

struct RecipeRow: View {
    let recipe: RecipeSummary
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            RecipeThumbnail(url: recipe.thumbnailURL)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(recipe.name)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(2)

            Spacer()

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .imageScale(.large)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                isFavorite ? "Remove from favorites" : "Add to favorites"
            )
        }
        .contentShape(Rectangle())
    }
}
