# Backend requests

Open asks from the mobile client to the Laravel API. Each entry says what the
client does today and what changes once the endpoint ships. Older notification
asks are listed in `NOTIFICATION_BEHAVIOR_FIXES.md` ("Backend requests").

## Notifications: keep direct chat messages out of the inbox

Direct chat messages already appear in Chats with their own unread count. The
Notifications inbox and the Home bell should not show them as well.

**Definition used below.** A *direct chat message* is a `message_received`
notification whose `data.is_request` is not `true`. Message requests
(`message_received` with `data.is_request: true`) **must stay** in both the
list and the count; without them a new request is easy to miss in the Requests
tab.

### 1. `GET /notifications/unread-count`: do not count direct chat messages

Either:

- **Preferred:** exclude direct chat messages from `unread_count` by default, or
- accept `exclude_types[]` (same semantics as request 2), for example
  `GET /notifications/unread-count?exclude_types[]=message_received`.

The same exclusion should apply to the `unread_count` carried by the realtime
events (`notification.created`, `notification.read`,
`notifications.read_conversation`) and by push payloads. The badge is updated
from those too, so they must agree with the endpoint.

**Client today:** the bell shows the raw `unread_count`, which includes direct
chat messages. This is intentionally unchanged until the endpoint ships.

**Client after:** if the default changes, nothing to do. If it is a parameter,
`NotificationsRepo.unreadCount()` sends `exclude_types[]=message_received`.

### 2. `GET /notifications`: accept `exclude_types[]`

`GET /notifications?exclude_types[]=message_received&per_page=15&cursor=…`

- Rows of the listed types are left out **before** the page is cut, so every
  page holds up to `per_page` visible rows and `next_cursor` stays correct.
- For `message_received`, rows with `data.is_request: true` are kept (see the
  definition above). If a generic type filter cannot express this, a dedicated
  flag such as `exclude_direct_messages=1` is fine too.
- Unknown values in `exclude_types[]` are ignored rather than rejected with
  `422`, so older and newer clients can both send it.

**Client today:** `NotificationsCubit` drops direct chat messages after each
page is fetched. When a page contains only chat messages it requests the next
page, up to 5 in a row, then stops and leaves the cursor for scrolling. This
costs extra requests and can show a short or empty first page.

**Client after:** `NotificationsRepo.list()` sends the parameter and the
client-side page skipping in `NotificationsCubit` is removed. The client-side
filter stays as a safety net.

### Unchanged

`PATCH /notifications/read-all` should keep marking every unread row,
including direct chat messages. The inbox calls it on open, so hidden rows are
cleared too.

## Stories: document the maximum Story photo upload size

`POST /media/presign` says "a size over the configured per-type maximum is a
`422`", but `docs/openapi.json` never states the number for images, and
`POST /stories` doesn't say whether Stories use a different limit.

**Ask:** please document the maximum image size in bytes for a Story photo
(and the general image limit, if different). Ideally also the maximum pixel
dimensions, and whether the server re-encodes or resizes Story photos.

**Client today:** Stories upload a JPEG (quality 85) cropped to the editor
view and no larger than 1080×1920, usually 0.3–1 MB. The shared upload service
still enforces its own 20 MB client cap for images. The storage PUT timeout
grows with file size (60 s up to 10 min).

**Client after:** the client checks the documented limit before presigning and
shows a clear "photo too large" message instead of a generic failure.

## Stories: don't record/return the story owner's own view

`POST /stories/{story}/view` says "the first view creates the caller's view
row and increments the story's view count", with no exception for the author.
When owners open their own Story, they are counted in `views_count` and listed
in `GET /stories/{story}/viewers` (shown with a Follow button on themselves).

**Ask:** don't record/return the story owner's own view. Either skip the view
row for the author (the endpoint can still return success so seen-state code
keeps working) or exclude the author from `views_count` and from
`GET /stories/{story}/viewers`. Please also confirm what `has_seen` returns
for the author afterwards.

