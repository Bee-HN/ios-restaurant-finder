//
//  FavoriteRestaurant+CoreDataProperties.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/11/25.
//

import Foundation
import CoreData
import CoreLocation

extension FavoriteRestaurant: Identifiable {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<FavoriteRestaurant> {
        return NSFetchRequest<FavoriteRestaurant>(entityName: "FavoriteRestaurant")
    }

    @NSManaged public var id: String
    @NSManaged public var name: String
    @NSManaged public var latitude: Double
    @NSManaged public var longitude: Double
    @NSManaged public var category: String?
    @NSManaged public var rating: NSNumber?
    @NSManaged public var address: String?
    @NSManaged public var photoReference: String?
    @NSManaged public var openNow: Bool
    
    var doubleRating: Double? {
        rating?.doubleValue
    }

}

extension FavoriteRestaurant {
    func toRestaurant() -> Restaurant {
        Restaurant(
            id: self.id,
            name: self.name,
            coordinate: CLLocationCoordinate2D(latitude: self.latitude, longitude: self.longitude),
            category: self.category,
            rating: self.doubleRating,
            address: self.address,
            photoReference: self.photoReference,
            openNow: self.openNow
        )
    }
}

