import 'package:equatable/equatable.dart';

class ProfileEntity extends Equatable {
  final String id;
  final String email;
  final List<String> interests;
  final String? gender;
  final String? ageRange;
  final String? fullName;
  final String? phone;
  final String? deliveryArea;
  final String? address;

  const ProfileEntity({
    required this.id,
    required this.email,
    this.interests = const [],
    this.gender,
    this.ageRange,
    this.fullName,
    this.phone,
    this.deliveryArea,
    this.address,
  });

  @override
  List<Object?> get props => [
        id,
        email,
        interests,
        gender,
        ageRange,
        fullName,
        phone,
        deliveryArea,
        address,
      ];

  bool get hasInterests => interests.length == 4;

  bool get hasGender => gender != null && gender!.trim().isNotEmpty;

  bool get hasAgeRange => ageRange != null && ageRange!.trim().isNotEmpty;

  /// True when interests, gender, or age still need to be collected.
  bool get isIncomplete => !hasInterests || !hasGender || !hasAgeRange;
}
