# Travibe Figma reference

Design: [Travibe (Copy)](https://www.figma.com/design/qK4aY12s9Q7Y3Hf9oUcSww/Travibe--Copy-?node-id=3289-41429)

**File key: `qK4aY12s9Q7Y3Hf9oUcSww`. Use it for all Figma reads** (since 2026-12-26). It is a
copy in the user's Pro team.

Original file: `SI9VCqSKenZVSy5mFZQ8eH`. It belongs to a Starter team, so MCP reads stop at that
plan's tool-call limit. The copy keeps the original node IDs (page `3289:41429`
was compared and is identical), so the IDs below work with the new key.

## Access status — 2026-10-13

Access could not be verified. The Figma MCP `get_metadata` request for `0:1`
returned: “Looks like you don't have edit access to this file.” The MCP
`whoami` check identified `alasheen784@gmail.com`. The other available Figma
connection returned an authentication/retry response twice without metadata.

No Figma node was successfully inspected. No frame metadata, design context,
or screenshots were returned. Mobile screen names and IDs remain unverified;
the presence or absence of Comments and Replies designs cannot be determined.
The MCP's edit-access requirement does not authorize editing the Figma file.

## Flutter mappings

These names describe the existing Flutter views, not verified Figma frame names.

| Flutter view | Figma screen / node ID | Flutter file |
| --- | --- | --- |
| Comments | Unverified — access blocked | `lib/features/comments/screens/comments_screen.dart` (`CommentsScreen`, `parentId == null`) |
| Replies | Unverified — access blocked | `lib/features/comments/screens/comments_screen.dart` (`CommentsScreen`, non-null `parentId`; opened by `_openReplies`) |

The existing UI contains a count-bearing Comments app bar, avatar/comment rows,
timestamps, reply navigation, permission-controlled edit/delete menus, and a
text composer. Replies reuse the screen and display the parent comment above
the thread. Loading, errors, pagination, synchronization, and restoration states
also appear in this screen. No visual differences can be established until
the relevant designs are accessible; no Flutter UI was changed during this review.

Existing behavior is managed by `lib/features/comments/cubit/comments_cubit.dart`
and `comments_state.dart`; data access uses
`lib/features/comments/data/comments_repo.dart` and `comment_model.dart`.
These files are mapping references, not Figma-verified components.

## Next design review

1. Resolve access for the connected Figma account and retry metadata at `0:1`.
2. Identify the actual mobile frames and record their exact names and node IDs.
3. Load the `figma-design-to-code` skill and obtain design context with screenshots
   for Comments and Replies, if present. Inspect only relevant frames.
4. Compare verified design details with Flutter, preserve existing behavior,
   and update this document with the nodes actually inspected and validation results.

## Send Post review — 2026-10-16

Two read-only metadata attempts at `0:1` returned “Authentication for Figma was
requested and accepted. Retry this tool call now.” Neither returned metadata.
No rate-limit response was received; no further calls were made. The Send Post
frame ID, screenshot, assets, dimensions and spacing remain unverified.

`lib/features/shares/widgets/send_post_sheet.dart` follows the user's written
reference (dark rounded sheet, handle, Send Post title, search, horizontal people,
Copy Link and More Options) using existing Travibe theme tokens, handle and avatar
widgets. It is an approximation pending design access, not verified Figma alignment.
No Figma content was changed. See `docs/SHARE_POST.md` for behavior and API limits.

## Other User Profile review — 2026-11-08

The metadata request for `0:1` returned the Figma Starter-plan MCP tool-call
limit. No profile frame/node or screenshot could be inspected. The workspace
contains Chat and Notifications screenshots but no supplied profile reference
paths were identified. Screenshot locations were requested from the user.

The public-profile integration therefore retains existing Travibe components and
uses the user's written functional requirements. Screenshot fidelity is not
verified. No Figma content was changed. See `docs/OTHER_USER_PROFILE.md`.

## Voice Call — 2026-12-23

