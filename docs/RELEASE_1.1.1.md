# Release 1.1.1 (Android)

Version `1.1.1+3`, application ID `com.travibeapp.app`. Permissions, Data safety
and the privacy policy are in `RELEASE_1.1.0.md`; only the changes are here.

## Compared with 1.1.0+2

- **Permissions:** no new ones expected. `in_app_update` 5.0.0 is the only new
  package; neither it nor Google's `app-update` 2.1.0 declares a permission.
- **Foreground service:** still one, type `microphone`, for calls. The class is
  now `.OngoingCallService` instead of the notifications plugin's service. The
  use on Play's declaration is the same, but the notification looks different
  from the one in the 1.1.0 video.
- **In-app updates:** 1.1.0 can't offer 1.1.1 inside the app. The first update
  that can appear there is the one after 1.1.1. See `IN_APP_UPDATE.md`.

## Check the bundle

| Check | Expected |
| --- | --- |
| Version | 1.1.1, versionCode 3 |
| Upload key SHA-256 | `B0:57:43:18:4D:C8:0E:96:EC:BF:C8:4F:34:B9:AE:E9:63:B9:F5:83:F3:19:5F:6D:DA:15:00:F1:DF:9F:C3:59` |
| Permissions | The same as in `RELEASE_1.1.0.md` |
| Foreground service types | `microphone`, once |

## Release notes

**English (430 characters)**
```
What's new in Travibe 1.1.1:
• Reels: double tap to like, see who liked, and smoother loading.
• Photos: posts show pictures in their real shape, and stories show whole photos.
• Search: pull down to refresh your results.
• Calls: a clearer notification during a call, with a hang up button.
• Arabic: better wording and layout.
• Updates: get new versions without leaving the app.
• Bug fixes and a cleaner, more consistent look.
```

**Arabic (383 characters)**
```
الجديد في Travibe 1.1.1:
• الريلز: انقر مرتين للإعجاب، وشاهد من أعجبه الريل، مع تحميل أكثر سلاسة.
• الصور: تظهر صور المنشورات بأبعادها الحقيقية، والصور كاملة في القصص.
• البحث: اسحب للأسفل لتحديث النتائج.
• المكالمات: إشعار أوضح أثناء المكالمة مع زر لإنهائها.
• العربية: صياغة وتنسيق أفضل.
• التحديثات: احصل على الإصدارات الجديدة دون مغادرة التطبيق.
• إصلاح أخطاء ومظهر أكثر تناسقًا.
```
