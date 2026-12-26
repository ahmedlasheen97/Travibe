/// Backend visibility values for a story reshare. New stories are always
/// public; a private account's stories already reach its followers only.
enum StoryAudience {
  public,
  followers;

  String get visibility => switch (this) {
    public => 'public',
    followers => 'followers',
  };
}
