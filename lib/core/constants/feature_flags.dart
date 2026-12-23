// Compile-time switches for features that are temporarily hidden.

/// Settings → App Preferences → Currency. Hidden until it returns with the
/// Explore tab; `CurrencyScreen` and the `currency_code` setting stay intact.
const bool kShowCurrencySetting = false;

/// Settings → Help & Legal → Report a Problem (`POST /bug-reports`,
/// docs/backend/BUG_REPORTS.md).
const bool kShowReportProblem = true;

/// Settings → Delete Account → optional "Problem" (reason) field, sent as the
/// `reason` body field of `POST /account/delete` (at most 500 characters).
const bool kShowDeleteAccountReason = true;

/// MVP: hide social controls and disable their callbacks. Native providers,
/// repositories and configuration remain available for a later release.
const bool kEnableSocialAuthentication = false;

/// Profile → Saved → Hotels sub-tab. Hidden until it returns with the
/// Explore tab; `HotelCard`, `ProfileSavedSubTabs` and the Hotels branch stay
/// intact.
const bool kShowSavedHotels = false;

/// Stories: the viewer's Reshare button (`can_reshare` →
/// `POST /stories/{id}/reshare`) and the "reshared from @user" header
/// (`reshared_from`); see docs/backend/STORY_RESHARE.md. The editor's
/// "People you mention can reshare this story" toggle shows only for a public
/// story from a public account and is sent as `allow_mention_reshare`. The
/// viewer takes an `enableReshare` parameter defaulting to this.
const bool kEnableStoryReshare = true;

/// Voice calls → "How was the call quality?" on the ended screen. Off until
/// the backend has an endpoint for the answer (docs/VOICE_CALLS.md).
const bool kEnableCallRating = false;
