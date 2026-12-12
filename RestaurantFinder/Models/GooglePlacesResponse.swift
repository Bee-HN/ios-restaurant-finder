//
//  GooglePlacesResponse.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/10/25.
//

import Foundation

struct GooglePlacesResponse: Decodable {
    let results: [Place]
    let status: String
    let errorMessage: String?

    struct Place: Decodable {
        let place_id: String    
        let name: String
        let geometry: Geometry
        let types: [String]?
        let rating: Double?
        let vicinity: String?
        let photos: [Photo]?
        let opening_hours: OpeningHours?

        struct Geometry: Decodable {
            let location: Location
            struct Location: Decodable {
                let lat: Double
                let lng: Double
            }
        }

        struct Photo: Decodable {
            let photo_reference: String
            let width: Int?
            let height: Int?
        }

        struct OpeningHours: Decodable {
            let open_now: Bool?
        }
    }
}



