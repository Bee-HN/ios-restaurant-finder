//
//  GoogleTextSearchResponse.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/10/25.
//

import Foundation
import CoreLocation

struct TextSearchResponse: Decodable {
    let results: [TextSearchPlace]
    let status: String
    let error_message: String?
    
    struct TextSearchPlace: Decodable {
        let place_id: String
        let name: String
        let geometry: Geometry
        let types: [String]?
        let rating: Double?
        let formatted_address: String?
        let photos: [PlacePhoto]?
        let opening_hours: OpeningHours?
    }

    struct Geometry: Decodable {
        let location: Location
    }

    struct Location: Decodable {
        let lat: Double
        let lng: Double
    }

    struct PlacePhoto: Decodable {
        let photo_reference: String
        let width: Int?
        let height: Int?
        let html_attributions: [String]?
    }

    struct OpeningHours: Decodable {
        let open_now: Bool?
    }
}

