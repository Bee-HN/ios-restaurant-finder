//
//  RestaurantDetailView.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/10/25.
//
import SwiftUI
import MapKit

struct RestaurantDetailView: View {
    let restaurant: Restaurant
    @EnvironmentObject var favoritesManager: FavoritesManager
    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var reviewManager = ReviewManager()

    @State private var isFavorite: Bool = false
    @State private var rating: Double = 3
    @State private var comment: String = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {

                // MARK: - Photo
                if let photoRef = restaurant.photoReference,
                   let url = GooglePlacesService.shared.fetchPhotoURL(from: photoRef) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .empty:
                            ProgressView()
                                .frame(height: 160)
                                .frame(maxWidth: .infinity)
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(12)
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(height: 160)
                                .frame(maxWidth: .infinity)
                                .clipped()
                                .cornerRadius(12)
                        case .failure:
                            Color.gray
                                .frame(height: 160)
                                .frame(maxWidth: .infinity)
                                .cornerRadius(12)
                        @unknown default:
                            EmptyView()
                        }
                    }
                    .padding(.horizontal)
                }

                // MARK: - Restaurant Info
                Text(restaurant.name)
                    .font(.title2)
                    .bold()
                    .multilineTextAlignment(.center)

                HStack(spacing: 12) {
                    if let category = restaurant.category {
                        Label(category, systemImage: "fork.knife")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    if let rating = restaurant.rating {
                        Label(String(format: "%.1f ★", rating), systemImage: "star.fill")
                            .font(.subheadline)
                            .foregroundColor(.yellow)
                    }
                }

                if let address = restaurant.address {
                    HStack {
                        Image(systemName: "mappin.and.ellipse")
                        Text(address)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let openNow = restaurant.openNow {
                    HStack {
                        Image(systemName: openNow ? "clock.fill" : "clock")
                            .foregroundColor(openNow ? .green : .red)
                        Text(openNow ? "Open Now" : "Closed")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Divider()

                // MARK: - Buttons
                VStack(spacing: 12) {
                    Button(action: openInMaps) {
                        Label("Get Directions", systemImage: "map")
                            .bold()
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                            .padding(.horizontal)
                    }

                    if authVM.user != nil {
                        Button {
                            Task {
                                if isFavorite {
                                    await favoritesManager.removeFavorite(restaurant)
                                    isFavorite = false
                                } else {
                                    await favoritesManager.addFavorite(restaurant)
                                    isFavorite = true
                                }
                            }
                        } label: {
                            Label(
                                isFavorite ? "Remove from Favorites" : "Save as Favorite",
                                systemImage: isFavorite ? "heart.fill" : "heart"
                            )
                            .bold()
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(isFavorite ? Color.red : Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                            .padding(.horizontal)
                        }
                    }
                }

                Divider().padding(.vertical)

                // MARK: - Add Review
                if authVM.user != nil {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Leave a Review")
                            .font(.headline)

                        HStack {
                            Text("Rating:")
                            Slider(value: $rating, in: 1...5, step: 0.5)
                            Text(String(format: "%.1f ★", rating))
                                .foregroundColor(.yellow)
                        }

                        TextField("Write a comment...", text: $comment, axis: .vertical)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .lineLimit(3)

                        Button("Submit Review") {
                            if let user = authVM.user {
                                Task {
                                    let review = Review(
                                        userId: user.uid,
                                        userName: user.displayName ?? "Anonymous",
                                        rating: rating,
                                        comment: comment,
                                        timestamp: Date()
                                    )
                                    await reviewManager.addReview(for: restaurant.id, review: review)
                                    comment = ""
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }

                Divider()

                // MARK: - Display Reviews
                VStack(alignment: .leading, spacing: 8) {
                    Text("User Reviews")
                        .font(.headline)

                    ForEach(reviewManager.reviews) { review in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(review.userName).bold()
                                Spacer()
                                Text(String(format: "%.1f ★", review.rating))
                                    .foregroundColor(.yellow)
                            }
                            Text(review.comment)
                                .font(.subheadline)
                            Text(review.timestamp, style: .date)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Divider()
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .navigationTitle(restaurant.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            isFavorite = favoritesManager.isFavorite(restaurant)
            Task {
                await reviewManager.fetchReviews(for: restaurant.id)
            }
        }
    }

    private func openInMaps() {
        let placemark = MKPlacemark(coordinate: restaurant.coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = restaurant.name
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
        ])
    }
}