Design: [Travibe (Copy)](https://www.figma.com/design/XyA2KBbpginuYcYfawkQBZ/Travibe--Copy-?node-id=3289-41429)

File key: `XyA2KBbpginuYcYfawkQBZ` (the user's copy, not the original file above).
Page `3289:41429` "2nd version" → section `3289:41432` "Chat Flow". The voice-call
frames sit under the "Voice Call" title bar (`3289:46147`): row 1 (y=1895) is the
caller's flow and row 2 (y=2889) the callee's flow. Voice only, no video.
Screenshots are in `docs/figma/calls/` (390×844 unless noted).

| Screen | Node ID | Screenshot |
| --- | --- | --- |
| Chat before the call (call button in app bar) | `3289:41892` | `chat_entry_call_button.png` |
| Outgoing: Calling… (Mute / Speaker / End) | `3289:46194` | `outgoing_calling.png` |
| Chat while ringing: "Tap to return to call - Ringing..." banner, Audio call bubble | `3289:46533` | `chat_outgoing_ringing_banner.png` |
| Outgoing: ongoing call, timer 02:41 | `3289:46407` | `outgoing_ongoing.png` |
| Chat after the call: Audio call started / ended bubbles (390×877) | `3289:46750` | `chat_outgoing_call_ended_log.png` |
| Chat: missed audio call bubble (caller side) | `3289:46895` | `chat_outgoing_missed_log.png` |
| Call ended (duration, "How was the call quality?" 👍/👎) | `3289:47036` | `call_ended.png` |
| Incoming voice call (Decline / Accept) | `3289:47292` | `incoming_call.png` |
| Chat while ringing: "Tap to return to call - Calling you..." banner | `3289:47414` | `chat_incoming_calling_banner.png` |
| Chat during the call: "Ongoing call · 02:41 · Tap to return" banner, "Calling you" bubble with Open | `3296:48133` | `chat_ongoing_call_banner.png` |
| Chat after the call: started / ended bubbles (callee side) | `3289:47705` | `chat_incoming_call_ended_log.png` |
| Chat: missed audio call bubble (callee side) | `3289:47563` | `chat_incoming_missed_log.png` |
| Home with the ongoing-call banner | `3296:48702` | `home_ongoing_call_banner.png` |

Not captured: the Chats inbox (`3289:41464`) has no call content. The "Chat Flow"
title frame (`3289:41460`) is a label, not a screen. Inspected with one `get_metadata`
call and one `get_screenshot` per frame; no `get_design_context` yet.

## Arabic (RTL) screens — 2026-12-25

File key: `SI9VCqSKenZVSy5mFZQ8eH`, page `0:1` "Design". "Design - Dark Mode - Arabic"
(`1908:28113`) is a title label on that page, not a page of its own; the Arabic
sections sit below it. Screenshots are in `docs/figma/arabic/` (390 px wide).

| Section | Node ID |
| --- | --- |
| Home (الصفحة الرئيسية): home, search, comments, post menu, share, story | `1941:28723` |
| Explore (استكشاف): hotels, flights | `1986:31612` |
| Profile (ملفي الشخصي): profile, settings, email, followers | `2144:33392` |
| Profile setup (إعداد الملف الشخصي) | `1920:28580` |
| Auth (المصادقة): onboarding, login, sign up | `1910:28115` |

| Screen | Node ID | Screenshot |
| --- | --- | --- |
| Home | `1941:28740` | `home.png` |
| Comments | `1941:30398` | `comments.png` |
| My Profile | `2144:33393` | `my_profile.png` |
| Settings and Privacy | `2144:34082` | `settings.png` |

- Font: the `Arabic font` variable is **Cairo** (Regular, Medium, SemiBold; text
  styles `Arabic/md|lg|xl|2xl`). Names and digits stay in Plus Jakarta Sans.
- Digits are Western (0-9) everywhere.
- Mirrored: header, stories row, post header and actions, comments, stats, tabs,
  bottom nav, back arrow and list chevrons. **Not** mirrored: the paper-plane
  icon. The frames keep the Home search button on the right; the app mirrors it
  to the left, by product decision.
- Post cards inside the Arabic My Profile frame are untranslated English
  components; the Home cards are the reference.
- There is no Arabic design for Chat, Calls, Buddies, Notifications or the story
  viewer. Those screens mirror their English layout, except chat bubbles: mine
  stay on the right and theirs on the left.

## Reels - 2026-12-26

File key: `qK4aY12s9Q7Y3Hf9oUcSww`, page `3289:41429` "2nd version", section
`3304:42497` "Reels Flow". Screenshots are in `docs/figma/reels/`.

| Screen | Node ID | Screenshot |
| --- | --- | --- |
| Whole section | `3304:42497` | `section_overview.png` |
| Add reel (preview and editor tools) | `3416:5229` | `add_reel.png` |
| New Reel form | `3416:5377` | `new_reel.png` |
| Edit Cover | `3416:46429` | `edit_cover.png` |
| My Reel | `3416:46514` | `my_reel.png` |
| My reel menu | `3417:46990` | `my_reel_menu.png` |
| Others Reels (feed) | `3348:45369` | `others_reels.png` |
| Others reels menu | `3417:47029` | `others_reel_menu.png` |
| My Profile - Reels | `3416:46716` | `my_profile_reels.png` |
| My Profile - Saved - Reels | `3421:45901` | `my_profile_saved_reels.png` |
| Home with a Reels strip | `3424:46436` | `home_reels_strip.png` |

Other groups: add sound (`3308:45254`, `3308:45556`, `3309:46272`, `3308:46041`,
`3315:48016`, `3315:47461`, `3315:47651`, `3315:47796`), Audio (`3333:44241`,
`3333:44093`, `3333:44698`, `3333:45485`, `3333:45753`), Edit (`3394:47998`,
`3399:49833`, `3399:49985`, `3399:50209`, `3394:48597`, `3398:49071`,
`3398:49540`, `3399:50652`), Filters (`3416:5092`).

- The copy file `XyA2KBbpginuYcYfawkQBZ` holds an older "1st version".
- No frame shows how a user starts a reel. Checked: all layers of pages
  `3289:41429`, `0:1` and "Assets" `197:12914`, and the prototype links of the
  section. "+" on the Reels screens links to Create Post `334:8958`; nothing
  links to "add reel". The app uses a Post / Reel sheet on +.
- The Reels tab shows the title "Reels" instead of the "For You" / "Following"
  tabs until the backend has a Following feed (`BACKEND_REQUESTS.md`, Reels 5).
- Icons are exported from the design: `home/reels.svg`, `home/reels2.svg`,
  `icons/speedometer.svg`, `icons/volume-high.svg`, `icons/volume-slash.svg`.
- There is no Arabic design for Reels; it mirrors the English layout.
