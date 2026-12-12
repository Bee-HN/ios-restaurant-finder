//
//  FavoriteManager.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/11/25.
//
import Foundation
import CoreData
import CoreLocation

@MainActor
final class FavoritesManager: ObservableObject {
    static let shared = FavoritesManager()
    
    @Published private(set) var favorites: [FavoriteRestaurant] = []
    
    private let container: NSPersistentContainer
    private var context: NSManagedObjectContext { container.viewContext }
    
    private init() {
        container = NSPersistentContainer(name: "RestaurantModel")
        container.loadPersistentStores { desc, error in
            if let error = error {
                fatalError("Failed to load Core Data store: \(error)")
            }
        }
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        container.viewContext.automaticallyMergesChangesFromParent = true
        
        loadFavorites()
    }
    
    func loadFavorites() {
        let request: NSFetchRequest<FavoriteRestaurant> = FavoriteRestaurant.fetchRequest()
        do {
            favorites = try context.fetch(request)
        } catch {
            print("Failed to fetch favorites: \(error)")
        }
    }
    
    func addFavorite(_ restaurant: Restaurant) async {
        guard !isFavorite(restaurant) else { return }
        
        let favorite = FavoriteRestaurant(context: context)
        favorite.id = restaurant.id
        favorite.name = restaurant.name
        favorite.latitude = restaurant.coordinate.latitude
        favorite.longitude = restaurant.coordinate.longitude
        favorite.category = restaurant.category
        favorite.rating = restaurant.rating != nil ? NSNumber(value: restaurant.rating!) : nil
        favorite.address = restaurant.address
        favorite.photoReference = restaurant.photoReference
        
        saveContext()
        favorites.append(favorite)
    }
    
    func removeFavorite(_ restaurant: Restaurant) async {
        guard let existing = favorites.first(where: { $0.id == restaurant.id }) else { return }
        context.delete(existing)
        saveContext()
        favorites.removeAll { $0.id == restaurant.id }
    }
    
    func isFavorite(_ restaurant: Restaurant) -> Bool {
        favorites.contains { $0.id == restaurant.id }
    }
    
    func clearFavorites() {
        favorites.removeAll()
    }
    
    func favoriteRestaurantsForUI() -> [Restaurant] {
        favorites.map { fav in
            Restaurant(
                id: fav.id,
                name: fav.name,
                coordinate: CLLocationCoordinate2D(latitude: fav.latitude, longitude: fav.longitude),
                category: fav.category,
                rating: fav.doubleRating,
                address: fav.address,
                photoReference: fav.photoReference,
                openNow: nil,
                isFavorite: true
            )
        }
    }
    
    private func saveContext() {
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
}






