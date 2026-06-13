import 'package:cloud_firestore/cloud_firestore.dart';

class RatingModel {
  final String ratingId;
  final String raterId;
  final String ratedId;
  final String itemId;
  final double score;
  final String review;
  final Timestamp createdAt;

  RatingModel({
    required this.ratingId,
    required this.raterId,
    required this.ratedId,
    required this.itemId,
    required this.score,
    this.review = '',
    Timestamp? createdAt,
  }) : createdAt = createdAt ?? Timestamp.now();

  factory RatingModel.fromJson(Map<String, dynamic> json) {
    return RatingModel(
      ratingId: json['ratingId'] ?? '',
      raterId: json['raterId'] ?? '',
      ratedId: json['ratedId'] ?? '',
      itemId: json['itemId'] ?? '',
      score: (json['score'] ?? 0.0).toDouble(),
      review: json['review'] ?? '',
      createdAt: json['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ratingId': ratingId,
      'raterId': raterId,
      'ratedId': ratedId,
      'itemId': itemId,
      'score': score,
      'review': review,
      'createdAt': createdAt,
    };
  }
}
