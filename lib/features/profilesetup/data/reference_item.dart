import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/l10n/l10n.dart';

enum ReferenceKind {
  languages('languages', 4),
  interests('interests', 6),
  travelStyles('travel-styles', 3);

  const ReferenceKind(this.path, this.limit);
  final String path;
  final int limit;
}

class ReferenceItem {
  static String get unavailableMessage =>
      L10n.current.referenceOptionsTemporarilyUnavailableTryAgain;
  const ReferenceItem({
    required this.slug,
    required this.name,
    required this.nameEn,
    required this.nameAr,
    this.status,
  });
  final String slug;
  final String name;
  final String nameEn;
  final String nameAr;
  final String? status;

  String label(String languageCode) {
    final localized = languageCode == 'ar'
        ? nameAr
        : languageCode == 'en'
        ? nameEn
        : name;
    return localized.isEmpty ? name : localized;
  }

  Map<String, dynamic> toJson() => {
    'slug': slug,
    'name': name,
    'name_en': nameEn,
    'name_ar': nameAr,
    'status': ?status,
  };

  factory ReferenceItem.fromJson(Map<String, dynamic> json) {
    for (final field in ['slug', 'name', 'name_en', 'name_ar']) {
      if (json[field] is! String || (json[field] as String).trim().isEmpty) {
        throw ApiError(message: L10n.current.invalidReferenceCatalogResponse);
      }
    }
    if (json['status'] != null && json['status'] is! String) {
      throw ApiError(message: L10n.current.invalidReferenceCatalogResponse);
    }
    return ReferenceItem(
      slug: json['slug'] as String,
      name: json['name'] as String,
      nameEn: json['name_en'] as String,
      nameAr: json['name_ar'] as String,
      status: json['status'] as String?,
    );
  }

  static List<ReferenceItem> parseCatalog(dynamic response) {
    if (response is Map &&
        response['data'] is Map &&
        (response['data'] as Map).containsKey('__PHP_Incomplete_Class_Name')) {
      // Verified live backend serialization failure, not a list of options.
      // No slug/label can be recovered from this object.
      throw ApiError(message: unavailableMessage);
    }
    if (response is! Map || response['data'] is! List) {
      throw ApiError(message: L10n.current.invalidReferenceCatalogResponse);
    }
    final items = <ReferenceItem>[];
    final slugs = <String>{};
    for (final raw in response['data'] as List) {
      if (raw is! Map) {
        throw ApiError(message: L10n.current.invalidReferenceCatalogResponse);
      }
      final item = ReferenceItem.fromJson(Map<String, dynamic>.from(raw));
      if (!slugs.add(item.slug)) {
        throw ApiError(message: L10n.current.duplicateReferenceCatalogValue);
      }
      items.add(item);
    }
    return List.unmodifiable(items);
  }
}

enum CatalogStatus { loading, loaded, failure }

class ReferenceCatalog {
  const ReferenceCatalog({
    this.status = CatalogStatus.loading,
    this.items = const [],
    this.error = '',
  });
  final CatalogStatus status;
  final List<ReferenceItem> items;
  final String error;
}
