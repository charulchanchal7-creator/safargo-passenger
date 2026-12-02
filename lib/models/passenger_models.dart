import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum VehicleCategory { eRickshaw, auto, bike, cab }

extension VehicleCategoryDb on VehicleCategory {
  String get dbKey {
    switch (this) {
      case VehicleCategory.eRickshaw:
        return 'e_rickshaw';
      case VehicleCategory.auto:
        return 'auto';
      case VehicleCategory.bike:
        return 'bike';
      case VehicleCategory.cab:
        return 'cab';
    }
  }

  String get displayName {
    switch (this) {
      case VehicleCategory.eRickshaw:
        return 'E-Rickshaw';
      case VehicleCategory.auto:
        return 'Auto';
      case VehicleCategory.bike:
        return 'Bike';
      case VehicleCategory.cab:
        return 'Mini Cab';
    }
  }

  IconData get icon {
    switch (this) {
      case VehicleCategory.eRickshaw:
        return Icons.electric_rickshaw;
      case VehicleCategory.auto:
        return Icons.local_taxi;
      case VehicleCategory.bike:
        return Icons.two_wheeler;
      case VehicleCategory.cab:
        return Icons.directions_car;
    }
  }

  String get svgAsset {
    switch (this) {
      case VehicleCategory.eRickshaw:
        return 'assets/images/service_erickshaw.svg';
      case VehicleCategory.auto:
        return 'assets/images/service_auto.svg';
      case VehicleCategory.bike:
        return 'assets/images/service_bike.svg';
      case VehicleCategory.cab:
        return 'assets/images/service_cab.svg';
    }
  }

  static VehicleCategory fromDb(String raw) {
    switch (raw) {
      case 'e_rickshaw':
        return VehicleCategory.eRickshaw;
      case 'auto':
        return VehicleCategory.auto;
      case 'bike':
        return VehicleCategory.bike;
      case 'cab':
        return VehicleCategory.cab;
      default:
        return VehicleCategory.eRickshaw;
    }
  }
}

class SavedPlace {
  final String name;
  final String area;
  final double lat;
  final double lng;

  const SavedPlace({
    required this.name,
    required this.area,
    required this.lat,
    required this.lng,
  });

  LatLng get point => LatLng(lat, lng);

  Map<String, dynamic> toJson() => {
        'name': name,
        'area': area,
        'lat': lat,
        'lng': lng,
      };

  factory SavedPlace.fromJson(Map<String, dynamic> json) => SavedPlace(
        name: (json['name'] ?? '').toString(),
        area: (json['area'] ?? '').toString(),
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
      );
}

class PricingRule {
  final VehicleCategory category;
  final int baseFare;
  final int perKmRate;
  final int platformFee;
  final int commissionPercent;
  final double surgeMultiplier;

  const PricingRule({
    required this.category,
    required this.baseFare,
    required this.perKmRate,
    required this.platformFee,
    required this.commissionPercent,
    required this.surgeMultiplier,
  });

  factory PricingRule.fromJson(Map<String, dynamic> json) {
    return PricingRule(
      category: VehicleCategoryDb.fromDb((json['vehicle_category'] ?? '').toString()),
      baseFare: (json['base_fare'] as num).toInt(),
      perKmRate: (json['per_km_rate'] as num).toInt(),
      platformFee: (json['platform_fee'] as num? ?? 0).toInt(),
      commissionPercent: (json['commission_percent'] as num? ?? 12).toInt(),
      surgeMultiplier: (json['surge_multiplier'] as num? ?? 1.0).toDouble(),
    );
  }

  int estimateFare(double distanceKm, {bool isSharedERickshaw = false}) {
    final raw = ((baseFare + (distanceKm * perKmRate)) * surgeMultiplier) + platformFee;
    final adjusted = (category == VehicleCategory.eRickshaw && isSharedERickshaw)
        ? raw * 0.65
        : raw;
    return adjusted.round().clamp(10, 10000);
  }
}

class FreeCaptainMarker {
  final String id;
  final VehicleCategory category;
  final LatLng location;
  final String vehicleNumber;
  final String vehicleModel;
  final double rating;
  final String name;
  final String phone;
  final String profilePhotoUrl;

  const FreeCaptainMarker({
    required this.id,
    required this.category,
    required this.location,
    required this.vehicleNumber,
    required this.vehicleModel,
    required this.rating,
    required this.name,
    required this.phone,
    this.profilePhotoUrl = '',
  });
}

class PassengerProfile {
  final String id;
  final String phone;
  final String fullName;
  final String gender;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final int walletBalance;
  final double rating;
  final String referralCode;
  final int coins;

  const PassengerProfile({
    required this.id,
    required this.phone,
    required this.fullName,
    required this.gender,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.walletBalance,
    required this.rating,
    required this.referralCode,
    required this.coins,
  });

  factory PassengerProfile.fromJson(Map<String, dynamic> json) {
    return PassengerProfile(
      id: json['id'].toString(),
      phone: (json['phone'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      gender: (json['gender'] ?? 'prefer_not_to_say').toString(),
      emergencyContactName: (json['emergency_contact_name'] ?? '').toString(),
      emergencyContactPhone: (json['emergency_contact_phone'] ?? '').toString(),
      walletBalance: (json['wallet_balance'] as num? ?? 0).toInt(),
      rating: (json['rating'] as num? ?? 5.0).toDouble(),
      referralCode: (json['referral_code'] ?? 'GT50').toString(),
      coins: (json['coins'] as num? ?? 0).toInt(),
    );
  }
}

class LiveRide {
  final String id;
  final String rideCode;
  final String? captainId;
  final VehicleCategory category;
  final String pickupName;
  final LatLng pickupLatLng;
  final String dropName;
  final LatLng dropLatLng;
  final double distanceKm;
  final double? actualDistanceKm;
  final int extraKmFare;
  final int finalFare;
  final String paymentMethod;
  final String paymentStatus;
  final String otp;
  final String dropOtp;
  final String status;
  final bool passengerConfirmed;
  final DateTime? acceptedAt;
  final DateTime? scheduledFor;
  final String riderName;
  final String riderPhone;
  final List<Map<String, dynamic>> quickChat;
  final int? passengerRating;
  final bool sosTriggered;
  final FreeCaptainMarker? assignedCaptain;

  const LiveRide({
    required this.id,
    required this.rideCode,
    required this.captainId,
    required this.category,
    required this.pickupName,
    required this.pickupLatLng,
    required this.dropName,
    required this.dropLatLng,
    required this.distanceKm,
    this.actualDistanceKm,
    this.extraKmFare = 0,
    required this.finalFare,
    required this.paymentMethod,
    this.paymentStatus = 'pending',
    required this.otp,
    this.dropOtp = '',
    required this.status,
    this.passengerConfirmed = false,
    this.acceptedAt,
    this.scheduledFor,
    this.riderName = '',
    this.riderPhone = '',
    this.quickChat = const [],
    this.passengerRating,
    required this.sosTriggered,
    this.assignedCaptain,
  });

  bool get isActive =>
      status == 'searching' ||
      status == 'accepted' ||
      status == 'arriving' ||
      status == 'started';
}
