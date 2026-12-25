import 'package:travibe/l10n/l10n.dart';

/// Story-specific choices with verified backend visibility values.
enum StoryAudience {
  public,
  followers;

  String get label => switch (this) {
    public => L10n.current.visibilityPublic,
    followers => L10n.current.visibilityFollowers,
  };

  String get description => switch (this) {
    public => L10n.current.anyoneCanSeeStory,
    followers => L10n.current.onlyPeopleWhoFollowCanSee,
  };

  String get visibility => switch (this) {
    public => 'public',
    followers => 'followers',
  };
}
