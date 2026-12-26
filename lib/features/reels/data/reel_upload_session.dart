import 'package:travibe/core/media/media_upload_model.dart';

/// `POST /reels/uploads`: one signed link per part of the file. The links let
/// anyone upload, so they are kept in secure storage only and never logged.
class ReelUploadSession {
  const ReelUploadSession({
    required this.mediaId,
    required this.partSize,
    required this.partUrls,
    required this.expiresAt,
  });
  final int mediaId;
  final int partSize;
  final List<String> partUrls;
  final DateTime expiresAt;

  /// [size] is the file's length: the parts must cover it exactly.
  factory ReelUploadSession.fromJson(Object? json, {required int size}) {
    if (json is! Map) throw const FormatException('Invalid reel upload');
    final partSize = json['part_size'];
    final urls = json['part_urls'];
    final expiry = json['expires_at'];
    final expiresAt = expiry is String ? DateTime.tryParse(expiry) : null;
    if (partSize is! int ||
        partSize < 1 ||
        urls is! List ||
        urls.length != (size / partSize).ceil() ||
        !urls.every(_isStorageUrl) ||
        expiresAt == null) {
      throw const FormatException('Invalid reel upload');
    }
    return ReelUploadSession(
      mediaId: json['media_id'] is int
          ? json['media_id'] as int
          : UploadMedia.fromJson(json['media']).id,
      partSize: partSize,
      partUrls: List.unmodifiable(urls.cast<String>()),
      expiresAt: expiresAt.toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
    'media_id': mediaId,
    'part_size': partSize,
    'part_urls': partUrls,
    'expires_at': expiresAt.toIso8601String(),
  };

  static bool _isStorageUrl(Object? value) {
    final uri = value is String ? Uri.tryParse(value) : null;
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
  }
}