**Client today:** the viewers sheet hides the signed-in user's row, and when
the server reports `is_mine && has_seen` on the user's own Story, one view is
subtracted from the count (`StoryDetail.viewsCountExcludingOwner`).

**Client after:** if the author's view is no longer recorded, `has_seen` is
false for the owner and nothing is subtracted, so no client change is needed.
If `has_seen` stays true while the count already excludes the author, tell us
and we'll remove the subtraction.

## Bug reports: accept the app locale

`POST /bug-reports` takes `platform`, `app_version`, `os_version` and
`device_model`, but not the user's language, which helps reproduce
RTL/translation bugs.

**Ask:** add an optional `locale` (e.g. `en`, `ar`; max 16 chars) to
`StoreBugReportRequest` and `BugReportResource`.

**Client after:** add `'locale': PreferencesManager().language.value` to
`DeviceReportInfo.toJson` (`lib/core/device/device_report_info.dart`).

## Email change: resend, limits and pending state

`POST /email/change` and `POST /email/change/verify` exist, but some parts of
the flow are not specified.

**Ask:**

1. **Resend (needed).** Please add `POST /email/change/resend`: bearer token,
   no password, empty body. It re-sends a fresh code to the account's pending
   address, with the same cooldown, daily cap and 429 responses as the first
   send, and returns 422 when no change is pending.
   `/email/resend-code` doesn't cover this because it only mails unverified
   accounts. **Why it matters:** without this endpoint, the only way to
   resend is to post `POST /email/change` again, which needs
   `current_password`. So `EmailChangeCubit` keeps the user's password in
   memory for the whole OTP step, only so Resend can work. A dedicated
   endpoint lets the app drop the password right after the first request.
2. **Limits.** Please document the code length (the signup code is 4 digits),
   expiry, attempt limit, resend cooldown and daily cap, plus their 429
   responses.
3. **Wrong password.** Please document the 422 key for a wrong password on
   `/email/change` (we read `current_password`, then `password`) and the key
   for an email that is already taken (we read `email`).
4. **Pending state.** Add `pending_email` (nullable) to `UserResource` so the
   app can show "Verification pending for …" after a restart. Also declare
   `email_verified_at` as `format: date-time`.

**Client today:**

- The Email Address screen asks for the password in a dialog and calls
  `POST /email/change`.
- Resend sends the same request again, using the password held in memory.
- After `verify` returns, the client adopts the returned `UserResource`.

**Client after:**

- Resend switches to the dedicated endpoint, and the password is no longer
  kept after the first request.
- The UI shows the documented cooldown.

## Password: document complexity rules

`PATCH /password`, `POST /register` and `POST /reset-password` refer to "the
configured complexity rules" without stating them.

**Ask:** document the minimum length and the required character classes, so
the client validates before sending.

**Client today:** the client only checks for at least 8 characters and relies
on the server's 422.

## OTP: separate error codes for wrong and expired codes

`POST /email/verify-code` and `POST /email/verify-reset-code` answer both a
wrong code and an expired one with the same 422 and the same message,
"Invalid or expired code.", so the app cannot tell the user which one happened.

**Ask:** add a machine-readable code to the 422 body, for example:

```json
{
  "message": "Invalid or expired code.",
  "code": "otp_invalid",
  "errors": { "code": ["Invalid or expired code."] }
}
```

- `otp_invalid`: the code is wrong (the attempts left could also be returned).
- `otp_expired`: the code is past its 10-minute lifetime, or was invalidated
  after five wrong attempts.
- Document both in `docs/openapi.json`. The user-facing `message` can stay
  generic if account enumeration is a concern; only the code needs to differ.

**Client today:** the message text is ignored and every 422 shows "Wrong OTP
Try Again", including expired codes (the app cannot tell them apart). Wrong
attempts are counted on the device (`OtpAttempts` in
`lib/features/auth/screens/otp_verification_screen.dart`): the fifth shows
"Too many attempts. Tap Resend OTP" and disables Verify until a resend, which
resets the counter. This mirrors the server's five-attempt rule but can drift
from it (e.g. attempts made on another device, or after the app restarts).

