//
//  ReviewManager.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/11/25.
//

import Foundation
import FirebaseFirestore

@MainActor
final class ReviewManager: ObservableObject {
    @Published var reviews: [Review] = []
    private let db = Firestore.firestore()
    
    func fetchReviews(for placeId: String) async {
        do {
            let snapshot = try await db.collection("restaurants")
                .document(placeId)
                .collection("reviews")
                .order(by: "timestamp", descending: true)
                .getDocuments()
            
            self.reviews = snapshot.documents.compactMap { doc in
                try? doc.data(as: Review.self)
            }
        } catch {
            print("Failed to fetch reviews: \(error)")
        }
    }
    
    func addReview(for placeId: String, review: Review) async {
        do {
            try await db.collection("restaurants")
                .document(placeId)
                .collection("reviews")
                .addDocument(from: review)
            await fetchReviews(for: placeId)
        } catch {
            print("Failed to add review: \(error)")
        }
    }
}

