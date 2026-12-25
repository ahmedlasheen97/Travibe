import 'package:flutter/foundation.dart';
import 'package:travibe/l10n/l10n.dart';

@immutable
class BuddiesFilters {
  BuddiesFilters({
    Iterable<String> gender = const [],
    Iterable<String> nationality = const [],
    Iterable<String> languages = const [],
    Iterable<String> interests = const [],
    Iterable<String> travelStyles = const [],
  }) : gender = Set.unmodifiable(gender),
       nationality = Set.unmodifiable(nationality),
       languages = Set.unmodifiable(languages),
       interests = Set.unmodifiable(interests),
       travelStyles = Set.unmodifiable(travelStyles) {
    if (this.gender.any((value) => !{'male', 'female'}.contains(value)) ||
        this.nationality.any(
          (value) => !RegExp(r'^[A-Z]{2}$').hasMatch(value),
        ) ||
        [
          ...this.languages,
          ...this.interests,
          ...this.travelStyles,
        ].any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Invalid discovery filters');
    }
  }
  final Set<String> gender, nationality, languages, interests, travelStyles;

  /// Number of selected values; shown as the Filters button badge.
  int get activeCount =>
      gender.length +
      nationality.length +
      languages.length +
      interests.length +
      travelStyles.length;
  Map<String, dynamic> toQuery() => {
    if (gender.isNotEmpty) 'gender[]': gender.toList(),
    if (nationality.isNotEmpty) 'nationality[]': nationality.toList(),
    if (languages.isNotEmpty) 'languages[]': languages.toList(),
    if (interests.isNotEmpty) 'interests[]': interests.toList(),
    if (travelStyles.isNotEmpty) 'travel_styles[]': travelStyles.toList(),
  };
  @override
  bool operator ==(Object other) =>
      other is BuddiesFilters &&
      setEquals(gender, other.gender) &&
      setEquals(nationality, other.nationality) &&
      setEquals(languages, other.languages) &&
      setEquals(interests, other.interests) &&
      setEquals(travelStyles, other.travelStyles);
  @override
  int get hashCode => Object.hashAll([
    Object.hashAllUnordered(gender),
    Object.hashAllUnordered(nationality),
    Object.hashAllUnordered(languages),
    Object.hashAllUnordered(interests),
    Object.hashAllUnordered(travelStyles),
  ]);
}

enum BuddiesListing {
  city('in-your-city'),
  interests('with-same-interests');

  const BuddiesListing(this.path);
  final String path;
  String get title => switch (this) {
    city => L10n.current.inYourCity,
    interests => L10n.current.withSameInterests,
  };
  String get endpoint => 'buddies/$path';
}
