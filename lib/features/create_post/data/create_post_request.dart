import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/features/create_post/data/post_image.dart';
import 'package:travibe/l10n/l10n.dart';

enum PostVisibility {
  public,
  followers,
  private;

  String get label => switch (this) {
    public => L10n.current.visibilityPublic,
    followers => L10n.current.visibilityFollowers,
    private => L10n.current.visibilityPrivate,
  };
}

/// A composed post. It is also the draft handed to the background uploader,
/// so it keeps the local photo bytes until they have been uploaded.
class CreatePostRequest {
  const CreatePostRequest({
    required this.content,
    this.visibility = PostVisibility.public,
    this.images = const [],
  });

  /// `StorePostRequest.content` maxLength in docs/openapi.json.
  static const maxContentLength = 2000;

  /// The API sets no count limit; this is the app's product limit.
  static const maxImages = 10;

  final String content;
  final PostVisibility visibility;
  final List<PostImage> images;

  // Laravel counts Unicode code points, rather than UTF-16 code units.
  int get characterCount => content.runes.length;
  bool get hasContent => content.trim().isNotEmpty || images.isNotEmpty;

  String? get validationError {
    if (!hasContent) return L10n.current.writeSomethingOrAddPhotoBefore;
    if (characterCount > maxContentLength) {
      return L10n.current.postsMustCharactersOrFewer(maxContentLength);
    }
    if (images.length > maxImages) {
      return L10n.current.photosLimitSentence(maxImages);
    }
    return null;
  }

  CreatePostRequest copyWith({List<PostImage>? images}) => CreatePostRequest(
    content: content,
    visibility: visibility,
    images: images ?? this.images,
  );

  Map<String, dynamic> toJson() {
    final error = validationError;
    if (error != null) throw ApiError(message: error);
    if (images.any((image) => image.mediaId == null)) {
      throw ApiError(message: L10n.current.photosHaveNotFinishedUploading);
    }
    final text = content.trim();
    return {
      if (text.isNotEmpty) 'content': text,
      if (images.isNotEmpty)
        'media_ids': [for (final image in images) image.mediaId!],
      'visibility': visibility.name,
    };
  }
}
