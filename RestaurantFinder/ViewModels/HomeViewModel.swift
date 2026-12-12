//
//  HomeViewModel.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/9/25.
//
import Foundation
import CoreLocation
import Combine

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var restaurants: [Restaurant] = []
    @Published var isLoading: Bool = false
    @Published var locationStatus: CLAuthorizationStatus = .notDetermined
    @Published var userCoordinate: CLLocationCoordinate2D?
    @Published var searchQuery: String = ""
    
    private let locationManager = LocationManager()
    private var cancellables = Set<AnyCancellable>()
    private var isFetching = false

    var filteredRestaurants: [Restaurant] {
        let filtered = searchQuery.isEmpty ? restaurants : restaurants.filter { $0.name.lowercased().contains(searchQuery.lowercased()) }
        return filtered.map { r in
            var r = r
            r.isFavorite = FavoritesManager.shared.isFavorite(r)
            return r
        }
    }

    init() {
        locationManager.$authorizationStatus
            .receive(on: DispatchQueue.main)
            .assign(to: &$locationStatus)

        locationManager.$lastLocation
            .compactMap { $0?.coordinate }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] coordinate in
                guard let self = self else { return }
                self.userCoordinate = coordinate
                self.fetchNearbyRestaurants(at: coordinate)
            }
            .store(in: &cancellables)

        $searchQuery
            .removeDuplicates()
            .debounce(for: .milliseconds(500), scheduler: DispatchQueue.main)
            .sink { [weak self] query in
                guard let self = self else { return }
                if !query.isEmpty {
                    self.performTextSearch(query: query)
                } else if let coord = self.userCoordinate {
                    self.fetchNearbyRestaurants(at: coord)
                }
            }
            .store(in: &cancellables)
    }

    func requestLocationPermission() {
        locationManager.requestAuthorization()
    }

    func fetchNearbyRestaurants(at coordinate: CLLocationCoordinate2D) {
        guard !isFetching else { return }
        isFetching = true
        isLoading = true

        GooglePlacesService.shared.fetchNearbyRestaurants(coordinate: coordinate)
            .sink(receiveCompletion: { [weak self] completion in
                self?.isFetching = false
                self?.isLoading = false
                if case let .failure(error) = completion {
                    print("API Error:", error)
                }
            }, receiveValue: { [weak self] restaurants in
                self?.restaurants = restaurants
            })
            .store(in: &cancellables)
    }

    func performTextSearch(query: String) {
        guard !query.isEmpty else { return }
        isLoading = true

        GooglePlacesService.shared.searchRestaurantsByQuery(query)
            .sink(receiveCompletion: { [weak self] completion in
                self?.isLoading = false
                if case let .failure(error) = completion {
                    print("Text Search Error:", error)
                }
            }, receiveValue: { [weak self] restaurants in
                self?.restaurants = restaurants
                if let first = restaurants.first {
                    self?.userCoordinate = first.coordinate
                }
            })
            .store(in: &cancellables)
    }
}