**Client after:** map `otp_expired` / `otp_invalid` (and an
`otp_too_many_attempts` code, ideally with `attempts_remaining`) directly and
drop the device counter. With `otp_expired` the app can show "Code expired.
Tap Resend OTP" again.

## Chat: delete a message for me only

Long-press → "Delete for me" should remove a message from my side only. The
API's only option is `DELETE /messages/{message}`, which deletes for both
participants and only works for the sender, so it can't be used for someone
else's message or to tidy up my own without unsending it.

**Ask:** add a per-viewer hide, e.g. `POST /messages/{message}/hide` (or
`DELETE /messages/{message}?scope=me`), bearer token:

- Allowed for any participant of the conversation, on any message, mine or
  theirs, including already-deleted placeholders.
- Idempotent: hiding twice is still `200`.
- Responses: `200`, `401`, `404` (not a participant / unknown message, same
  as `/reports`).
- For that viewer only, hidden messages are left out of
  `GET /conversations/{id}/messages` (including `updated_since` syncs) and
  out of the conversation's `last_message` / inbox preview, which falls back
  to the previous visible message, the way delete-for-both already does.
- Optional: a `message.hidden` Reverb event to the viewer's private channel
  so their other devices drop it too.

**Client today:** `ChatHiddenMessages` keeps hidden message IDs on the device
per account (SharedPreferences key `chat_hidden_messages_<userId>`, IDs
only, kept across logout) and `ConversationScreen` filters them out. Gaps:
hidden messages come back on another device or after reinstalling, and the
chat list preview can still show a hidden last message.

**Client after:** "Delete for me" calls the endpoint, then removes the
message from the list. Existing local IDs are sent once in the background
and then the local store is cleared.

## Chat: send the other user an inbox event when a message is edited

> **Done (2026-12-26).** The backend sends `conversation.updated`
> (`conversation_id` and the full `last_message`) on the other user's
> `private-users.{id}` channel. The app replaces the preview in place when the
> message id is the same, without a request; unread count and order stay. The
> original request follows.

`PATCH /messages/{message}` broadcasts `message.updated` on the conversation's
presence channel and on the **sender's** private channel only. When the
recipient is looking at their inbox, with the chat closed, nothing tells them
that the last message changed, so the preview keeps the old text until the
next fetch.

**Ask:** when a message is edited, also send an event to the other
participant's private channel (`private-users.{id}`), for example
`conversation.updated`:

```json
{
  "conversation_id": 42,
  "last_message": { "id": 1001, "body": "New text", "edited_at": "…" }
}
```

- `last_message` has the same shape as in `GET /conversations`. If the edited
  message isn't the last one, the event can be skipped.
- Same rules as the edit itself: no push notification, no `notification.created`,
  and no change to unread counts, read ticks or thread order.
- Sending the existing `message.updated` to the recipient's private channel
  would work too, if that is simpler. Please tell us which one you choose.
- Document the event in `docs/openapi.json`.

**Client today:** an open chat updates live. The recipient's inbox shows the
new preview only on its next fetch (opening it, returning from a chat, app
resume, pull to refresh). The sender's own inbox already refreshes on
`message.updated`.

**Client after:** `ChatReverbService` accepts the new event on the private
channel and `ChatsScreen` refreshes the inbox when it arrives, as it does for
`message.sent`. This is a small client change; the event is ignored until then.

## Legal: API for the Terms and Privacy pages

The in-app Terms of Service and Privacy Policy must show the same text as
`https://travibeapp.com/terms` and `/privacy`, which are edited in the admin
panel (`/admin/legal-pages`). `docs/openapi.json` has no endpoint for them
(`GET /api/v1/legal-pages/terms` → `404`), so the app reads the website's
HTML today.

**Ask:**

