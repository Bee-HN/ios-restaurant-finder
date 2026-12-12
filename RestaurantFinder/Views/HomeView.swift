//
//  HomeView.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/9/25.
//
import SwiftUI
import MapKit

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @StateObject private var favoritesManager = FavoritesManager.shared
    @EnvironmentObject var authVM: AuthViewModel

    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.3349, longitude: -122.009020),
        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
    )
    @State private var selectedRestaurant: Restaurant?
    @State private var isMapView: Bool = true
    @State private var showingLogin: Bool = false
    @State private var isMapDragged: Bool = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                // MARK: - Map/List Toggle
                Picker("View Mode", selection: $isMapView) {
                    Text("Map").tag(true)
                    Text("List").tag(false)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)
                .padding(.top, 8)

                // MARK: - Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                    TextField("Search restaurants or address...", text: $viewModel.searchQuery, onCommit: {
                        viewModel.performTextSearch(query: viewModel.searchQuery)
                    })
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(8)
                }
                .padding(.horizontal)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemGray6)))
                .padding(.horizontal)
                .padding(.vertical, 4)

                Divider()

                // MARK: - Main content
                ZStack {
                    if viewModel.isLoading {
                        ProgressView("Searching...")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.ultraThinMaterial)
                            .cornerRadius(12)
                            .padding()
                    }

                    if isMapView {
                        mapView
                    } else {
                        listView
                    }

                    permissionOverlay
                }
            }
            .edgesIgnoringSafeArea(.bottom)
            .sheet(item: $selectedRestaurant) { restaurant in
                RestaurantDetailView(restaurant: restaurant)
                    .environmentObject(favoritesManager)
                    .environmentObject(authVM)
            }
            .toolbar {
                // MARK: - Login / Logout Button
                ToolbarItem(placement: .topBarTrailing) {
                    if let user = authVM.user {
                        Menu {
                            Button("Logout", role: .destructive) {
                                authVM.logout()
                            }
                        } label: {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.title2)
                        }
                        .accessibilityLabel("Logged in as \(user.email ?? "User")")
                    } else {
                        Button {
                            showingLogin.toggle()
                        } label: {
                            Image(systemName: "person.circle")
                                .font(.title2)
                        }
                        .accessibilityLabel("Login or Register")
                    }
                }
            }
            .sheet(isPresented: $showingLogin) {
                LoginView()
                    .environmentObject(authVM)
            }
            // MARK: - Refresh view when user logs out
            .onReceive(authVM.$user) { _ in
                viewModel.objectWillChange.send()
            }
        }
    }

    // MARK: - Map View
    private var mapView: some View {
        ZStack(alignment: .bottomTrailing) {
            Map(
                coordinateRegion: $region,
                interactionModes: .all,
                showsUserLocation: true,
                annotationItems: viewModel.filteredRestaurants
            ) { restaurant in
                MapAnnotation(coordinate: restaurant.coordinate) {
                    Button(action: { selectedRestaurant = restaurant }) {
                        VStack(spacing: 2) {
                            Image(systemName: (authVM.user != nil && favoritesManager.isFavorite(restaurant)) ? "heart.circle.fill" : "mappin.circle.fill")
                                .font(.title3)
                                .foregroundColor(.red)
                                .shadow(radius: 2)
                            Text(restaurant.name)
                                .font(.caption2)
                                .fixedSize()
                        }
                    }
                }
            }
            .onAppear {
                viewModel.requestLocationPermission()
            }
            .onReceive(viewModel.$userCoordinate) { coordinate in
                guard let userLocation = coordinate, !isMapDragged else { return }
                DispatchQueue.main.async {
                    withAnimation {
                        region.center = userLocation
                    }
                }
            }
            .gesture(DragGesture().onChanged { _ in
                isMapDragged = true
            })

            // MARK: - Recenter Button
            if isMapDragged {
                Button(action: {
                    if let coord = viewModel.userCoordinate {
                        withAnimation {
                            region.center = coord
                            isMapDragged = false
                        }
                    }
                }) {
                    Image(systemName: "location.circle.fill")
                        .font(.system(size: 30))
                        .foregroundColor(.blue)
                        .padding(12)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                        .shadow(radius: 4)
                        .padding()
                }
                .accessibilityLabel("Recenter map on your location")
            }
        }
    }

    // MARK: - List View
    private var listView: some View {
        List(viewModel.filteredRestaurants) { restaurant in
            Button(action: { selectedRestaurant = restaurant }) {
                HStack(spacing: 12) {

                    if let photoRef = restaurant.photoReference,
                       let url = GooglePlacesService.shared.fetchPhotoURL(from: photoRef) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                                    .frame(width: 60, height: 60)
                                    .background(Color.gray.opacity(0.2))
                                    .cornerRadius(8)
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 60, height: 60)
                                    .clipped()
                                    .cornerRadius(8)
                            case .failure:
                                Color.gray.frame(width: 60, height: 60).cornerRadius(8)
                            @unknown default:
                                EmptyView()
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(restaurant.name)
                            .font(.headline)
                        if let category = restaurant.category {
                            Text(category)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        if let rating = restaurant.rating {
                            Text(String(format: "%.1f ★", rating))
                                .font(.subheadline)
                                .foregroundColor(.yellow)
                        }
                        if let address = restaurant.address {
                            Text(address)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                    }

                    Spacer()

                    if authVM.user != nil && favoritesManager.isFavorite(restaurant) {
                        Image(systemName: "heart.fill")
                            .foregroundColor(.red)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(PlainListStyle())
        .onReceive(favoritesManager.$favorites) { _ in
            viewModel.objectWillChange.send()
        }
    }

    // MARK: - Permission overlay view
    @ViewBuilder
    private var permissionOverlay: some View {
        switch viewModel.locationStatus {
        case .notDetermined:
            VStack {
                Text("Allow access to your location to see nearby restaurants.")
                    .multilineTextAlignment(.center)
                    .padding()
                Button(action: { viewModel.requestLocationPermission() }) {
                    Text("Allow Location")
                        .bold()
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.blue))
                        .foregroundColor(.white)
                }
            }
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(12)
            .padding(.top, 30)

        case .denied, .restricted:
            VStack(spacing: 12) {
                Text("Location access is disabled. Open settings to allow location access for Restaurant Finder.")
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.blue))
                .foregroundColor(.white)
            }
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(12)
            .padding(.top, 30)

        default:
            EmptyView()
        }
    }
}












