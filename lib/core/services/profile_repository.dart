import 'package:flutter/foundation.dart';

import 'key_value_store.dart';

/// Candidate-supplied academic and professional profile.
///
/// Every field starts empty; nothing is inferred or pre-filled.
@immutable
class UserProfile {
  const UserProfile({
    this.fullName = '',
    this.targetRole = '',
    this.college = '',
    this.degree,
    this.branch = '',
    this.academicYear,
    this.graduationYear,
    this.skills = const [],
    this.introduction = '',
  });

  factory UserProfile.fromJson(Map<String, Object?> json) {
    final skills = json['skills'];
    return UserProfile(
      fullName: _text(json['fullName']) ?? '',
      targetRole: _text(json['targetRole']) ?? '',
      college: _text(json['college']) ?? '',
      degree: _text(json['degree']),
      branch: _text(json['branch']) ?? '',
      academicYear: _text(json['academicYear']),
      graduationYear: switch (json['graduationYear']) {
        final int year => year,
        _ => null,
      },
      skills: skills is List
          ? List.unmodifiable(skills.whereType<String>())
          : const [],
      introduction: _text(json['introduction']) ?? '',
    );
  }

  static String? _text(Object? value) => value is String ? value : null;

  final String fullName;
  final String targetRole;
  final String college;
  final String? degree;
  final String branch;
  final String? academicYear;
  final int? graduationYear;
  final List<String> skills;
  final String introduction;

  bool get isEmpty => this == const UserProfile();

  bool get hasAcademicDetails =>
      college.isNotEmpty ||
      degree != null ||
      branch.isNotEmpty ||
      academicYear != null ||
      graduationYear != null;

  List<String> get _nameParts => fullName
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList(growable: false);

  String get firstName => _nameParts.isEmpty ? '' : _nameParts.first;

  /// Up to two initials, or empty until a name is provided.
  String get initials {
    final parts = _nameParts;
    if (parts.isEmpty) return '';
    final first = _leadingCharacter(parts.first);
    if (parts.length == 1) return first;
    return '$first${_leadingCharacter(parts.last)}';
  }

  static String _leadingCharacter(String word) =>
      String.fromCharCode(word.runes.first).toUpperCase();

  Map<String, Object?> toJson() => {
    'fullName': fullName,
    'targetRole': targetRole,
    'college': college,
    'degree': degree,
    'branch': branch,
    'academicYear': academicYear,
    'graduationYear': graduationYear,
    'skills': skills,
    'introduction': introduction,
  };

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.fullName == fullName &&
      other.targetRole == targetRole &&
      other.college == college &&
      other.degree == degree &&
      other.branch == branch &&
      other.academicYear == academicYear &&
      other.graduationYear == graduationYear &&
      listEquals(other.skills, skills) &&
      other.introduction == introduction;

  @override
  int get hashCode => Object.hash(
    fullName,
    targetRole,
    college,
    degree,
    branch,
    academicYear,
    graduationYear,
    Object.hashAll(skills),
    introduction,
  );
}

/// Contract for loading and storing the candidate's profile.
abstract interface class ProfileRepository {
  /// Whether saved profiles survive an app restart.
  bool get isPersistent;

  /// Returns an empty [UserProfile] when nothing has been saved.
  Future<UserProfile> loadProfile();

  Future<void> saveProfile(UserProfile profile);

  Future<void> clearProfile();
}

/// [ProfileRepository] storing the profile as JSON in a [KeyValueStore].
class LocalProfileRepository implements ProfileRepository {
  const LocalProfileRepository(this._store);

  static const String storageKey = 'voxora.profile';

  final KeyValueStore _store;

  @override
  bool get isPersistent => _store.isPersistent;

  @override
  Future<UserProfile> loadProfile() async {
    final json = await _store.readJson(storageKey);
    return json == null ? const UserProfile() : UserProfile.fromJson(json);
  }

  @override
  Future<void> saveProfile(UserProfile profile) =>
      _store.writeJson(storageKey, profile.toJson());

  @override
  Future<void> clearProfile() => _store.remove(storageKey);
}