- `GET /api/v1/legal-pages/{slug}` (`terms`, `privacy`), public (no token),
  from the same admin source as the website:

  ```json
  {
    "data": {
      "slug": "terms",
      "title": "Terms of Service",
      "updated_at": "2026-11-25",
      "locale": "en",
      "content_html": "<p><strong>1. Who can use Travibe</strong></p><p>…</p>"
    }
  }
  ```

  `content_html` should use only simple prose tags (`p`, `strong`, `em`, `a`,
  `br`, `h2`–`h3`, `ul`/`ol`/`li`) and real `mailto:` links. Markdown is fine
  instead, as `content_markdown`. Add `ETag`/`Last-Modified` if possible.
- Arabic: honour `Accept-Language: ar` (or `?locale=ar`) and return the
  Arabic text with `"locale": "ar"`. Today `/terms?lang=ar` serves English.
- Document it in `docs/openapi.json`.
- Until then, please keep the website markup stable: `<html lang>`, one `<h1>`,
  `<time datetime="YYYY-MM-DD">` for Last updated, and the body inside
  `<div class="legal-prose">`. Cloudflare's email obfuscation
  (`/cdn-cgi/l/email-protection#…`) is decoded by the client, but plain
  `mailto:` links would be more robust.
- Unrelated doc fix carried over from the old legal request: in
  `docs/openapi.json`, `PUT /profile/location` says "the client resolves the
  device location". That's outdated. The client never uses device location;
  the user picks a city from search. Please update the description.

**Client today:** `LegalPagesRepo` (`lib/features/legal/data/`) fetches the
public page, `LegalHtmlParser` reads the `legal-prose` block, and the result
is cached on the device (`legal_page_v1_<slug>`) for offline use. The
English page is shown for every app language.

**Client after:** `LegalPagesRepo.fetch` calls the endpoint with the app
language. The parser stays for `content_html`; the screens, cache and
fallback don't change.

## Posts: always return the viewer's follow state for the post author

> **Done (2026-12-26).** `follow_status`, `is_following`, `follow_requested`
> and `follows_you` are required on `PublicUserResource`. Checked on the live
> `GET /posts` as a guest; the signed-in `GET /feed/explore` still needs a look
> on a device. The app reads `follow_status` first and the `[post-author]`
> debug log is gone. Home checks "Requested" authors one by one only when the
> flag is missing; a push or realtime notification still re-checks them, since
> posts already on screen can't change by themselves. The original request
> follows.

**Open (docs only, low priority): mark the author as required on a post.**
`follow_status` is required on `PublicUserResource`, but `PostResource.required`
does not list `user`, so the contract allows a post without its author, and so
without `follow_status`. If every response with posts always includes `user`,
**ask:** add `user` to `PostResource.required`. If some response leaves it out,
tell us which one.

Post cards hide **Follow** when you already follow the author and offer
**Unfollow** in the ⋮ menu instead. For that, the client has to know
the relation for every post author.

**Ask.** On every post author object (`PostResource.user`, a
`PublicUserResource`), make these **required** and always computed for the
signed-in viewer:

- `is_following` (boolean)
- `follow_status`: `"none"` | `"requested"` | `"following"`. This is new. It
  replaces the `is_following` + `follow_requested` pair (`follow_requested`
  is "present only when the caller computed it" today), and one field can't
  contradict itself. Keep `is_following` for older app versions.

It applies to every response that contains posts:

- `GET /feed/explore`, `GET /feed/following`
- `GET /posts` (including profile posts, `?user_id=`), `GET /posts/{post}`,
  and the post returned by `PUT /posts/{post}` and
  `POST /posts/{post}/restore`
- `GET /users/me/saved`
- `GET /search/posts`

Update `docs/openapi.json` too: today `PublicUserResource.required` lists
only `id, name, username, country_code, created_at, updated_at, is_private`,
so `is_following` is optional in the contract.

For my own posts the value can be anything, because the client never shows
Follow on them.

