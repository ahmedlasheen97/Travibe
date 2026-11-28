import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/reference/countries_repo.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_exceptions.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/features/profilesetup/data/username_availability_model.dart';
import 'package:travibe/features/profilesetup/data/reference_item.dart';
import 'package:travibe/features/profilesetup/data/profile_setup_result.dart';
import 'package:travibe/features/profilesetup/data/profile_identity_validation.dart';
import 'package:travibe/features/profile/data/profile_model.dart';

class ProfileSetupRepo {
  ProfileSetupRepo({
    ApiService? apiService,
    Future<SharedPreferences> Function()? preferences,
  }) : _apiService = apiService ?? ApiService(),
       _preferences = preferences ?? SharedPreferences.getInstance;
  final ApiService _apiService;
  final Future<SharedPreferences> Function() _preferences;
  final Map<ReferenceKind, List<ReferenceItem>> _catalogs = {};
  final Map<ReferenceKind, Set<String>> _saved = {
    for (final kind in ReferenceKind.values) kind: <String>{},
  };

  /// Device-wide key for the last catalog that loaded (public data, so it is
  /// not tied to the session).
  static String cacheKey(ReferenceKind kind) =>
      'reference_catalog_v1_${kind.path}';

  void clearSessionSelections() {
    for (final slugs in _saved.values) {
      slugs.clear();
    }
  }

  void restoreSelections(ProfileModel profile) {
    _saved[ReferenceKind.languages]!.addAll(
      profile.languageSelections.map((e) => e.slug),
    );
    _saved[ReferenceKind.interests]!.addAll(
      profile.interestSelections.map((e) => e.slug),
    );
    _saved[ReferenceKind.travelStyles]!.addAll(
      profile.travelStyleSelections.map((e) => e.slug),
    );
  }

  Future<List<ReferenceCountry>> loadCountries(String locale) =>
      CountriesRepo.shared.load(locale);

  /// `/reference/{kind}`, kept in memory for this repository. A successful
  /// response is also stored on the device; when the request fails (offline,
  /// server error, unreadable body) that stored copy is returned instead, and
  /// only without one does the original error surface.
  Future<List<ReferenceItem>> loadCatalog(ReferenceKind kind) async {
    if (_catalogs[kind] case final items?) return items;
    try {
      final items = ReferenceItem.parseCatalog(
        await _apiService.get('reference/${kind.path}'),
      );
      _catalogs[kind] = items;
      await _store(kind, items);
      return items;
    } catch (_) {
      final cached = await _cached(kind);
      if (cached == null) rethrow;
      return cached;
    }
  }

  Future<List<ReferenceItem>?> _cached(ReferenceKind kind) async {
    try {
      final raw = (await _preferences()).getString(cacheKey(kind));
      if (raw == null) return null;
      final items = ReferenceItem.parseCatalog({'data': jsonDecode(raw)});
      return items.isEmpty ? null : items;
    } catch (_) {
      return null;
    }
  }

  Future<void> _store(ReferenceKind kind, List<ReferenceItem> items) async {
    try {
      await (await _preferences()).setString(
        cacheKey(kind),
        jsonEncode([for (final item in items) item.toJson()]),
      );
    } catch (_) {
      // A failed cache write must not hide options that loaded.
    }
  }

  /// Limits and duplicates never reach PATCH. Returns true when [selected]
  /// has slugs not already saved on the profile, which must then be checked
  /// against the catalog ([_validateAgainstCatalog]).
  bool _checkSelection(ReferenceKind kind, List<String>? selected) {
    if (selected == null) return false;
    if (selected.length > kind.limit ||
        selected.toSet().length != selected.length) {
      throw ApiError(
        message: 'Select up to ${kind.limit} distinct ${kind.path}.',
      );
    }
    return !selected.every(_saved[kind]!.contains);
  }

