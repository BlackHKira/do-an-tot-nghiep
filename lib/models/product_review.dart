// lib/models/product_review.dart
// Đánh giá sản phẩm — map subcollection `products/{productId}/reviews/{reviewId}`.

import 'package:cloud_firestore/cloud_firestore.dart';

class ProductReview {
  final String id;
  final String productId;
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final DateTime? createdAt;

  const ProductReview({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  factory ProductReview.fromFirestore(
    String id,
    String productId,
    Map<String, dynamic> data,
  ) {
    final rawCreated = data['created_at'];
    DateTime? createdAt;
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    } else if (rawCreated is DateTime) {
      createdAt = rawCreated;
    }

    final rawRating = (data['rating'] as num?)?.toInt() ?? 5;
    final clampedRating = rawRating.clamp(1, 5);

    return ProductReview(
      id: id,
      productId: productId,
      userId: data['user_id'] as String? ?? '',
      userName: (data['user_name'] as String? ?? 'Khách hàng').trim(),
      rating: clampedRating,
      comment: (data['comment'] as String? ?? '').trim(),
      createdAt: createdAt,
    );
  }

  static Map<String, dynamic> toCreateMap({
    required String userId,
    required String userName,
    required int rating,
    required String comment,
  }) {
    final cleanName = userName.trim();
    final safeName = cleanName.isEmpty
        ? 'Khách hàng'
        : (cleanName.length > 80 ? cleanName.substring(0, 80) : cleanName);
    return <String, dynamic>{
      'user_id': userId,
      'user_name': safeName,
      'rating': rating.clamp(1, 5),
      'comment': comment.trim(),
      'created_at': FieldValue.serverTimestamp(),
    };
  }
}