**Confirmed (2026-12-23).** `GET /feed/explore` (Home's For You tab) returns
the post author **without** `is_following` and **without** `follow_status`
(seen in the app's debug log). So `GET /feed/explore` is the endpoint to fix
first. Debug builds log each author of a feed's first page as
`[post-author] GET /feed/explore user_id=… is_following=… follow_status=…`
(id and flags only).

The visible result: cards by people I don't follow showed no Follow button
until I opened the author's profile.

A second symptom: after a private account accepted my request, For You kept
showing "Requested", because nothing in that response could change it.

**Client today.** `PostAuthorModel.fromJson` reads `follow_status` when it is
one of the three values, otherwise `is_following` / `follow_requested`. If
both are missing (or `is_following` is `null`), the card asks `FollowCubit`
(my own follow taps, a loaded profile, other post responses). If it doesn't
know the author either, the card shows **Follow**. On `GET /feed/following`
a missing flag counts as following, because that timeline only lists people
I follow. So a followed author can wrongly show Follow on For You until
another response says otherwise. "Requested" is treated as temporary: on
refresh, Home re-tap and app resume, the app calls
`GET /users/{user}/following` for shown authors still in "requested", and a
push or realtime notification re-checks every pending request. Those extra
calls go away once the feed sends `follow_status`.

**Client after.** Nothing changes. Every author is then known, so the
fallback no longer triggers.

## Voice calls: push details, current call and rating

**Rating: done (2026-12-26).** `POST /calls/{call}/rating` with `good` or
`bad`, once per person; the app sends it from the ended-call screen.

**Still open.** See "Needed from the backend" in `VOICE_CALLS.md`: calls enabled
for two test accounts, the iOS fallback alert and Android push options, and
`GET /calls/current`.

## Languages: errors, push text and `locale_chosen`

The app now runs in English and Arabic. Its own texts are translated; two
things still come from the server in English.

**1. Error messages and push text.** Please write `message` / `errors` and the
title and body of push notifications in the account's `locale` (or, for
requests, in `Accept-Language`).

Before turning this on, please add a stable machine `code` to the errors the
app now recognizes by their English text; otherwise these checks break:

- follow and block conflicts (`lib/features/follow/data/follow_errors.dart`)
- report already sent (`lib/features/home/data/report_reason.dart`)
- email already registered (`lib/features/auth/data/registration_error.dart`)

Until then the app does **not** send `Accept-Language: ar` on account calls.

Please also return `name_ar` / `name_en` (or `name` in the account's `locale`)
for the languages, interests and travel styles inside profiles and traveler
cards. They only carry `slug` and `name` today, so the app shows whatever
language the server picked for `name`.

**2. `locale_chosen` in the user settings: done (2026-12-28).** `UserResource`
returns it: `false` means `locale` came from the device or the default, `true`
means the user picked it. Any `locale` in `PATCH /settings` sets it to `true`,
even the same value, and nothing sets it back. It can't be sent directly.

**Client today.** The app sends `locale` there only for a real pick; see
"Language" in `SETTINGS_PRIVACY_STAGE5.md`.

**Still open.**

- App 1.1.0 also sent the phone's language to `PATCH /settings`, so some
  accounts are `true` without a pick, and 1.1.0 installs can still add more.
  Can these be reset?
- There is no way to update the device language of an account without marking
  it as picked, so server texts keep the sign-up language when the phone's
  changes.

## Reels

The app uses `POST /reels/uploads`, `POST /reels`, `POST /media/{media}/finalize`,
`GET /media/{media}`, `GET /feed/reels` and `GET /posts?user_id=&type=reel`.
Requests 1, 2, 3 and 10 are done; the others are missing today and their UI is
hidden in the app. Listed by priority.

### 1. Raise the size limit to 1 GB: done (2026-12-26)

`POST /reels/uploads` accepts videos up to 1 GB (1,073,741,824 bytes) and 90
seconds. The app uses these limits, and asks before it sends more than 100 MB
over mobile data.

### 1a. Send the limits

**Ask.** Send the limits in `meta` of `GET /feed/reels`, which the app loads
before any upload starts:

```json
"meta": { "limits": { "max_bytes": 1073741824, "max_duration_seconds": 90 } }
```

**Client today.** Uses `meta.limits` when it is sent, else 1 GB and 90 s, so no
app update is needed when a limit changes.

### 2. Publish a reel when its video becomes ready: done (2026-12-26)

`POST /reels` is accepted before the parts are sent, and the server publishes
the reel (`status`: `processing`, `published`, `failed`). The app no longer
polls, and no longer has to be opened again within 24 hours.

### 3. Tell the app when a reel is published or failed: done (2026-12-26)

Shipped as the `reel_published` and `reel_failed` notifications.

### 3a. Finalize as soon as the last part arrives

The phone calls finalize after the last part. If the app was closed meanwhile,
the parts still arrive, but nothing can call finalize: background uploads run
without the app, and we do not store the bearer token outside secure storage.
The server then finalizes by itself only when the links expire, up to 6 hours
later, so the reel stays "Processing" for hours.

**Ask.** Check a `processing` reel's upload every minute or two (or use the
storage's upload events) and finalize it once every part is there.

**Client today.** Finalizes at once while the app runs, else on the next open.

### 3b. Send the reason on a failed reel

**Ask.** `error` on `PostResource` for the author's own `failed` reel, and a
stable `error_code` so the app can translate it: `data.error` is English only.

**Client today.** Reads `GET /media/{media}` for its own uploads. A reel that
failed on another phone shows a general message.

### 4. Sounds

**Ask.**

- Extract the original sound of every reel on the server.
- Return `sound` on a reel: `id`, `title`, `is_original`, `user`, `audio_url`,
  `duration_seconds`, `reels_count`.
- `GET /sounds/{sound}` and `GET /sounds/{sound}/reels` (cursor).
- Search, "For you" and saved lists of sounds (Figma: Sounds screen).
- `sound_id` on `POST /reels` ("use this sound"), and who mixes the audio.

### 5. Reels from people I follow

Figma has "For You" and "Following". **Ask.** `GET /feed/reels?scope=following`
or `GET /feed/following-reels`, same shape as `GET /feed/reels`.

**Client today (2026-12-28).** The tab shows only the title "Reels". The two
tabs are added when this feed exists: `GET /feed/following` leaves reels out.

### 6. Views

Figma shows a view count on each profile tile. **Ask.** `views_count` on a reel
and `POST /reels/{post}/view`, with the rule for what counts as one view.

### 7. Cover

Figma has "Edit Cover". **Ask.** `cover_media_id` or `cover_time_ms` on
`POST /reels` and `PUT /posts/{post}`.

### 8. Downloads

Figma has "Allow Downloads" and "Download". **Ask.** `allow_downloads` on
create, update and `PostResource`, and a signed MP4 link: an HLS playlist
cannot be saved to the gallery.

### 9. Saved reels

Figma splits Saved into Posts and Reels. **Ask.** `type=post|reel` on
`GET /users/me/saved`.

### 10. Follow state of the author: done (2026-12-26)

`follow_status` is always sent on a reel's author.

## Comments: let the post owner delete any comment on their post: done (2026-12-26)

Today `DELETE /posts/{post}/comments/{comment}` is for the comment's author
only: "anyone else gets a `403`". People expect to moderate their own posts.

**Ask.**

- The post's author may delete **any** comment or reply on that post, with the
  same effects as today (its replies go with it, the counts drop).
- `permissions.can_delete` is `true` for the comment's author **and** for the
  post's author, everywhere a comment is returned.
- `permissions.can_edit` and `POST .../restore` stay for the comment's author
  only. An author must not be able to restore a comment the post's owner
  removed.
- Update the endpoint's description in the API docs.

**Client today.** The ⋮ menu shows Delete only when `can_delete` is `true`, so
post owners see it on their own comments only.

**Client after.** Nothing changes in the app: Delete appears for post owners
as soon as the server sends `can_delete: true`. Restore is offered only on the
viewer's own comments.