  Future<void> _validateAgainstCatalog(
    ReferenceKind kind,
    List<String> selected,
  ) async {
    final items = await loadCatalog(kind);
    final allowed = {..._saved[kind]!, ...items.map((item) => item.slug)};
    if (selected.any((slug) => !allowed.contains(slug))) {
      throw ApiError(message: 'Select ${kind.path} from the current catalog.');
    }
  }

  /// Shape-rule failures (too short, bad characters) come back as a 422,
  /// which surfaces here as a thrown ApiError.
  Future<UsernameAvailabilityModel> checkUsername(String username) async {
    try {
      final response = await _apiService.get(
        'profile/username-availability',
        queryParameters: {'username': username},
      );

      if (response is Map<String, dynamic>) {
        return UsernameAvailabilityModel.fromJson(response);
      } else {
        throw ApiError(message: 'Invalid response format');
      }
    } on ApiError {
      rethrow;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } catch (e) {
      throw ApiError(
        message: 'Unable to update profile setup. Please try again.',
      );
    }
  }

  /// Saves any subset of the setup fields (idempotent).
  Future<ProfileSetupResult> saveSetup({
    String? fullName,
    String? username,
    String? gender,
    int? avatarMediaId,
    List<String>? languages,
    List<String>? interests,
    List<String>? travelStyles,
  }) async {
    try {
      final errors = <String, List<String>>{};
      if (fullName != null &&
          ProfileIdentityValidation.fullName(fullName) != null) {
        final error = ProfileIdentityValidation.fullName(fullName)!;
        errors['full_name'] = [error];
      }
      if (username != null &&
          ProfileIdentityValidation.username(username) != null) {
        final error = ProfileIdentityValidation.username(username)!;
        errors['username'] = [error];
      }
      if (avatarMediaId != null && avatarMediaId < 1) {
        errors['avatar_media_id'] = ['Invalid photo.'];
      }
      if (errors.isNotEmpty) {
        throw ApiError(message: errors.values.first.first, fieldErrors: errors);
      }
      if (gender != null && !{'male', 'female', 'other'}.contains(gender)) {
        throw ApiError(message: 'Select male, female or other.');
      }
      for (final (kind, selected) in [
        (ReferenceKind.languages, languages),
        (ReferenceKind.interests, interests),
        (ReferenceKind.travelStyles, travelStyles),
      ]) {
        if (_checkSelection(kind, selected)) {
          await _validateAgainstCatalog(kind, selected!);
        }
      }
      final result = ProfileSetupResult.fromJson(
        await _apiService.patch('profile/setup', {
          'full_name': ?fullName,
          'username': ?username,
          'gender': ?gender,
          'avatar_media_id': ?avatarMediaId,
          'languages_spoken': ?languages,
          'interests': ?interests,
          'travel_styles': ?travelStyles,
        }),
      );
      void remember(ReferenceKind kind, List<ProfileReference> items) =>
          _saved[kind]!
            ..clear()
            ..addAll(items.map((item) => item.slug));
      if (result.resourceFields.contains('travel_styles')) {
        remember(
          ReferenceKind.travelStyles,
          result.profile!.travelStyleSelections,
        );
      }
      if (result.resourceFields.contains('languages_spoken') ||
          result.resourceFields.contains('languages')) {
        remember(ReferenceKind.languages, result.profile!.languageSelections);
      }
      if (result.resourceFields.contains('interests')) {
        remember(ReferenceKind.interests, result.profile!.interestSelections);
      }
      return result;
    } on ApiError {
      rethrow;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } catch (e) {
      throw ApiError(
        message: 'Unable to update profile setup. Please try again.',
      );
    }
  }

  /// Uses the existing completion endpoint after PATCH reports the review step.
  /// Missing requirements remain server validation errors, not local guesses.
  Future<ProfileSetupResult> completeSetup() async {
    try {
      return ProfileSetupResult.completion(
        await _apiService.post('profile/setup/complete', {}),
      );
    } on ApiError {
      rethrow;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } catch (e) {
      throw ApiError(
        message: 'Unable to update profile setup. Please try again.',
      );
    }
  }
}
