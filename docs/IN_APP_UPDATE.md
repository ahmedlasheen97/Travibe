# In-app updates (Android)

Google Play can offer a new version inside the app. Package: `in_app_update`.
Code: `lib/core/updates/`, started by `Root`. iOS has nothing for now.

## What the user sees

| Play says | The app |
|---|---|
| Update available, priority 0-3 | Google's flexible dialog, at most once per calendar day |
| Downloaded | Toast "Update ready" with **Restart**, until it is tapped |
| Downloaded earlier, not restarted | The toast again, on the next start |
| Priority 4 or 5 | Google's full-screen update, on every start until updated |

- The dialogs are Google's: their text and buttons can't be changed.
- The full-screen update can be closed. The app then opens normally and asks
  again on the next start.
- Nothing appears during a call; it waits until the call ends.
- It runs only in a release build, on a physical Android device, installed from
  Play (`com.android.vending`). Elsewhere Play is never contacted, and every
  error is ignored.
- Only a version that already has this code can offer the next one.

## Test the flexible update: Internal app sharing

1. On the phone, use a Google account that has downloaded Travibe from Play at
   least once.
2. In Play Store, turn on internal app sharing: tap the profile picture >
   **Settings** > **About**, then tap **Play Store version** 7 times. Back in
   Settings > **General**, turn on **Internal app sharing**.
3. Build version N (`version: x.y.z+N` in `pubspec.yaml`) with
   `flutter build appbundle`, upload it at
   <https://play.google.com/console/internal-app-sharing>, open its link on the
   phone and install it.
4. Build N+1, upload it, and open its link. **Don't install it.** Go back.
5. Open Travibe from the home screen. Google's dialog appears: accept, wait for
   the download, then tap **Restart**.

To see the dialog again on the same day, clear the app's data.
Internal app sharing does not support priority, so this can't test the forced
update.

## Set the update priority: Play Developer API

Priority is `inAppUpdatePriority` (0-5, default 0) on a release. Google
documents it only in the Play Developer API.

**Before using 4 or 5:**

- It can't be changed once the release is rolled out. Set it when the release
  is made.
- Play uses the highest priority among all versions the user skipped, **on any
  track**. A priority 5 build on internal testing also forces production users
  who later update past it. There is no undo, so test with care.

> These steps follow Google's reference. They have not been run on our account
> yet: do the first run on the internal testing track.

### Once: access

1. In [Google Cloud Console](https://console.cloud.google.com), create or pick a
   project and enable the **Google Play Android Developer API**.
2. **IAM & Admin > Service Accounts > Create service account**. Then **Keys >
   Add key > JSON**. Keep the file outside this repository and never commit it.
3. In Play Console > **Users and permissions > Invite new users**, enter the
   service account's email. For Travibe, allow releasing to testing tracks, and
   to production if you will use it for production.
4. Install the tools: `brew install --cask gcloud-cli` and `brew install jq`.

### Each release

Upload the new bundle **here and not in Play Console**, so its version code is
new. Don't touch the app in Play Console between steps 2 and 7: that discards
the edit.

1. Sign in and set the values:

   ```bash
   gcloud auth activate-service-account --key-file="$HOME/keys/travibe-play.json"
   TOKEN=$(gcloud auth print-access-token \
     --scopes=https://www.googleapis.com/auth/androidpublisher)
   PKG=com.travibeapp.app
   API=https://androidpublisher.googleapis.com
   APP="$API/androidpublisher/v3/applications/$PKG"
   ```

2. Open an edit:

   ```bash
   EDIT=$(curl -sf -X POST "$APP/edits" -H "Authorization: Bearer $TOKEN" \
     -H "Content-Type: application/json" -d '{}' | jq -r .id)
   echo "$EDIT"
   ```

3. Check the track names. Internal testing is `qa` in Google's documentation;
   use the name this prints:

   ```bash
   curl -sf "$APP/edits/$EDIT/tracks" -H "Authorization: Bearer $TOKEN" | jq
   ```

4. Upload the bundle and keep its version code:

   ```bash
   CODE=$(curl -sf -X POST --max-time 600 \
     "$API/upload/androidpublisher/v3/applications/$PKG/edits/$EDIT/bundles?uploadType=media" \
     -H "Authorization: Bearer $TOKEN" \
     -H "Content-Type: application/octet-stream" \
     --data-binary @build/app/outputs/bundle/release/app-release.aab \
     | jq -r .versionCode)
   echo "$CODE"
   ```

5. Set the release and its priority on the track:

   ```bash
   TRACK=qa      # or production
   PRIORITY=5    # 4 or 5 = forced, 0-3 = flexible
   curl -sf -X PUT "$APP/edits/$EDIT/tracks/$TRACK" \
     -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
     -d '{
       "track": "'"$TRACK"'",
       "releases": [{
         "versionCodes": ["'"$CODE"'"],
         "status": "completed",
         "inAppUpdatePriority": '"$PRIORITY"',
         "releaseNotes": [
           {"language": "en-US", "text": "What is new"},
           {"language": "ar", "text": "ما الجديد"}
         ]
       }]
     }' | jq
   ```

   Check that the answer shows the right version code and priority. For a staged
   production rollout use `"status": "inProgress", "userFraction": 0.1`.

6. Check the edit without publishing:

   ```bash
   curl -sf -X POST "$APP/edits/${EDIT}:validate" -H "Authorization: Bearer $TOKEN" \
     -H "Content-Length: 0" | jq
   ```

7. Publish. **This makes the release live on that track:**

   ```bash
   curl -s -X POST \
     "$APP/edits/${EDIT}:commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW" \
     -H "Authorization: Bearer $TOKEN" -H "Content-Length: 0" | jq
   ```

   The parameter matters: without it, Google cancels any changes already in
   review and submits them again with these.

To stop before step 7, just don't commit: nothing changes. A command that prints
nothing failed; run it again without `-f` to read the error.

### Test the forced update

1. Install version N, which has this code, from the **internal testing** track
   with a tester account.
2. Release N+1 to that track with priority 5, using the steps above.
3. Wait until Play Store shows the update for Travibe. Don't install it there.
4. Close Travibe fully and open it: the full-screen update appears.

## References

- <https://developer.android.com/guide/playcore/in-app-updates/kotlin-java>
- <https://developer.android.com/guide/playcore/in-app-updates/test>
- <https://developers.google.com/android-publisher/getting_started>
- <https://developers.google.com/android-publisher/edits>
- <https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks>
- <https://developers.google.com/android-publisher/tracks>
