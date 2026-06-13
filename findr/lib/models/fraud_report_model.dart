import 'package:cloud_firestore/cloud_firestore.dart';

class FraudReportModel {
  final String reportId;
  final String claimId;
  final String itemId;
  final String reportedBy;
  final String reportedUser;
  final String reason;
  final String description;
  final Timestamp createdAt;

  FraudReportModel({
    required this.reportId,
    required this.claimId,
    required this.itemId,
    required this.reportedBy,
    required this.reportedUser,
    required this.reason,
    this.description = '',
    Timestamp? createdAt,
  }) : createdAt = createdAt ?? Timestamp.now();

  factory FraudReportModel.fromJson(Map<String, dynamic> json) {
    return FraudReportModel(
      reportId: json['reportId'] ?? '',
      claimId: json['claimId'] ?? '',
      itemId: json['itemId'] ?? '',
      reportedBy: json['reportedBy'] ?? '',
      reportedUser: json['reportedUser'] ?? '',
      reason: json['reason'] ?? '',
      description: json['description'] ?? '',
      createdAt: json['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reportId': reportId,
      'claimId': claimId,
      'itemId': itemId,
      'reportedBy': reportedBy,
      'reportedUser': reportedUser,
      'reason': reason,
      'description': description,
      'createdAt': createdAt,
    };
  }
}
