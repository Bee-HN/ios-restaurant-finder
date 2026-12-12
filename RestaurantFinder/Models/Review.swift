//
//  Review.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/11/25.
//

import Foundation
import FirebaseFirestore

struct Review: Identifiable, Codable {
    @DocumentID var id: String?
    var userId: String
    var userName: String
    var rating: Double
    var comment: String
    var timestamp: Date
}