//import SwiftUI
//import MapKit
//
//struct HomeView: View {
//    @StateObject private var viewModel = HomeViewModel()
//    @StateObject private var favoritesManager = FavoritesManager.shared
//    @EnvironmentObject var authVM: AuthViewModel
//
//    @State private var region = MKCoordinateRegion(
//        center: CLLocationCoordinate2D(latitude: 37.3349, longitude: -122.009020),
//        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
//    )
//    @State private var selectedRestaurant: Restaurant?
//    @State private var isMapView: Bool = true
//    @State private var showingLogin: Bool = false
//    @State private var isMapDragged: Bool = false
//    @Environment(\.openURL) private var openURL
//
//    var body: some View {
//        NavigationStack {
//            VStack(spacing: 0) {
//
//                // MARK: - Map/List Toggle
//                Picker("View Mode", selection: $isMapView) {
//                    Text("Map").tag(true)
//                    Text("List").tag(false)
//                }
//                .pickerStyle(SegmentedPickerStyle())
//                .padding(.horizontal)
//                .padding(.top, 8)
//
//                // MARK: - Search Bar
//                HStack {
//                    Image(systemName: "magnifyingglass")
//                    TextField("Search restaurants or address...", text: $viewModel.searchQuery, onCommit: {
//                        viewModel.performTextSearch(query: viewModel.searchQuery)
//                    })
//                    .textFieldStyle(PlainTextFieldStyle())
//                    .padding(8)
//                }
//                .padding(.horizontal)
//                .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemGray6)))
//                .padding(.horizontal)
//                .padding(.vertical, 4)
//
//                Divider()
//
//                // MARK: - Main content
//                ZStack {
//                    if viewModel.isLoading {
//                        ProgressView("Searching...")
//                            .frame(maxWidth: .infinity)
//                            .padding()
//                            .background(.ultraThinMaterial)
//                            .cornerRadius(12)
//                            .padding()
//                    }
//
//                    if isMapView {
//                        mapView
//                    } else {
//                        listView
//                    }
//
//                    permissionOverlay
//                }
//            }
//            .edgesIgnoringSafeArea(.bottom)
//            .sheet(item: $selectedRestaurant) { restaurant in
//                RestaurantDetailView(restaurant: restaurant)
//                    .environmentObject(favoritesManager)
//                    .environmentObject(authVM)
//            }
//            .toolbar {
//                // MARK: - Login / Logout Button
//                ToolbarItem(placement: .topBarTrailing) {
//                    if let user = authVM.user {
//                        Menu {
//                            Button("Logout", role: .destructive) {
//                                authVM.logout()
//                            }
//                        } label: {
//                            Image(systemName: "person.crop.circle.fill")
//                                .font(.title2)
//                        }
//                        .accessibilityLabel("Logged in as \(user.email ?? "User")")
//                    } else {
//                        Button {
//                            showingLogin.toggle()
//                        } label: {
//                            Image(systemName: "person.circle")
//                                .font(.title2)
//                        }
//                        .accessibilityLabel("Login or Register")
//                    }
//                }
//            }
//            .sheet(isPresented: $showingLogin) {
//                LoginView()
//                    .environmentObject(authVM)
//            }
//        }
//    }
//
//    // MARK: - Map View
//    private var mapView: some View {
//        ZStack(alignment: .bottomTrailing) {
//            Map(
//                coordinateRegion: $region,
//                interactionModes: .all,
//                showsUserLocation: true,
//                annotationItems: viewModel.filteredRestaurants
//            ) { restaurant in
//                MapAnnotation(coordinate: restaurant.coordinate) {
//                    Button(action: { selectedRestaurant = restaurant }) {
//                        VStack(spacing: 2) {
//                            Image(systemName: favoritesManager.isFavorite(restaurant) ? "heart.circle.fill" : "mappin.circle.fill")
//                                .font(.title3)
//                                .foregroundColor(.red)
//                                .shadow(radius: 2)
//                            Text(restaurant.name)
//                                .font(.caption2)
//                                .fixedSize()
//                        }
//                    }
//                }
//            }
//            .onAppear {
//                viewModel.requestLocationPermission()
//            }
//            .onReceive(viewModel.$userCoordinate) { coordinate in
//                guard let userLocation = coordinate, !isMapDragged else { return }
//                DispatchQueue.main.async {
//                    withAnimation {
//                        region.center = userLocation
//                    }
//                }
//            }
//            .gesture(DragGesture().onChanged { _ in
//                isMapDragged = true
//            })
//
//            // MARK: - Recenter Button
//            if isMapDragged {
//                Button(action: {
//                    if let coord = viewModel.userCoordinate {
//                        withAnimation {
//                            region.center = coord
//                            isMapDragged = false
//                        }
//                    }
//                }) {
//                    Image(systemName: "location.circle.fill")
//                        .font(.system(size: 30))
//                        .foregroundColor(.blue)
//                        .padding(12)
//                        .background(.ultraThinMaterial)
//                        .clipShape(Circle())
//                        .shadow(radius: 4)
//                        .padding()
//                }
//                .accessibilityLabel("Recenter map on your location")
//            }
//        }
//    }
//
//    // MARK: - List View
//    private var listView: some View {
//        List(viewModel.filteredRestaurants) { restaurant in
//            Button(action: { selectedRestaurant = restaurant }) {
//                HStack(spacing: 12) {
//
//                    if let photoRef = restaurant.photoReference,
//                       let url = GooglePlacesService.shared.fetchPhotoURL(from: photoRef) {
//                        AsyncImage(url: url) { phase in
//                            switch phase {
//                            case .empty:
//                                ProgressView()
//                                    .frame(width: 60, height: 60)
//                                    .background(Color.gray.opacity(0.2))
//                                    .cornerRadius(8)
//                            case .success(let image):
//                                image
//                                    .resizable()
//                                    .scaledToFill()
//                                    .frame(width: 60, height: 60)
//                                    .clipped()
//                                    .cornerRadius(8)
//                            case .failure:
//                                Color.gray.frame(width: 60, height: 60).cornerRadius(8)
//                            @unknown default:
//                                EmptyView()
//                            }
//                        }
//                    }
//
//                    VStack(alignment: .leading, spacing: 4) {
//                        Text(restaurant.name)
//                            .font(.headline)
//                        if let category = restaurant.category {
//                            Text(category)
//                                .font(.subheadline)
//                                .foregroundColor(.secondary)
//                        }
//                        if let rating = restaurant.rating {
//                            Text(String(format: "%.1f ★", rating))
//                                .font(.subheadline)
//                                .foregroundColor(.yellow)
//                        }
//                        if let address = restaurant.address {
//                            Text(address)
//                                .font(.caption)
//                                .foregroundColor(.secondary)
//                                .lineLimit(2)
//                        }
//                    }
//
//                    Spacer()
//
//                    if favoritesManager.isFavorite(restaurant) {
//                        Image(systemName: "heart.fill")
//                            .foregroundColor(.red)
//                    }
//                }
//                .padding(.vertical, 4)
//            }
//        }
//        .listStyle(PlainListStyle())
//        .onReceive(favoritesManager.$favorites) { _ in
//            viewModel.objectWillChange.send()
//        }
//    }
//
//    // MARK: - Permission overlay view
//    @ViewBuilder
//    private var permissionOverlay: some View {
//        switch viewModel.locationStatus {
//        case .notDetermined:
//            VStack {
//                Text("Allow access to your location to see nearby restaurants.")
//                    .multilineTextAlignment(.center)
//                    .padding()
//                Button(action: { viewModel.requestLocationPermission() }) {
//                    Text("Allow Location")
//                        .bold()
//                        .padding(.horizontal, 20)
//                        .padding(.vertical, 10)
//                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.blue))
//                        .foregroundColor(.white)
//                }
//            }
//            .padding()
//            .background(.ultraThinMaterial)
//            .cornerRadius(12)
//            .padding(.top, 30)
//
//        case .denied, .restricted:
//            VStack(spacing: 12) {
//                Text("Location access is disabled. Open settings to allow location access for Restaurant Finder.")
//                    .multilineTextAlignment(.center)
//                    .padding(.horizontal)
//                Button("Open Settings") {
//                    if let url = URL(string: UIApplication.openSettingsURLString) {
//                        openURL(url)
//                    }
//                }
//                .padding(.vertical, 8)
//                .padding(.horizontal, 16)
//                .background(RoundedRectangle(cornerRadius: 8).fill(Color.blue))
//                .foregroundColor(.white)
//            }
//            .padding()
//            .background(.ultraThinMaterial)
//            .cornerRadius(12)
//            .padding(.top, 30)
//
//        default:
//            EmptyView()
//        }
//    }
//}









