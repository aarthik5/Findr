import 'package:cloud_firestore/cloud_firestore.dart';

class ClaimModel {
  final String claimId;
  final String itemId;
  final String finderId;
  final String claimantId;
  final String claimantName;
  final String description;
  final String otp;
  final String status; // pending, approved, rejected, completed, fraud_reported
  final bool otpVerified;
  final bool idCardVerified;
  final bool nameVerified;
  final bool faceVerified;
  final bool allChecksPassed;
  final Timestamp? expiresAt;
  final Timestamp createdAt;

  ClaimModel({
    required this.claimId,
    required this.itemId,
    required this.finderId,
    required this.claimantId,
    required this.claimantName,
    required this.description,
    this.otp = '',
    this.status = 'pending',
    this.otpVerified = false,
    this.idCardVerified = false,
    this.nameVerified = false,
    this.faceVerified = false,
    this.allChecksPassed = false,
    this.expiresAt,
    Timestamp? createdAt,
  }) : createdAt = createdAt ?? Timestamp.now();

  factory ClaimModel.fromJson(Map<String, dynamic> json) {
    return ClaimModel(
      claimId: json['claimId'] ?? '',
      itemId: json['itemId'] ?? '',
      finderId: json['finderId'] ?? '',
      claimantId: json['claimantId'] ?? '',
      claimantName: json['claimantName'] ?? '',
      description: json['description'] ?? '',
      otp: json['otp'] ?? '',
      status: json['status'] ?? 'pending',
      otpVerified: json['otpVerified'] ?? false,
      idCardVerified: json['idCardVerified'] ?? false,
      nameVerified: json['nameVerified'] ?? false,
      faceVerified: json['faceVerified'] ?? false,
      allChecksPassed: json['allChecksPassed'] ?? false,
      expiresAt: json['expiresAt'],
      createdAt: json['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'claimId': claimId,
      'itemId': itemId,
      'finderId': finderId,
      'claimantId': claimantId,
      'claimantName': claimantName,
      'description': description,
      'otp': otp,
      'status': status,
      'otpVerified': otpVerified,
      'idCardVerified': idCardVerified,
      'nameVerified': nameVerified,
      'faceVerified': faceVerified,
      'allChecksPassed': allChecksPassed,
      'expiresAt': expiresAt,
      'createdAt': createdAt,
    };
  }

  ClaimModel copyWith({
    String? claimId,
    String? itemId,
    String? finderId,
    String? claimantId,
    String? claimantName,
    String? description,
    String? otp,
    String? status,
    bool? otpVerified,
    bool? idCardVerified,
    bool? nameVerified,
    bool? faceVerified,
    bool? allChecksPassed,
    Timestamp? expiresAt,
    Timestamp? createdAt,
  }) {
    return ClaimModel(
      claimId: claimId ?? this.claimId,
      itemId: itemId ?? this.itemId,
      finderId: finderId ?? this.finderId,
      claimantId: claimantId ?? this.claimantId,
      claimantName: claimantName ?? this.claimantName,
      description: description ?? this.description,
      otp: otp ?? this.otp,
      status: status ?? this.status,
      otpVerified: otpVerified ?? this.otpVerified,
      idCardVerified: idCardVerified ?? this.idCardVerified,
      nameVerified: nameVerified ?? this.nameVerified,
      faceVerified: faceVerified ?? this.faceVerified,
      allChecksPassed: allChecksPassed ?? this.allChecksPassed,
      expiresAt: expiresAt ?? this.expiresAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
