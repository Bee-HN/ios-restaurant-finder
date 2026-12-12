//
//  Restaurant.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/9/25.
//
import Foundation
import CoreLocation

struct Restaurant: Identifiable, Equatable {
    let id: String
    let name: String
    let coordinate: CLLocationCoordinate2D
    let category: String?
    let rating: Double?
    let address: String?
    let photoReference: String?
    let openNow: Bool?
    var isFavorite: Bool? = false
    
    static func == (lhs: Restaurant, rhs: Restaurant) -> Bool {
        return lhs.id == rhs.id
    }
}



