//
//  GooglePlacesService.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/10/25.
//
import Foundation
import CoreLocation
import Combine

final class GooglePlacesService {
    static let shared = GooglePlacesService()

    private let apiKey: String

    init() {
        apiKey = Bundle.main.object(forInfoDictionaryKey: "GOOGLE_API_KEY") as? String ?? ""
    }

    func fetchNearbyRestaurants(coordinate: CLLocationCoordinate2D, radius: Int = 5000) -> AnyPublisher<[Restaurant], Error> {
        var components = URLComponents(string: "https://maps.googleapis.com/maps/api/place/nearbysearch/json")!
        components.queryItems = [
            URLQueryItem(name: "location", value: "\(coordinate.latitude),\(coordinate.longitude)"),
            URLQueryItem(name: "radius", value: "\(radius)"),
            URLQueryItem(name: "type", value: "restaurant"),
            URLQueryItem(name: "key", value: apiKey)
        ]

        let url = components.url!
        print("Fetching: \(url.absoluteString)")

        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: GooglePlacesResponse.self, decoder: JSONDecoder())
            .map { response in
                response.results.map { place in
                    Restaurant(
                        id: place.place_id,
                        name: place.name,
                        coordinate: CLLocationCoordinate2D(
                            latitude: place.geometry.location.lat,
                            longitude: place.geometry.location.lng
                        ),
                        category: place.types?.first,
                        rating: place.rating,
                        address: place.vicinity,
                        photoReference: place.photos?.first?.photo_reference,
                        openNow: place.opening_hours?.open_now
                    )
                }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    func fetchPhotoURL(from photoReference: String, maxWidth: Int = 400) -> URL? {
        var components = URLComponents(string: "https://maps.googleapis.com/maps/api/place/photo")!
        components.queryItems = [
            URLQueryItem(name: "maxwidth", value: "\(maxWidth)"),
            URLQueryItem(name: "photoreference", value: photoReference),
            URLQueryItem(name: "key", value: apiKey)
        ]
        return components.url
    }
    
    func searchRestaurantsByQuery(_ query: String) -> AnyPublisher<[Restaurant], Error> {
        guard let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            return Just([]).setFailureType(to: Error.self).eraseToAnyPublisher()
        }
        
        var components = URLComponents(string: "https://maps.googleapis.com/maps/api/place/textsearch/json")!
        components.queryItems = [
            URLQueryItem(name: "query", value: encodedQuery),
            URLQueryItem(name: "type", value: "restaurant"),
            URLQueryItem(name: "key", value: apiKey)
        ]
        
        let url = components.url!
        print("Text Search Fetching: \(url.absoluteString)")
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: TextSearchResponse.self, decoder: JSONDecoder())
            .map { response in
                response.results.map { place in
                    Restaurant(
                        id: place.place_id,
                        name: place.name,
                        coordinate: CLLocationCoordinate2D(
                            latitude: place.geometry.location.lat,
                            longitude: place.geometry.location.lng
                        ),
                        category: place.types?.first,
                        rating: place.rating,
                        address: place.formatted_address,
                        photoReference: place.photos?.first?.photo_reference,
                        openNow: place.opening_hours?.open_now
                    )
                }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }

}



