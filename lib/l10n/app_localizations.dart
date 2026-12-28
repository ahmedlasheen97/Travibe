import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @unableLoadResultsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load results. Please try again.'**
  String get unableLoadResultsTryAgain;

  /// No description provided for @unableSynchronizeNotificationsRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to synchronize notifications. Please retry.'**
  String get unableSynchronizeNotificationsRetry;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @requestCancelledTryAgain.
  ///
  /// In en, this message translates to:
  /// **'The request was cancelled. Please try again.'**
  String get requestCancelledTryAgain;

  /// No description provided for @connectionTimedOutTryAgain.
  ///
  /// In en, this message translates to:
  /// **'The connection timed out. Please try again.'**
  String get connectionTimedOutTryAgain;

  /// No description provided for @serverTookTooLongRespondTry.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond. Please try again.'**
  String get serverTookTooLongRespondTry;

  /// No description provided for @noInternetConnectionCheckConnectionRetry.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your connection and retry.'**
  String get noInternetConnectionCheckConnectionRetry;

  /// No description provided for @unableConnectSecurelyTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect securely. Please try again.'**
  String get unableConnectSecurelyTryAgain;

  /// No description provided for @serverDidNotConfirmSignOut.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm sign out. Please retry.'**
  String get serverDidNotConfirmSignOut;

  /// No description provided for @enterCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password.'**
  String get enterCurrentPassword;

  /// No description provided for @accountDeletedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Account deleted successfully.'**
  String get accountDeletedSuccessfully;

  /// No description provided for @passwordNotAcceptedCheckTryAgain.
  ///
  /// In en, this message translates to:
  /// **'The password was not accepted. Check it and try again.'**
  String get passwordNotAcceptedCheckTryAgain;

  /// No description provided for @sessionCouldNotVerifiedSignIn.
  ///
  /// In en, this message translates to:
  /// **'Your session could not be verified. Sign in to check your account status.'**
  String get sessionCouldNotVerifiedSignIn;

  /// No description provided for @deletionResultCouldNotConfirmedDo.
  ///
  /// In en, this message translates to:
  /// **'The deletion result could not be confirmed. Do not resubmit automatically. Check whether you can sign in, or contact support to verify your account status.'**
  String get deletionResultCouldNotConfirmedDo;

  /// No description provided for @accountSessionChanged.
  ///
  /// In en, this message translates to:
  /// **'The account session changed.'**
  String get accountSessionChanged;

  /// No description provided for @videoSavedGallery.
  ///
  /// In en, this message translates to:
  /// **'Video Saved to Gallery'**
  String get videoSavedGallery;

  /// No description provided for @imageSavedGallery.
  ///
  /// In en, this message translates to:
  /// **'Image Saved to Gallery'**
  String get imageSavedGallery;

  /// No description provided for @unableSaveImageCheckConnectionAvailable.
  ///
  /// In en, this message translates to:
  /// **'Unable to save image. Check your connection and available storage, then try again.'**
  String get unableSaveImageCheckConnectionAvailable;

  /// No description provided for @imageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get imageUnavailable;

  /// No description provided for @signInAgainViewImage.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to view this image.'**
  String get signInAgainViewImage;

  /// No description provided for @media.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get media;

  /// No description provided for @saveVideoGallery.
  ///
  /// In en, this message translates to:
  /// **'Save video to gallery'**
  String get saveVideoGallery;

  /// No description provided for @saveImageGallery.
  ///
  /// In en, this message translates to:
  /// **'Save image to gallery'**
  String get saveImageGallery;

  /// No description provided for @existingPhotoUploadHasNotFinished.
  ///
  /// In en, this message translates to:
  /// **'The existing photo upload has not finished processing. Your selected photo and edits are kept. Save again to check its status.'**
  String get existingPhotoUploadHasNotFinished;

  /// No description provided for @uploadResultUncertainPhotoEditsKept.
  ///
  /// In en, this message translates to:
  /// **'The upload result is uncertain. Your photo and edits are kept. Save again to check its status; do not upload it again until the server confirms the result.'**
  String get uploadResultUncertainPhotoEditsKept;

  /// No description provided for @photoUploadCancelled.
  ///
  /// In en, this message translates to:
  /// **'Photo upload was cancelled.'**
  String get photoUploadCancelled;

  /// No description provided for @chooseJpegPngGifOrWebp.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG, GIF or WebP photo with a valid filename.'**
  String get chooseJpegPngGifOrWebp;

  /// No description provided for @selectedMediaTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The selected media is too large.'**
  String get selectedMediaTooLarge;

  /// No description provided for @photoUploadAuthorizationExpiredSaveAgain.
  ///
  /// In en, this message translates to:
  /// **'Photo upload authorization expired. Save again to retry.'**
  String get photoUploadAuthorizationExpiredSaveAgain;

  /// No description provided for @photoCouldNotProcessedSaveAgain.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be processed. Save again to retry.'**
  String get photoCouldNotProcessedSaveAgain;

  /// No description provided for @serverReturnedUnexpectedUploadResponsePhoto.
  ///
  /// In en, this message translates to:
  /// **'The server returned an unexpected upload response. Your photo and edits are kept. Save again to check the existing media status.'**
  String get serverReturnedUnexpectedUploadResponsePhoto;

  /// No description provided for @photoBytesWereUploadedButProcessing.
  ///
  /// In en, this message translates to:
  /// **'The photo bytes were uploaded, but processing could not be confirmed. Your photo and edits are kept. Save again to check the existing media status.'**
  String get photoBytesWereUploadedButProcessing;

  /// No description provided for @unableUploadPhotoSaveAgainRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to upload your photo. Save again to retry.'**
  String get unableUploadPhotoSaveAgainRetry;

  /// No description provided for @unableReadCursorPaginationRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read cursor pagination. Please retry.'**
  String get unableReadCursorPaginationRetry;

  /// No description provided for @unableReadPaginatedResultsRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read paginated results. Please retry.'**
  String get unableReadPaginatedResultsRetry;

  /// No description provided for @turnOnNotifications.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get turnOnNotifications;

  /// No description provided for @getNotifiedWhenSomeoneFollowsLikes.
  ///
  /// In en, this message translates to:
  /// **'Get notified when someone follows you, likes your posts or sends you a message'**
  String get getNotifiedWhenSomeoneFollowsLikes;

  /// No description provided for @turnOnNotificationsCalls.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications for calls'**
  String get turnOnNotificationsCalls;

  /// No description provided for @seeIncomingCallsReturnToCall.
  ///
  /// In en, this message translates to:
  /// **'See who is calling, and return to a call from the top of your screen. You can still call without them.'**
  String get seeIncomingCallsReturnToCall;

  /// No description provided for @commonTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn On'**
  String get commonTurnOn;

  /// No description provided for @unableRefreshNotifications.
  ///
  /// In en, this message translates to:
  /// **'Unable to refresh notifications.'**
  String get unableRefreshNotifications;

  /// No description provided for @unableReceiveNotifications.
  ///
  /// In en, this message translates to:
  /// **'Unable to receive notifications.'**
  String get unableReceiveNotifications;

  /// No description provided for @unableOpenNotifications.
  ///
  /// In en, this message translates to:
  /// **'Unable to open notifications.'**
  String get unableOpenNotifications;

  /// No description provided for @unableReadInitialNotification.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the initial notification.'**
  String get unableReadInitialNotification;

  /// No description provided for @notificationsCurrentlyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Notifications are currently unavailable.'**
  String get notificationsCurrentlyUnavailable;

  /// No description provided for @unableResetNotificationRegistration.
  ///
  /// In en, this message translates to:
  /// **'Unable to reset notification registration.'**
  String get unableResetNotificationRegistration;

  /// No description provided for @unableCheckNotificationPermission.
  ///
  /// In en, this message translates to:
  /// **'Unable to check notification permission.'**
  String get unableCheckNotificationPermission;

  /// No description provided for @unableRequestNotificationPermission.
  ///
  /// In en, this message translates to:
  /// **'Unable to request notification permission.'**
  String get unableRequestNotificationPermission;

  /// No description provided for @unableRetrieveNotificationToken.
  ///
  /// In en, this message translates to:
  /// **'Unable to retrieve the notification token.'**
  String get unableRetrieveNotificationToken;

  /// No description provided for @newNotificationTokenNotAvailableYet.
  ///
  /// In en, this message translates to:
  /// **'A new notification token is not available yet.'**
  String get newNotificationTokenNotAvailableYet;

  /// No description provided for @unableRegisterNotificationsRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to register notifications. Please retry.'**
  String get unableRegisterNotificationsRetry;

  /// No description provided for @unableRevokePreviousNotificationRegistration.
  ///
  /// In en, this message translates to:
  /// **'Unable to revoke the previous notification registration.'**
  String get unableRevokePreviousNotificationRegistration;

  /// No description provided for @unableRemoveEarlierNotificationRegistrationRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to remove an earlier notification registration. Please retry.'**
  String get unableRemoveEarlierNotificationRegistrationRetry;

  /// No description provided for @notificationsAreOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get notificationsAreOff;

  /// No description provided for @turnOnNotificationsInSettingsKnow.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications in Settings to know when someone follows you, likes your posts or sends you a message.'**
  String get turnOnNotificationsInSettingsKnow;

  /// No description provided for @allowPhotoAccess.
  ///
  /// In en, this message translates to:
  /// **'Allow photo access'**
  String get allowPhotoAccess;

  /// No description provided for @travibeNeedsAccessPhotosSoCan.
  ///
  /// In en, this message translates to:
  /// **'Travibe needs access to your photos so you can add pictures to your posts, stories, profile and chats. You can turn it on in Settings.'**
  String get travibeNeedsAccessPhotosSoCan;

  /// No description provided for @allowSavingPhotos.
  ///
  /// In en, this message translates to:
  /// **'Allow saving to Photos'**
  String get allowSavingPhotos;

  /// No description provided for @travibeNeedsPermissionAddPhotosSo.
  ///
  /// In en, this message translates to:
  /// **'Travibe needs permission to add photos so it can save media from your conversations. You can turn it on in Settings.'**
  String get travibeNeedsPermissionAddPhotosSo;

  /// No description provided for @allowCameraAccess.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access'**
  String get allowCameraAccess;

  /// No description provided for @travibeNeedsCameraTakePhotosPosts.
  ///
  /// In en, this message translates to:
  /// **'Travibe needs your camera to take photos for your posts, stories and chats, and to record reels. You can turn it on in Settings.'**
  String get travibeNeedsCameraTakePhotosPosts;

  /// No description provided for @allowMicrophoneAccess.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access'**
  String get allowMicrophoneAccess;

  /// No description provided for @travibeNeedsMicrophoneVoiceCallsVoice.
  ///
  /// In en, this message translates to:
  /// **'Travibe needs your microphone for voice calls, voice messages and the sound of your reels. You can turn it on in Settings.'**
  String get travibeNeedsMicrophoneVoiceCallsVoice;

  /// No description provided for @openSettingsTravibeChangePermission.
  ///
  /// In en, this message translates to:
  /// **'Open Settings › Travibe to change this permission.'**
  String get openSettingsTravibeChangePermission;

  /// No description provided for @commonNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not Now'**
  String get commonNotNow;

  /// No description provided for @commonOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get commonOpenSettings;

  /// No description provided for @signInChooseCity.
  ///
  /// In en, this message translates to:
  /// **'Sign in to choose a city.'**
  String get signInChooseCity;

  /// No description provided for @unableLoadCitySuggestionsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load city suggestions. Try again.'**
  String get unableLoadCitySuggestionsTryAgain;

  /// No description provided for @unableConfirmCityChooseCityAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to confirm this city. Choose a city again.'**
  String get unableConfirmCityChooseCityAgain;

  /// No description provided for @openstreetmapContributors.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors'**
  String get openstreetmapContributors;

  /// No description provided for @confirmingCity.
  ///
  /// In en, this message translates to:
  /// **'Confirming city…'**
  String get confirmingCity;

  /// No description provided for @findingCities.
  ///
  /// In en, this message translates to:
  /// **'Finding cities…'**
  String get findingCities;

  /// No description provided for @retryCities.
  ///
  /// In en, this message translates to:
  /// **'Retry cities'**
  String get retryCities;

  /// No description provided for @noCitiesFoundTryAnotherName.
  ///
  /// In en, this message translates to:
  /// **'No cities found. Try another name.'**
  String get noCitiesFoundTryAnotherName;

  /// No description provided for @currentCity.
  ///
  /// In en, this message translates to:
  /// **'Current City'**
  String get currentCity;

  /// No description provided for @searchCurrentCity.
  ///
  /// In en, this message translates to:
  /// **'Search for your current city'**
  String get searchCurrentCity;

  /// No description provided for @cityRequestTimedOut.
  ///
  /// In en, this message translates to:
  /// **'City request timed out.'**
  String get cityRequestTimedOut;

  /// No description provided for @citySearchBusyTryAgainIn.
  ///
  /// In en, this message translates to:
  /// **'City search is busy. Try again in {seconds} seconds.'**
  String citySearchBusyTryAgainIn(Object seconds);

  /// No description provided for @citySearchBusyTryAgainShortly.
  ///
  /// In en, this message translates to:
  /// **'City search is busy. Please try again shortly.'**
  String get citySearchBusyTryAgainShortly;

  /// No description provided for @unableReadCountriesTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read countries. Please try again.'**
  String get unableReadCountriesTryAgain;

  /// No description provided for @nationality.
  ///
  /// In en, this message translates to:
  /// **'Nationality'**
  String get nationality;

  /// No description provided for @unableLoadCountries.
  ///
  /// In en, this message translates to:
  /// **'Unable to load countries.'**
  String get unableLoadCountries;

  /// No description provided for @noCountriesFound.
  ///
  /// In en, this message translates to:
  /// **'No countries found.'**
  String get noCountriesFound;

  /// No description provided for @searchCountry.
  ///
  /// In en, this message translates to:
  /// **'Search country'**
  String get searchCountry;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'{text}, required'**
  String fieldRequired(Object text);

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @captionReadMore.
  ///
  /// In en, this message translates to:
  /// **'read more...'**
  String get captionReadMore;

  /// No description provided for @captionShowLess.
  ///
  /// In en, this message translates to:
  /// **' show less'**
  String get captionShowLess;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all {length}'**
  String showAll(Object length);

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @mediaPosition.
  ///
  /// In en, this message translates to:
  /// **'{image} {index} of {length}'**
  String mediaPosition(Object image, Object index, Object length);

  /// No description provided for @playVideo.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get playVideo;

  /// No description provided for @viewImage.
  ///
  /// In en, this message translates to:
  /// **'View image'**
  String get viewImage;

  /// No description provided for @openPost.
  ///
  /// In en, this message translates to:
  /// **'Open post'**
  String get openPost;

  /// No description provided for @commonUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get commonUpdating;

  /// No description provided for @followStateFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followStateFollowing;

  /// No description provided for @followStateRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get followStateRequested;

  /// No description provided for @followAction.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get followAction;

  /// No description provided for @sharePost.
  ///
  /// In en, this message translates to:
  /// **'Share post'**
  String get sharePost;

  /// No description provided for @unsavePost.
  ///
  /// In en, this message translates to:
  /// **'Unsave post'**
  String get unsavePost;

  /// No description provided for @savePost.
  ///
  /// In en, this message translates to:
  /// **'Save post'**
  String get savePost;

  /// No description provided for @unlikePost.
  ///
  /// In en, this message translates to:
  /// **'Unlike post'**
  String get unlikePost;

  /// No description provided for @likePost.
  ///
  /// In en, this message translates to:
  /// **'Like post'**
  String get likePost;

  /// No description provided for @likeAction.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get likeAction;

  /// No description provided for @viewLikes.
  ///
  /// In en, this message translates to:
  /// **'View likes'**
  String get viewLikes;

  /// No description provided for @recentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent Searches'**
  String get recentSearches;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get clearAll;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove {labelOf}'**
  String removeItem(Object labelOf);

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show Less'**
  String get showLess;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show More'**
  String get showMore;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @commonDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get commonDismiss;

  /// No description provided for @uploadedPercent.
  ///
  /// In en, this message translates to:
  /// **'Upload {round}%'**
  String uploadedPercent(Object round);

  /// No description provided for @countThousands.
  ///
  /// In en, this message translates to:
  /// **'{count}K'**
  String countThousands(Object count);

  /// No description provided for @countMillions.
  ///
  /// In en, this message translates to:
  /// **'{count}M'**
  String countMillions(Object count);

  /// No description provided for @timeNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get timeNow;

  /// No description provided for @timeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count}min'**
  String timeMinutes(Object count);

  /// No description provided for @timeHours.
  ///
  /// In en, this message translates to:
  /// **'{count}h'**
  String timeHours(Object count);

  /// No description provided for @timeDays.
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String timeDays(Object count);

  /// No description provided for @timeWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count}w'**
  String timeWeeks(Object count);

  /// No description provided for @likesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{text} Like} other{{text} Likes}}'**
  String likesCount(num count, String text);

  /// No description provided for @viewsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{text} View} other{{text} Views}}'**
  String viewsCount(num count, String text);

  /// No description provided for @repliesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{text} reply} other{{text} replies}}'**
  String repliesCount(num count, String text);

  /// No description provided for @followersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{text} follower} other{{text} followers}}'**
  String followersCount(num count, String text);

  /// No description provided for @followingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} following'**
  String followingCount(Object count);

  /// No description provided for @likesSpoken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{text} like} other{{text} likes}}'**
  String likesSpoken(num count, String text);

  /// No description provided for @viewsSpoken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{text} view} other{{text} views}}'**
  String viewsSpoken(num count, String text);

  /// Nationality (masculine in Arabic) by ISO 3166-1 alpha-2 code.
  ///
  /// In en, this message translates to:
  /// **'{code, select, AC{Ascension Islander} AD{Andorran} AE{Emirati} AF{Afghan} AG{Antiguan} AI{Anguillan} AL{Albanian} AM{Armenian} AO{Angolan} AQ{Antarctic} AR{Argentine} AS{American Samoan} AT{Austrian} AU{Australian} AW{Aruban} AX{Ålander} AZ{Azerbaijani} BA{Bosnian} BB{Barbadian} BD{Bangladeshi} BE{Belgian} BF{Burkinabè} BG{Bulgarian} BH{Bahraini} BI{Burundian} BJ{Beninese} BL{Barthélemois} BM{Bermudian} BN{Bruneian} BO{Bolivian} BQ{Bonairean} BR{Brazilian} BS{Bahamian} BT{Bhutanese} BV{Bouvet Islander} BW{Botswanan} BY{Belarusian} BZ{Belizean} CA{Canadian} CC{Cocos Islander} CD{Congolese} CF{Central African} CG{Congolese} CH{Swiss} CI{Ivorian} CK{Cook Islander} CL{Chilean} CM{Cameroonian} CN{Chinese} CO{Colombian} CR{Costa Rican} CU{Cuban} CV{Cape Verdean} CW{Curaçaoan} CX{Christmas Islander} CY{Cypriot} CZ{Czech} DE{German} DJ{Djiboutian} DK{Danish} DM{Dominican} DO{Dominican} DZ{Algerian} EC{Ecuadorian} EE{Estonian} EG{Egyptian} EH{Sahrawi} ER{Eritrean} ES{Spanish} ET{Ethiopian} FI{Finnish} FJ{Fijian} FK{Falkland Islander} FM{Micronesian} FO{Faroese} FR{French} GA{Gabonese} GB{British} GD{Grenadian} GE{Georgian} GF{French Guianese} GG{Guernseyman} GH{Ghanaian} GI{Gibraltarian} GL{Greenlandic} GM{Gambian} GN{Guinean} GP{Guadeloupean} GQ{Equatorial Guinean} GR{Greek} GS{South Georgian} GT{Guatemalan} GU{Guamanian} GW{Bissau-Guinean} GY{Guyanese} HK{Hongkonger} HM{Heard Islander} HN{Honduran} HR{Croatian} HT{Haitian} HU{Hungarian} ID{Indonesian} IE{Irish} IL{Israeli} IM{Manx} IN{Indian} IO{Chagossian} IQ{Iraqi} IR{Iranian} IS{Icelandic} IT{Italian} JE{Jersey Islander} JM{Jamaican} JO{Jordanian} JP{Japanese} KE{Kenyan} KG{Kyrgyz} KH{Cambodian} KI{I-Kiribati} KM{Comoran} KN{Kittitian} KP{North Korean} KR{South Korean} KW{Kuwaiti} KY{Caymanian} KZ{Kazakh} LA{Lao} LB{Lebanese} LC{Saint Lucian} LI{Liechtensteiner} LK{Sri Lankan} LR{Liberian} LS{Basotho} LT{Lithuanian} LU{Luxembourgish} LV{Latvian} LY{Libyan} MA{Moroccan} MC{Monégasque} MD{Moldovan} ME{Montenegrin} MF{Saint-Martinois} MG{Malagasy} MH{Marshallese} MK{North Macedonian} ML{Malian} MM{Burmese} MN{Mongolian} MO{Macanese} MP{Northern Mariana Islander} MQ{Martinican} MR{Mauritanian} MS{Montserratian} MT{Maltese} MU{Mauritian} MV{Maldivian} MW{Malawian} MX{Mexican} MY{Malaysian} MZ{Mozambican} NA{Namibian} NC{New Caledonian} NE{Nigerien} NF{Norfolk Islander} NG{Nigerian} NI{Nicaraguan} NL{Dutch} NO{Norwegian} NP{Nepali} NR{Nauruan} NU{Niuean} NZ{New Zealander} OM{Omani} PA{Panamanian} PE{Peruvian} PF{French Polynesian} PG{Papua New Guinean} PH{Filipino} PK{Pakistani} PL{Polish} PM{Saint-Pierrais} PN{Pitcairn Islander} PR{Puerto Rican} PS{Palestinian} PT{Portuguese} PW{Palauan} PY{Paraguayan} QA{Qatari} RE{Réunionese} RO{Romanian} RS{Serbian} RU{Russian} RW{Rwandan} SA{Saudi} SB{Solomon Islander} SC{Seychellois} SD{Sudanese} SE{Swedish} SG{Singaporean} SH{Saint Helenian} SI{Slovenian} SJ{Svalbardian} SK{Slovak} SL{Sierra Leonean} SM{Sammarinese} SN{Senegalese} SO{Somali} SR{Surinamese} SS{South Sudanese} ST{São Toméan} SV{Salvadoran} SX{Sint Maartener} SY{Syrian} SZ{Swazi} TA{Tristanian} TC{Turks and Caicos Islander} TD{Chadian} TF{French Southern} TG{Togolese} TH{Thai} TJ{Tajik} TK{Tokelauan} TL{Timorese} TM{Turkmen} TN{Tunisian} TO{Tongan} TR{Turkish} TT{Trinidadian} TV{Tuvaluan} TW{Taiwanese} TZ{Tanzanian} UA{Ukrainian} UG{Ugandan} UM{American} US{American} UY{Uruguayan} UZ{Uzbek} VA{Vatican} VC{Vincentian} VE{Venezuelan} VG{British Virgin Islander} VI{U.S. Virgin Islander} VN{Vietnamese} VU{Ni-Vanuatu} WF{Wallisian} WS{Samoan} XK{Kosovar} YE{Yemeni} YT{Mahoran} ZA{South African} ZM{Zambian} ZW{Zimbabwean} other{}}'**
  String nationalityName(String code);

  /// No description provided for @unableVerifySessionCheckConnectionRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to verify your session. Check your connection and retry.'**
  String get unableVerifySessionCheckConnectionRetry;

  /// No description provided for @unableLoadOnboardingData.
  ///
  /// In en, this message translates to:
  /// **'Unable to load {path}. Please try again.'**
  String unableLoadOnboardingData(Object path);

  /// No description provided for @unableSaveChoiceRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to save your choice. Please retry.'**
  String get unableSaveChoiceRetry;

  /// No description provided for @unableLoadOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Unable to load onboarding.'**
  String get unableLoadOnboarding;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @commonNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// No description provided for @unableLoadLanguages.
  ///
  /// In en, this message translates to:
  /// **'Unable to load languages.'**
  String get unableLoadLanguages;

  /// No description provided for @unableSaveLanguageRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to save language. Please retry.'**
  String get unableSaveLanguageRetry;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @unableSignInWithGoogleRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to sign in with Google. Please retry.'**
  String get unableSignInWithGoogleRetry;

  /// No description provided for @enterEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get enterEmail;

  /// No description provided for @enterValidEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get enterValidEmailAddress;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password'**
  String get enterPassword;

  /// No description provided for @passwordMustAtLeast8Characters.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters and contain a letter and a number'**
  String get passwordMustAtLeast8Characters;

  /// No description provided for @logOutCouldNotConfirmedStill.
  ///
  /// In en, this message translates to:
  /// **'Log out could not be confirmed. You are still signed in on this device. Check your connection and try again.'**
  String get logOutCouldNotConfirmedStill;

  /// No description provided for @unableVerifyAccountRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to verify your account. Please retry.'**
  String get unableVerifyAccountRetry;

  /// No description provided for @googleDidNotReturnIdToken.
  ///
  /// In en, this message translates to:
  /// **'Google did not return an ID token. Please retry.'**
  String get googleDidNotReturnIdToken;

  /// No description provided for @signInInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was interrupted.'**
  String get signInInterrupted;

  /// No description provided for @unableReadGoogleSignInResponse.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the Google sign-in response.'**
  String get unableReadGoogleSignInResponse;

  /// No description provided for @invalidResponseFormat.
  ///
  /// In en, this message translates to:
  /// **'Invalid response format'**
  String get invalidResponseFormat;

  /// No description provided for @unableConfirmNewEmailRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to confirm your new email. Please retry.'**
  String get unableConfirmNewEmailRetry;

  /// No description provided for @noResetTokenReturnedByServer.
  ///
  /// In en, this message translates to:
  /// **'No reset token returned by the server'**
  String get noResetTokenReturnedByServer;

  /// No description provided for @googleSignInCurrentlyAvailableOn.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is currently available on iOS.'**
  String get googleSignInCurrentlyAvailableOn;

  /// No description provided for @cancelPasswordReset.
  ///
  /// In en, this message translates to:
  /// **'Cancel password reset?'**
  String get cancelPasswordReset;

  /// No description provided for @newPasswordWontSavedYoullReturn.
  ///
  /// In en, this message translates to:
  /// **'Your new password won\'t be saved. You\'ll return to Login.'**
  String get newPasswordWontSavedYoullReturn;

  /// No description provided for @cancelReset.
  ///
  /// In en, this message translates to:
  /// **'Cancel reset'**
  String get cancelReset;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @createNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Create new password'**
  String get createNewPassword;

  /// No description provided for @newPasswordMustDifferentFromPrevious.
  ///
  /// In en, this message translates to:
  /// **'Your new password must be different from your previous password.'**
  String get newPasswordMustDifferentFromPrevious;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPassword;

  /// No description provided for @enterYourPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get enterYourPasswordHint;

  /// No description provided for @enterNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Please enter a new password'**
  String get enterNewPassword;

  /// No description provided for @passwordMustAtLeast8Characters2.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get passwordMustAtLeast8Characters2;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @reEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Re-enter your password'**
  String get reEnterPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @resetting.
  ///
  /// In en, this message translates to:
  /// **'Resetting...'**
  String get resetting;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPassword;

  /// No description provided for @atLeast8Characters.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get atLeast8Characters;

  /// No description provided for @passwordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated!'**
  String get passwordUpdated;

  /// No description provided for @passwordHasBeenChangedSuccessfullyCan.
  ///
  /// In en, this message translates to:
  /// **'Your password has been changed successfully. You can now log in with your new password.'**
  String get passwordHasBeenChangedSuccessfullyCan;

  /// No description provided for @logInNow.
  ///
  /// In en, this message translates to:
  /// **'Log In Now'**
  String get logInNow;

  /// No description provided for @forgotYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get forgotYourPassword;

  /// No description provided for @noWorriesEnterEmailAddressWell.
  ///
  /// In en, this message translates to:
  /// **'No worries! Enter your email address and we\'ll send you a verification code to reset your password.'**
  String get noWorriesEnterEmailAddressWell;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @enterYourEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get enterYourEmailHint;

  /// No description provided for @commonSendingDots.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get commonSendingDots;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send Code'**
  String get sendCode;

  /// No description provided for @rememberYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Remember your password?'**
  String get rememberYourPassword;

  /// No description provided for @logInAction.
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get logInAction;

  /// No description provided for @newCodeHasBeenSentEmail.
  ///
  /// In en, this message translates to:
  /// **'A new code has been sent to your email'**
  String get newCodeHasBeenSentEmail;

  /// No description provided for @verifyYourEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get verifyYourEmail;

  /// No description provided for @enter4DigitCodeWeSent.
  ///
  /// In en, this message translates to:
  /// **'Please enter the 4-digit code we sent to your email'**
  String get enter4DigitCodeWeSent;

  /// No description provided for @verifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying...'**
  String get verifying;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @didntGetOtp.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get OTP? '**
  String get didntGetOtp;

  /// No description provided for @resendOtp.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP'**
  String get resendOtp;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginTitle;

  /// No description provided for @heyWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Hey,\nWelcome Back!'**
  String get heyWelcomeBack;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @loggingIn.
  ///
  /// In en, this message translates to:
  /// **'Logging in...'**
  String get loggingIn;

  /// No description provided for @google.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get google;

  /// No description provided for @apple.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get apple;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get dontHaveAccount;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @wrongOtpTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Wrong OTP Try Again'**
  String get wrongOtpTryAgain;

  /// No description provided for @tooManyAttemptsTapResendOtp.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Tap Resend OTP'**
  String get tooManyAttemptsTapResendOtp;

  /// No description provided for @createYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Create\nyour account'**
  String get createYourAccount;

  /// No description provided for @enterPassword2.
  ///
  /// In en, this message translates to:
  /// **'Please enter a password'**
  String get enterPassword2;

  /// No description provided for @confirmPassword2.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password'**
  String get confirmPassword2;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @orLoginWith.
  ///
  /// In en, this message translates to:
  /// **'Or Login With'**
  String get orLoginWith;

  /// No description provided for @emailAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'Email already exists'**
  String get emailAlreadyExists;

  /// No description provided for @accountWithEmailExistsLogIn.
  ///
  /// In en, this message translates to:
  /// **'An account with this email exists. Please log in or use another email.'**
  String get accountWithEmailExistsLogIn;

  /// No description provided for @logInInstead.
  ///
  /// In en, this message translates to:
  /// **'Log In Instead'**
  String get logInInstead;

  /// No description provided for @tryAnotherEmail.
  ///
  /// In en, this message translates to:
  /// **'Try Another Email'**
  String get tryAnotherEmail;

  /// No description provided for @termsAgreement.
  ///
  /// In en, this message translates to:
  /// **'I\'m 13 or older and agree to the Terms of Service and Privacy Policy'**
  String get termsAgreement;

  /// No description provided for @termsAgreementLead.
  ///
  /// In en, this message translates to:
  /// **'I\'m 13 or older and agree to the '**
  String get termsAgreementLead;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @termsAgreementAnd.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get termsAgreementAnd;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @unableRestoreSavedProfileDetailsRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to restore saved profile details. Retry, or keep editing your details.'**
  String get unableRestoreSavedProfileDetailsRetry;

  /// No description provided for @unableClearCurrentCity.
  ///
  /// In en, this message translates to:
  /// **'Unable to clear your current city.'**
  String get unableClearCurrentCity;

  /// No description provided for @unableSaveCurrentCity.
  ///
  /// In en, this message translates to:
  /// **'Unable to save your current city.'**
  String get unableSaveCurrentCity;

  /// No description provided for @yourSessionChanged.
  ///
  /// In en, this message translates to:
  /// **'Your session changed.'**
  String get yourSessionChanged;

  /// No description provided for @chooseJpegPngGifOrWebp2.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG, GIF or WebP photo from your gallery.'**
  String get chooseJpegPngGifOrWebp2;

  /// No description provided for @photoSelectionUnavailableOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Photo selection is unavailable on this device.'**
  String get photoSelectionUnavailableOnDevice;

  /// No description provided for @unableSelectPhotoTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to select a photo. Please try again.'**
  String get unableSelectPhotoTryAgain;

  /// No description provided for @chooseJpegPngGifOrWebp3.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG, GIF or WebP photo.'**
  String get chooseJpegPngGifOrWebp3;

  /// No description provided for @photoSavedButItsPreviewNot.
  ///
  /// In en, this message translates to:
  /// **'The photo was saved but its preview is not available yet. Retry to refresh it.'**
  String get photoSavedButItsPreviewNot;

  /// No description provided for @usernameIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Username is required.'**
  String get usernameIsRequired;

  /// No description provided for @checkYourUsername.
  ///
  /// In en, this message translates to:
  /// **'Check your username.'**
  String get checkYourUsername;

  /// No description provided for @usernameTakenSentence.
  ///
  /// In en, this message translates to:
  /// **'Username is already taken.'**
  String get usernameTakenSentence;

  /// No description provided for @accountChangedReopenProfileSetup.
  ///
  /// In en, this message translates to:
  /// **'Your account changed. Reopen profile setup.'**
  String get accountChangedReopenProfileSetup;

  /// No description provided for @serverHasNotConfirmedProfileCompletion.
  ///
  /// In en, this message translates to:
  /// **'The server has not confirmed profile completion. Please try again.'**
  String get serverHasNotConfirmedProfileCompletion;

  /// No description provided for @fullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Full name is required.'**
  String get fullNameRequired;

  /// No description provided for @useAtMost255Characters.
  ///
  /// In en, this message translates to:
  /// **'Use at most 255 characters.'**
  String get useAtMost255Characters;

  /// No description provided for @use330Characters.
  ///
  /// In en, this message translates to:
  /// **'Use 3–30 characters.'**
  String get use330Characters;

  /// No description provided for @useLettersNumbersUnderscoresOrDots.
  ///
  /// In en, this message translates to:
  /// **'Use letters, numbers, underscores or dots; do not start or end with a dot.'**
  String get useLettersNumbersUnderscoresOrDots;

  /// No description provided for @selectUpDistinct.
  ///
  /// In en, this message translates to:
  /// **'Select up to {limit} distinct {path}.'**
  String selectUpDistinct(Object limit, Object path);

  /// No description provided for @selectFromCurrentCatalog.
  ///
  /// In en, this message translates to:
  /// **'Select {path} from the current catalog.'**
  String selectFromCurrentCatalog(Object path);

  /// No description provided for @unableUpdateProfileSetupTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to update profile setup. Please try again.'**
  String get unableUpdateProfileSetupTryAgain;

  /// No description provided for @invalidPhoto.
  ///
  /// In en, this message translates to:
  /// **'Invalid photo.'**
  String get invalidPhoto;

  /// No description provided for @selectMaleFemaleOrOther.
  ///
  /// In en, this message translates to:
  /// **'Select male, female or other.'**
  String get selectMaleFemaleOrOther;

  /// No description provided for @unableReadProfileSetupResponseTry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the profile setup response. Please try again.'**
  String get unableReadProfileSetupResponseTry;

  /// No description provided for @referenceOptionsTemporarilyUnavailableTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Reference options are temporarily unavailable. Please try again later.'**
  String get referenceOptionsTemporarilyUnavailableTryAgain;

  /// No description provided for @invalidReferenceCatalogResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid reference catalog response.'**
  String get invalidReferenceCatalogResponse;

  /// No description provided for @duplicateReferenceCatalogValue.
  ///
  /// In en, this message translates to:
  /// **'Duplicate reference catalog value.'**
  String get duplicateReferenceCatalogValue;

  /// No description provided for @commonRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get commonRefresh;

  /// No description provided for @profileSetup.
  ///
  /// In en, this message translates to:
  /// **'Profile Setup'**
  String get profileSetup;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @continueToHome.
  ///
  /// In en, this message translates to:
  /// **'Continue to Home'**
  String get continueToHome;

  /// No description provided for @noOptionsAvailableRightNow.
  ///
  /// In en, this message translates to:
  /// **'No options are available right now.'**
  String get noOptionsAvailableRightNow;

  /// No description provided for @skipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip For Now'**
  String get skipForNow;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {count}'**
  String stepOf(Object current, Object count);

  /// No description provided for @addProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a profile photo'**
  String get addProfilePhoto;

  /// No description provided for @helpOthersRecognize.
  ///
  /// In en, this message translates to:
  /// **'Help others recognize you'**
  String get helpOthersRecognize;

  /// No description provided for @retryPhoto.
  ///
  /// In en, this message translates to:
  /// **'Retry photo'**
  String get retryPhoto;

  /// No description provided for @removeSelectedPhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove selected photo'**
  String get removeSelectedPhoto;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @enterFullName.
  ///
  /// In en, this message translates to:
  /// **'enter your full name'**
  String get enterFullName;

  /// No description provided for @userName.
  ///
  /// In en, this message translates to:
  /// **'User Name'**
  String get userName;

  /// No description provided for @enterYourUsername.
  ///
  /// In en, this message translates to:
  /// **'enter your username'**
  String get enterYourUsername;

  /// No description provided for @commonSavingDots.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get commonSavingDots;

  /// No description provided for @checkingAvailability.
  ///
  /// In en, this message translates to:
  /// **'Checking availability...'**
  String get checkingAvailability;

  /// No description provided for @usernameIsAvailable.
  ///
  /// In en, this message translates to:
  /// **'Username is available'**
  String get usernameIsAvailable;

  /// No description provided for @usernameAlreadyTaken.
  ///
  /// In en, this message translates to:
  /// **'Username is already taken'**
  String get usernameAlreadyTaken;

  /// No description provided for @invalidUsername.
  ///
  /// In en, this message translates to:
  /// **'Invalid username'**
  String get invalidUsername;

  /// No description provided for @retryUsernameCheck.
  ///
  /// In en, this message translates to:
  /// **'Retry username check'**
  String get retryUsernameCheck;

  /// No description provided for @selectCurrentCity.
  ///
  /// In en, this message translates to:
  /// **'Select your current city'**
  String get selectCurrentCity;

  /// No description provided for @clearCurrentCity.
  ///
  /// In en, this message translates to:
  /// **'Clear current city'**
  String get clearCurrentCity;

  /// No description provided for @canSelectUpLanguages.
  ///
  /// In en, this message translates to:
  /// **'You can select up to {maxLanguages} languages'**
  String canSelectUpLanguages(Object maxLanguages);

  /// No description provided for @canSelectUpInterests.
  ///
  /// In en, this message translates to:
  /// **'You can select up to {maxInterests} interests'**
  String canSelectUpInterests(Object maxInterests);

  /// No description provided for @languagesSpoken.
  ///
  /// In en, this message translates to:
  /// **'Languages Spoken'**
  String get languagesSpoken;

  /// No description provided for @selectLanguagesSpeakMax.
  ///
  /// In en, this message translates to:
  /// **'Select languages you speak ({maxLanguages} max)'**
  String selectLanguagesSpeakMax(Object maxLanguages);

  /// No description provided for @interests.
  ///
  /// In en, this message translates to:
  /// **'Interests'**
  String get interests;

  /// No description provided for @whatExcitesMostMax.
  ///
  /// In en, this message translates to:
  /// **'What excites you most? ({maxInterests} max)'**
  String whatExcitesMostMax(Object maxInterests);

  /// No description provided for @addAnother.
  ///
  /// In en, this message translates to:
  /// **'Add Another'**
  String get addAnother;

  /// No description provided for @canSelectUpTravelStyles.
  ///
  /// In en, this message translates to:
  /// **'You can select up to {maxSelection} travel styles'**
  String canSelectUpTravelStyles(Object maxSelection);

  /// No description provided for @travelStyle.
  ///
  /// In en, this message translates to:
  /// **'Travel Style'**
  String get travelStyle;

  /// No description provided for @howDoLoveTravelMax.
  ///
  /// In en, this message translates to:
  /// **'How do you love to travel? ({maxSelection} max)'**
  String howDoLoveTravelMax(Object maxSelection);

  /// No description provided for @destinations.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get destinations;

  /// No description provided for @hotels.
  ///
  /// In en, this message translates to:
  /// **'Hotels'**
  String get hotels;

  /// No description provided for @trips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get trips;

  /// No description provided for @localGuides.
  ///
  /// In en, this message translates to:
  /// **'Local guides'**
  String get localGuides;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @discoverDestinationsHotelsHiddenGemsWere.
  ///
  /// In en, this message translates to:
  /// **'Discover destinations, hotels and hidden gems. We\'re building something special for you.'**
  String get discoverDestinationsHotelsHiddenGemsWere;

  /// No description provided for @greetingFallbackName.
  ///
  /// In en, this message translates to:
  /// **'there'**
  String get greetingFallbackName;

  /// No description provided for @reportThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks, we\'ll review this {noun}'**
  String reportThanks(String noun);

  /// No description provided for @reportAlreadySent.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already reported this {noun}. We\'re reviewing it.'**
  String reportAlreadySent(String noun);

  /// No description provided for @reportTargetGone.
  ///
  /// In en, this message translates to:
  /// **'This {noun} is no longer available.'**
  String reportTargetGone(String noun);

  /// No description provided for @reportTargetClosed.
  ///
  /// In en, this message translates to:
  /// **'This {noun} can no longer be reported.'**
  String reportTargetClosed(String noun);

  /// No description provided for @serverDidNotConfirmRequestedHidden.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm the requested hidden state'**
  String get serverDidNotConfirmRequestedHidden;

  /// No description provided for @unableUpdatePostTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to update this post. Please try again.'**
  String get unableUpdatePostTryAgain;

  /// No description provided for @unableLoadAccountTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your account. Please try again.'**
  String get unableLoadAccountTryAgain;

  /// No description provided for @postUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This post is unavailable.'**
  String get postUnavailable;

  /// No description provided for @unableLoadPostsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load posts. Please try again.'**
  String get unableLoadPostsTryAgain;

  /// No description provided for @invalidHiddenPostResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid hidden post response'**
  String get invalidHiddenPostResponse;

  /// No description provided for @unableReadAccountTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read your account. Please try again.'**
  String get unableReadAccountTryAgain;

  /// No description provided for @unableLoadFollowingCountTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your following count. Please try again.'**
  String get unableLoadFollowingCountTryAgain;

  /// No description provided for @unableReadProfilePostsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read profile posts. Please try again.'**
  String get unableReadProfilePostsTryAgain;

  /// No description provided for @serverReturnedInvalidAuthorPostsTry.
  ///
  /// In en, this message translates to:
  /// **'The server returned invalid author posts. Please try again.'**
  String get serverReturnedInvalidAuthorPostsTry;

  /// No description provided for @unableLoadProfilePostsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load profile posts. Please try again.'**
  String get unableLoadProfilePostsTryAgain;

  /// No description provided for @serverDidNotConfirmBookmarkRefresh.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm the bookmark. Please refresh and try again.'**
  String get serverDidNotConfirmBookmarkRefresh;

  /// No description provided for @unableUpdateBookmarkTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to update the bookmark. Please try again.'**
  String get unableUpdateBookmarkTryAgain;

  /// No description provided for @unableLoadSavedPostsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load saved posts. Please try again.'**
  String get unableLoadSavedPostsTryAgain;

  /// No description provided for @unableDeletePostTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to delete the post. Please try again.'**
  String get unableDeletePostTryAgain;

  /// No description provided for @serverDidNotConfirmCommentingChange.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm the commenting change. Please refresh and try again.'**
  String get serverDidNotConfirmCommentingChange;

  /// No description provided for @unableUpdateCommentingTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to update commenting. Please try again.'**
  String get unableUpdateCommentingTryAgain;

  /// No description provided for @invalidFeedResponseFormat.
  ///
  /// In en, this message translates to:
  /// **'Invalid feed response format'**
  String get invalidFeedResponseFormat;

  /// No description provided for @unableReadFeedResponse.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the feed response'**
  String get unableReadFeedResponse;

  /// No description provided for @spamOrScam.
  ///
  /// In en, this message translates to:
  /// **'Spam or scam'**
  String get spamOrScam;

  /// No description provided for @harassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get harassment;

  /// No description provided for @inappropriateContent.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get inappropriateContent;

  /// No description provided for @somethingElse.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get somethingElse;

  /// No description provided for @unableConfirmReportRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to confirm the report. Please retry.'**
  String get unableConfirmReportRetry;

  /// No description provided for @unableSendReportTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to send the report. Please try again.'**
  String get unableSendReportTryAgain;

  /// No description provided for @noInternetConnection.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get noInternetConnection;

  /// No description provided for @couldntLoadTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load. Try again.'**
  String get couldntLoadTryAgain;

  /// No description provided for @storyPublishedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Story published successfully'**
  String get storyPublishedSuccessfully;

  /// No description provided for @postHidden.
  ///
  /// In en, this message translates to:
  /// **'Post hidden'**
  String get postHidden;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @loadingPosts.
  ///
  /// In en, this message translates to:
  /// **'Loading posts'**
  String get loadingPosts;

  /// No description provided for @noPostsYet.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get noPostsYet;

  /// No description provided for @newPostsFromPeopleFollowWill.
  ///
  /// In en, this message translates to:
  /// **'New posts from people you follow will appear here.'**
  String get newPostsFromPeopleFollowWill;

  /// No description provided for @commonLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get commonLoadMore;

  /// No description provided for @loadingMorePosts.
  ///
  /// In en, this message translates to:
  /// **'Loading more posts'**
  String get loadingMorePosts;

  /// No description provided for @postNoun.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postNoun;

  /// No description provided for @postOptions.
  ///
  /// In en, this message translates to:
  /// **'Post options'**
  String get postOptions;

  /// No description provided for @signInAgainViewPost.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to view this post.'**
  String get signInAgainViewPost;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get tabExplore;

  /// No description provided for @tabBuddies.
  ///
  /// In en, this message translates to:
  /// **'Buddies'**
  String get tabBuddies;

  /// No description provided for @tabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// No description provided for @dontFollowAnyoneYet.
  ///
  /// In en, this message translates to:
  /// **'You don’t follow anyone yet.'**
  String get dontFollowAnyoneYet;

  /// No description provided for @followPeopleSeeTheirStoriesAdventures.
  ///
  /// In en, this message translates to:
  /// **'Follow people to see their stories, adventures, and latest posts here.'**
  String get followPeopleSeeTheirStoriesAdventures;

  /// No description provided for @explorePeople.
  ///
  /// In en, this message translates to:
  /// **'Explore People'**
  String get explorePeople;

  /// No description provided for @commonYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get commonYou;

  /// No description provided for @moreStories.
  ///
  /// In en, this message translates to:
  /// **'More Stories'**
  String get moreStories;

  /// No description provided for @unseenStoriesSuffix.
  ///
  /// In en, this message translates to:
  /// **', unseen stories'**
  String get unseenStoriesSuffix;

  /// No description provided for @viewerUnavailableSuffix.
  ///
  /// In en, this message translates to:
  /// **', viewer unavailable'**
  String get viewerUnavailableSuffix;

  /// No description provided for @forYou.
  ///
  /// In en, this message translates to:
  /// **'For You'**
  String get forYou;

  /// No description provided for @feedFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get feedFollowing;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @hello.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get hello;

  /// No description provided for @helloComma.
  ///
  /// In en, this message translates to:
  /// **'Hello, '**
  String get helloComma;

  /// No description provided for @discoverConnectExplore.
  ///
  /// In en, this message translates to:
  /// **'Discover. Connect. Explore.'**
  String get discoverConnectExplore;

  /// No description provided for @unreadMessages.
  ///
  /// In en, this message translates to:
  /// **'{count} unread messages'**
  String unreadMessages(Object count);

  /// No description provided for @unreadNotifications.
  ///
  /// In en, this message translates to:
  /// **'{badgeCount} unread notifications'**
  String unreadNotifications(Object badgeCount);

  /// No description provided for @deleteThisPost.
  ///
  /// In en, this message translates to:
  /// **'Delete this post?'**
  String get deleteThisPost;

  /// No description provided for @actionCantUndone.
  ///
  /// In en, this message translates to:
  /// **'This action can’t be undone.'**
  String get actionCantUndone;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @unableCopyLinkTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to copy the link. Please try again.'**
  String get unableCopyLinkTryAgain;

  /// No description provided for @commentingTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'Commenting turned off'**
  String get commentingTurnedOff;

  /// No description provided for @commentingTurnedOn.
  ///
  /// In en, this message translates to:
  /// **'Commenting turned on'**
  String get commentingTurnedOn;

  /// No description provided for @postDeleted.
  ///
  /// In en, this message translates to:
  /// **'Post deleted'**
  String get postDeleted;

  /// No description provided for @turnOnCommenting.
  ///
  /// In en, this message translates to:
  /// **'Turn on commenting'**
  String get turnOnCommenting;

  /// No description provided for @turnOffCommenting.
  ///
  /// In en, this message translates to:
  /// **'Turn off commenting'**
  String get turnOffCommenting;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @deletePost.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get deletePost;

  /// No description provided for @commonUnfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get commonUnfollow;

  /// No description provided for @notInterested.
  ///
  /// In en, this message translates to:
  /// **'Not interested'**
  String get notInterested;

  /// No description provided for @hidePost.
  ///
  /// In en, this message translates to:
  /// **'Hide post'**
  String get hidePost;

  /// No description provided for @commonReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get commonReport;

  /// No description provided for @blockUser.
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get blockUser;

  /// No description provided for @thanksWellReviewPost.
  ///
  /// In en, this message translates to:
  /// **'Thanks, we\'ll review this post'**
  String get thanksWellReviewPost;

  /// No description provided for @youveAlreadyReportedPostWereReviewing.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already reported this post. We\'re reviewing it.'**
  String get youveAlreadyReportedPostWereReviewing;

  /// No description provided for @postCanNoLongerReported.
  ///
  /// In en, this message translates to:
  /// **'This post can no longer be reported.'**
  String get postCanNoLongerReported;

  /// No description provided for @gotWellShowFewerPostsLike.
  ///
  /// In en, this message translates to:
  /// **'Got it. We\'ll show you fewer posts like this.'**
  String get gotWellShowFewerPostsLike;

  /// No description provided for @whyReporting.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this?'**
  String get whyReporting;

  /// No description provided for @tellUsMoreOptional.
  ///
  /// In en, this message translates to:
  /// **'Tell us more (optional)'**
  String get tellUsMoreOptional;

  /// No description provided for @submitReport.
  ///
  /// In en, this message translates to:
  /// **'Submit Report'**
  String get submitReport;

  /// No description provided for @suggestedForYouTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggested for You'**
  String get suggestedForYouTitle;

  /// No description provided for @suggestedForYou.
  ///
  /// In en, this message translates to:
  /// **'Suggested for you'**
  String get suggestedForYou;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get seeAll;

  /// No description provided for @noSuggestionsRightNow.
  ///
  /// In en, this message translates to:
  /// **'No suggestions right now'**
  String get noSuggestionsRightNow;

  /// No description provided for @morePeople.
  ///
  /// In en, this message translates to:
  /// **'More people'**
  String get morePeople;

  /// No description provided for @uploadingYourPost.
  ///
  /// In en, this message translates to:
  /// **'Uploading your post'**
  String get uploadingYourPost;

  /// No description provided for @couldntPublishPost.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t publish your post'**
  String get couldntPublishPost;

  /// No description provided for @postPublishedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Post published successfully'**
  String get postPublishedSuccessfully;

  /// No description provided for @photosLimitSentence.
  ///
  /// In en, this message translates to:
  /// **'You can add up to {maxImages} photos.'**
  String photosLimitSentence(Object maxImages);

  /// No description provided for @somePhotosWereSkippedUseJpeg.
  ///
  /// In en, this message translates to:
  /// **'Some photos were skipped. Use JPEG, PNG, GIF or WebP under 20 MB.'**
  String get somePhotosWereSkippedUseJpeg;

  /// No description provided for @unableLoadProfile.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your profile.'**
  String get unableLoadProfile;

  /// No description provided for @couldntUploadPost.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t upload your post.'**
  String get couldntUploadPost;

  /// No description provided for @photosLimit.
  ///
  /// In en, this message translates to:
  /// **'You can add up to {maxImages} photos'**
  String photosLimit(Object maxImages);

  /// No description provided for @unableReadPublishedPostRefreshFeed.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the published post. Please refresh your feed.'**
  String get unableReadPublishedPostRefreshFeed;

  /// No description provided for @unablePublishPostTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to publish your post. Please try again.'**
  String get unablePublishPostTryAgain;

  /// No description provided for @writeSomethingOrAddPhotoBefore.
  ///
  /// In en, this message translates to:
  /// **'Write something or add a photo before publishing.'**
  String get writeSomethingOrAddPhotoBefore;

  /// No description provided for @postsMustCharactersOrFewer.
  ///
  /// In en, this message translates to:
  /// **'Posts must be {maxContentLength} characters or fewer.'**
  String postsMustCharactersOrFewer(Object maxContentLength);

  /// No description provided for @photosHaveNotFinishedUploading.
  ///
  /// In en, this message translates to:
  /// **'Your photos have not finished uploading.'**
  String get photosHaveNotFinishedUploading;

  /// No description provided for @unableOpenCamera.
  ///
  /// In en, this message translates to:
  /// **'Unable to open the camera.'**
  String get unableOpenCamera;

  /// No description provided for @unableOpenPhotos.
  ///
  /// In en, this message translates to:
  /// **'Unable to open your photos.'**
  String get unableOpenPhotos;

  /// No description provided for @createPost.
  ///
  /// In en, this message translates to:
  /// **'Create Post'**
  String get createPost;

  /// No description provided for @closeComposer.
  ///
  /// In en, this message translates to:
  /// **'Close composer'**
  String get closeComposer;

  /// No description provided for @publishPost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get publishPost;

  /// No description provided for @retryProfile.
  ///
  /// In en, this message translates to:
  /// **'Retry profile'**
  String get retryProfile;

  /// No description provided for @whatsOnMind.
  ///
  /// In en, this message translates to:
  /// **'What’s on your mind?'**
  String get whatsOnMind;

  /// No description provided for @addPost.
  ///
  /// In en, this message translates to:
  /// **'Add to your post'**
  String get addPost;

  /// No description provided for @addPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get addPhotos;

  /// No description provided for @takeAPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takeAPhoto;

  /// No description provided for @showKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Show keyboard'**
  String get showKeyboard;

  /// No description provided for @addEmoji.
  ///
  /// In en, this message translates to:
  /// **'Add emoji'**
  String get addEmoji;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @discardPost.
  ///
  /// In en, this message translates to:
  /// **'Discard Post?'**
  String get discardPost;

  /// No description provided for @postWontSaved.
  ///
  /// In en, this message translates to:
  /// **'Your post won’t be saved.'**
  String get postWontSaved;

  /// No description provided for @commonDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get commonDiscard;

  /// No description provided for @commentNoun.
  ///
  /// In en, this message translates to:
  /// **'comment'**
  String get commentNoun;

  /// No description provided for @commentDeleted.
  ///
  /// In en, this message translates to:
  /// **'This comment was deleted.'**
  String get commentDeleted;

  /// No description provided for @waitLikeUpdateFinish.
  ///
  /// In en, this message translates to:
  /// **'Wait for the like update to finish.'**
  String get waitLikeUpdateFinish;

  /// No description provided for @cannotEditComment.
  ///
  /// In en, this message translates to:
  /// **'You cannot edit this comment.'**
  String get cannotEditComment;

  /// No description provided for @cannotDeleteComment.
  ///
  /// In en, this message translates to:
  /// **'You cannot delete this comment.'**
  String get cannotDeleteComment;

  /// No description provided for @unableLoadCommentsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load comments. Please try again.'**
  String get unableLoadCommentsTryAgain;

  /// No description provided for @invalidCommentResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid comment response'**
  String get invalidCommentResponse;

  /// No description provided for @enterAComment.
  ///
  /// In en, this message translates to:
  /// **'Enter a comment.'**
  String get enterAComment;

  /// No description provided for @commentsMust2000CharactersOrFewer.
  ///
  /// In en, this message translates to:
  /// **'Comments must be 2000 characters or fewer.'**
  String get commentsMust2000CharactersOrFewer;

  /// No description provided for @commentsReturnedDifferentThread.
  ///
  /// In en, this message translates to:
  /// **'Comments returned for a different thread'**
  String get commentsReturnedDifferentThread;

  /// No description provided for @commentReturnedDifferentResource.
  ///
  /// In en, this message translates to:
  /// **'Comment returned for a different resource'**
  String get commentReturnedDifferentResource;

  /// No description provided for @commentReturnedDifferentThread.
  ///
  /// In en, this message translates to:
  /// **'Comment returned for a different thread'**
  String get commentReturnedDifferentThread;

  /// No description provided for @invalidCommentDeletionResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid comment deletion response'**
  String get invalidCommentDeletionResponse;

  /// No description provided for @serverDidNotReturnCommentCount.
  ///
  /// In en, this message translates to:
  /// **'The server did not return a comment count'**
  String get serverDidNotReturnCommentCount;

  /// No description provided for @deleteComment.
  ///
  /// In en, this message translates to:
  /// **'Delete comment?'**
  String get deleteComment;

  /// No description provided for @repliesMayAlsoAffectedDeletedReplies.
  ///
  /// In en, this message translates to:
  /// **'Replies may also be affected. Deleted replies are restored individually.'**
  String get repliesMayAlsoAffectedDeletedReplies;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore: {commentNoun}'**
  String restore(Object commentNoun);

  /// No description provided for @comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get comments;

  /// No description provided for @replies.
  ///
  /// In en, this message translates to:
  /// **'Replies'**
  String get replies;

  /// No description provided for @countRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Count refresh failed: {message}'**
  String countRefreshFailed(Object message);

  /// No description provided for @discardComment.
  ///
  /// In en, this message translates to:
  /// **'Discard comment?'**
  String get discardComment;

  /// No description provided for @commentWontPosted.
  ///
  /// In en, this message translates to:
  /// **'Your comment won’t be posted.'**
  String get commentWontPosted;

  /// No description provided for @dismissError.
  ///
  /// In en, this message translates to:
  /// **'Dismiss error'**
  String get dismissError;

  /// No description provided for @editingComment.
  ///
  /// In en, this message translates to:
  /// **'Editing comment'**
  String get editingComment;

  /// No description provided for @replyingTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {value}'**
  String replyingTo(Object value);

  /// No description provided for @user.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get user;

  /// No description provided for @newCommentsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'New comments are unavailable.'**
  String get newCommentsUnavailable;

  /// No description provided for @editComment.
  ///
  /// In en, this message translates to:
  /// **'Edit comment'**
  String get editComment;

  /// No description provided for @addAComment.
  ///
  /// In en, this message translates to:
  /// **'Add a comment'**
  String get addAComment;

  /// No description provided for @addAReply.
  ///
  /// In en, this message translates to:
  /// **'Add a reply'**
  String get addAReply;

  /// No description provided for @commonSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get commonSend;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @mediaComment.
  ///
  /// In en, this message translates to:
  /// **'Media comment'**
  String get mediaComment;

  /// No description provided for @noCommentsYet.
  ///
  /// In en, this message translates to:
  /// **'No comments yet'**
  String get noCommentsYet;

  /// No description provided for @noRepliesYet.
  ///
  /// In en, this message translates to:
  /// **'No replies yet'**
  String get noRepliesYet;

  /// No description provided for @loadMoreReplies.
  ///
  /// In en, this message translates to:
  /// **'Load more replies'**
  String get loadMoreReplies;

  /// No description provided for @commonReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get commonReply;

  /// No description provided for @hideReplies.
  ///
  /// In en, this message translates to:
  /// **'Hide replies'**
  String get hideReplies;

  /// No description provided for @viewReplies.
  ///
  /// In en, this message translates to:
  /// **'View replies'**
  String get viewReplies;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View {countLabel}'**
  String view(Object countLabel);

  /// No description provided for @comment.
  ///
  /// In en, this message translates to:
  /// **'{value} comment, {countLabel}'**
  String comment(Object value, Object countLabel);

  /// No description provided for @unlike.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get unlike;

  /// No description provided for @commentOptions.
  ///
  /// In en, this message translates to:
  /// **'Comment options'**
  String get commentOptions;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @likeStatusUnavailableRefresh.
  ///
  /// In en, this message translates to:
  /// **'Like status is unavailable. Please refresh.'**
  String get likeStatusUnavailableRefresh;

  /// No description provided for @unableUpdateLikeTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to update like. Please try again.'**
  String get unableUpdateLikeTryAgain;

  /// No description provided for @likeUpdated.
  ///
  /// In en, this message translates to:
  /// **'Like updated. {message}'**
  String likeUpdated(Object message);

  /// No description provided for @unableReadLikeResponseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the like response. Please try again.'**
  String get unableReadLikeResponseTryAgain;

  /// No description provided for @contentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This content is unavailable.'**
  String get contentUnavailable;

  /// No description provided for @unableReadLikesTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read likes. Please try again.'**
  String get unableReadLikesTryAgain;

  /// No description provided for @likedBy.
  ///
  /// In en, this message translates to:
  /// **'Liked by'**
  String get likedBy;

  /// No description provided for @noLikesYet.
  ///
  /// In en, this message translates to:
  /// **'No likes yet'**
  String get noLikesYet;

  /// No description provided for @userOptions.
  ///
  /// In en, this message translates to:
  /// **'User options'**
  String get userOptions;

  /// No description provided for @signInViewSavedPosts.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to view saved posts.'**
  String get signInViewSavedPosts;

  /// No description provided for @signInSavePosts.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to save posts.'**
  String get signInSavePosts;

  /// No description provided for @bookmarkStatusUnavailableRefresh.
  ///
  /// In en, this message translates to:
  /// **'Bookmark status is unavailable. Please refresh.'**
  String get bookmarkStatusUnavailableRefresh;

  /// No description provided for @serverDidNotConfirmBookmark.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm the bookmark.'**
  String get serverDidNotConfirmBookmark;

  /// No description provided for @unableReadSavedPostsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read saved posts. Please try again.'**
  String get unableReadSavedPostsTryAgain;

  /// No description provided for @noSavedItemsYet.
  ///
  /// In en, this message translates to:
  /// **'No saved items yet'**
  String get noSavedItemsYet;

  /// No description provided for @savePostsHotelsFindThemHere.
  ///
  /// In en, this message translates to:
  /// **'Save posts and hotels to find them here.'**
  String get savePostsHotelsFindThemHere;

  /// No description provided for @savePostsFindThemHere.
  ///
  /// In en, this message translates to:
  /// **'Save posts to find them here.'**
  String get savePostsFindThemHere;

  /// No description provided for @loadSavedPosts.
  ///
  /// In en, this message translates to:
  /// **'Load your saved posts.'**
  String get loadSavedPosts;

  /// No description provided for @peopleCount.
  ///
  /// In en, this message translates to:
  /// **'{count} people'**
  String peopleCount(int count);

  /// No description provided for @sentToPeople.
  ///
  /// In en, this message translates to:
  /// **'Sent to {count} people'**
  String sentToPeople(int count);

  /// No description provided for @unableReadPeopleTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read people. Please try again.'**
  String get unableReadPeopleTryAgain;

  /// No description provided for @unableLoadPeopleTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load people. Please try again.'**
  String get unableLoadPeopleTryAgain;

  /// No description provided for @postCannotShared.
  ///
  /// In en, this message translates to:
  /// **'This post cannot be shared.'**
  String get postCannotShared;

  /// No description provided for @mayNotHaveBeenSent.
  ///
  /// In en, this message translates to:
  /// **'May not have been sent to {name}.'**
  String mayNotHaveBeenSent(Object name);

  /// No description provided for @youCantMessage.
  ///
  /// In en, this message translates to:
  /// **'You can\'t message {name}.'**
  String youCantMessage(Object name);

  /// No description provided for @cantSeePost.
  ///
  /// In en, this message translates to:
  /// **'{name} can\'t see this post.'**
  String cantSeePost(Object name);

  /// No description provided for @unableSendTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to send. Please try again.'**
  String get unableSendTryAgain;

  /// No description provided for @postNoLongerAvailable.
  ///
  /// In en, this message translates to:
  /// **'This post is no longer available.'**
  String get postNoLongerAvailable;

  /// No description provided for @postOnTravibe.
  ///
  /// In en, this message translates to:
  /// **'A post on Travibe.'**
  String get postOnTravibe;

  /// No description provided for @onlyPublicPostsCanShared.
  ///
  /// In en, this message translates to:
  /// **'Only public posts can be shared.'**
  String get onlyPublicPostsCanShared;

  /// No description provided for @sentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent to {name}'**
  String sentTo(Object name);

  /// No description provided for @messageDidntSend.
  ///
  /// In en, this message translates to:
  /// **'{label}. Your message didn\'t send to {who}.'**
  String messageDidntSend(Object label, Object who);

  /// No description provided for @copyLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy Link'**
  String get copyLinkTitle;

  /// No description provided for @moreOptions2.
  ///
  /// In en, this message translates to:
  /// **'More Options'**
  String get moreOptions2;

  /// No description provided for @unableOpenSharingOptionsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to open sharing options. Please try again.'**
  String get unableOpenSharingOptionsTryAgain;

  /// No description provided for @sendPost.
  ///
  /// In en, this message translates to:
  /// **'Send Post'**
  String get sendPost;

  /// No description provided for @searchMustContain3100Characters.
  ///
  /// In en, this message translates to:
  /// **'Search must contain 3–100 characters.'**
  String get searchMustContain3100Characters;

  /// No description provided for @loadingPeople.
  ///
  /// In en, this message translates to:
  /// **'Loading people'**
  String get loadingPeople;

  /// No description provided for @noSuggestedPeopleYet.
  ///
  /// In en, this message translates to:
  /// **'No suggested people yet.'**
  String get noSuggestedPeopleYet;

  /// No description provided for @noPeopleFound.
  ///
  /// In en, this message translates to:
  /// **'No people found.'**
  String get noPeopleFound;

  /// No description provided for @commonLoading2.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get commonLoading2;

  /// No description provided for @retryPeople.
  ///
  /// In en, this message translates to:
  /// **'Retry people'**
  String get retryPeople;

  /// No description provided for @writeMessage.
  ///
  /// In en, this message translates to:
  /// **'Write Message'**
  String get writeMessage;

  /// No description provided for @commonSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get commonSending;

  /// No description provided for @openingShareAction.
  ///
  /// In en, this message translates to:
  /// **'Opening share action'**
  String get openingShareAction;

  /// No description provided for @unableSearch.
  ///
  /// In en, this message translates to:
  /// **'Unable to search {people}. Please try again.'**
  String unableSearch(Object people);

  /// No description provided for @unableReadUserSearchResponseRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the user search response. Please retry.'**
  String get unableReadUserSearchResponseRetry;

  /// No description provided for @unableSearchPeopleTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to search people. Please try again.'**
  String get unableSearchPeopleTryAgain;

  /// No description provided for @unableReadPostSearchResponseRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the post search response. Please retry.'**
  String get unableReadPostSearchResponseRetry;

  /// No description provided for @unableSearchPostsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to search posts. Please try again.'**
  String get unableSearchPostsTryAgain;

  /// No description provided for @unableReadUserSearchListResponse.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the user search/list response. Please retry.'**
  String get unableReadUserSearchListResponse;

  /// No description provided for @typeAtLeast3CharactersSearch.
  ///
  /// In en, this message translates to:
  /// **'Type at least 3 characters to search'**
  String get typeAtLeast3CharactersSearch;

  /// No description provided for @useNoMoreThan100Characters.
  ///
  /// In en, this message translates to:
  /// **'Use no more than 100 characters'**
  String get useNoMoreThan100Characters;

  /// No description provided for @noPeopleFound2.
  ///
  /// In en, this message translates to:
  /// **'No people found for “{searchTerm}”'**
  String noPeopleFound2(Object searchTerm);

  /// No description provided for @searchTravelersPosts.
  ///
  /// In en, this message translates to:
  /// **'Search for travelers, posts..'**
  String get searchTravelersPosts;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @noPostsFound.
  ///
  /// In en, this message translates to:
  /// **'No posts found'**
  String get noPostsFound;

  /// No description provided for @postsTab.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get postsTab;

  /// No description provided for @peopleTab.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get peopleTab;

  /// No description provided for @unblockUserBeforeChangingFollowStatus.
  ///
  /// In en, this message translates to:
  /// **'Unblock this user before changing follow status.'**
  String get unblockUserBeforeChangingFollowStatus;

  /// No description provided for @followReturnedDifferentUser.
  ///
  /// In en, this message translates to:
  /// **'Follow returned a different user'**
  String get followReturnedDifferentUser;

  /// No description provided for @userUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This user is unavailable.'**
  String get userUnavailable;

  /// No description provided for @unableUpdateFollowStatusTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to update follow status. Please try again.'**
  String get unableUpdateFollowStatusTryAgain;

  /// No description provided for @cantFollowAccount.
  ///
  /// In en, this message translates to:
  /// **'You can\'t follow this account.'**
  String get cantFollowAccount;

  /// No description provided for @alreadyFollowOrRequestedAccount.
  ///
  /// In en, this message translates to:
  /// **'You already follow or requested this account.'**
  String get alreadyFollowOrRequestedAccount;

  /// No description provided for @followRequestAlreadyHandled.
  ///
  /// In en, this message translates to:
  /// **'This follow request was already handled.'**
  String get followRequestAlreadyHandled;

  /// No description provided for @requestAlreadyHandled.
  ///
  /// In en, this message translates to:
  /// **'This request was already handled.'**
  String get requestAlreadyHandled;

  /// No description provided for @invalidFollowStatusResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid follow status response'**
  String get invalidFollowStatusResponse;

  /// No description provided for @invalidFollowResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid follow response'**
  String get invalidFollowResponse;

  /// No description provided for @serverDidNotConfirmFollowerRemoval.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm follower removal. Please refresh.'**
  String get serverDidNotConfirmFollowerRemoval;

  /// No description provided for @followStatusReturnedDifferentUser.
  ///
  /// In en, this message translates to:
  /// **'Follow status returned a different user'**
  String get followStatusReturnedDifferentUser;

  /// No description provided for @invalidUserListResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid user list response'**
  String get invalidUserListResponse;

  /// No description provided for @removeFollower.
  ///
  /// In en, this message translates to:
  /// **'Remove follower?'**
  String get removeFollower;

  /// No description provided for @removeFromFollowers.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from your followers?'**
  String removeFromFollowers(Object name);

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @suggestedPeople.
  ///
  /// In en, this message translates to:
  /// **'Suggested people'**
  String get suggestedPeople;

  /// No description provided for @followersTitle.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get followersTitle;

  /// No description provided for @followingTitle.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingTitle;

  /// No description provided for @refreshingPeople.
  ///
  /// In en, this message translates to:
  /// **'Refreshing people'**
  String get refreshingPeople;

  /// No description provided for @noFollowersYet.
  ///
  /// In en, this message translates to:
  /// **'No followers yet'**
  String get noFollowersYet;

  /// No description provided for @notFollowingAnyoneYet.
  ///
  /// In en, this message translates to:
  /// **'Not following anyone yet'**
  String get notFollowingAnyoneYet;

  /// No description provided for @noPeopleYet.
  ///
  /// In en, this message translates to:
  /// **'No people yet'**
  String get noPeopleYet;

  /// No description provided for @travelCommunityJustGettingStarted.
  ///
  /// In en, this message translates to:
  /// **'Your travel community is just getting started'**
  String get travelCommunityJustGettingStarted;

  /// No description provided for @discoverTravelersStartBuildingTravelCommunity.
  ///
  /// In en, this message translates to:
  /// **'Discover travelers and start building your travel community'**
  String get discoverTravelersStartBuildingTravelCommunity;

  /// No description provided for @discoverTravelersInBuddies.
  ///
  /// In en, this message translates to:
  /// **'Discover travelers in Buddies.'**
  String get discoverTravelersInBuddies;

  /// No description provided for @cancelFollowRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel follow request?'**
  String get cancelFollowRequest;

  /// No description provided for @canRequestFollowAccountAgainLater.
  ///
  /// In en, this message translates to:
  /// **'You can request to follow this account again later.'**
  String get canRequestFollowAccountAgainLater;

  /// No description provided for @cancelFollowRequest2.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get cancelFollowRequest2;

  /// No description provided for @keepRequest.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keepRequest;

  /// No description provided for @unfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow {name}?'**
  String unfollow(Object name);

  /// No description provided for @theirPostsWillNoLongerAppear.
  ///
  /// In en, this message translates to:
  /// **'Their posts will no longer appear in your Following feed.'**
  String get theirPostsWillNoLongerAppear;

  /// No description provided for @updatingFollowStatus.
  ///
  /// In en, this message translates to:
  /// **'Updating follow status'**
  String get updatingFollowStatus;

  /// No description provided for @commonUnblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get commonUnblock;

  /// No description provided for @commonBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get commonBlock;

  /// No description provided for @removeFollower2.
  ///
  /// In en, this message translates to:
  /// **'Remove follower'**
  String get removeFollower2;

  /// No description provided for @followsYou.
  ///
  /// In en, this message translates to:
  /// **'Follows you'**
  String get followsYou;

  /// No description provided for @invalidFollowRequestsResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid follow requests response'**
  String get invalidFollowRequestsResponse;

  /// No description provided for @invalidFollowRequestResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid follow request response'**
  String get invalidFollowRequestResponse;

  /// No description provided for @followRequests.
  ///
  /// In en, this message translates to:
  /// **'Follow Requests'**
  String get followRequests;

  /// No description provided for @noFollowRequests.
  ///
  /// In en, this message translates to:
  /// **'No follow requests'**
  String get noFollowRequests;

  /// No description provided for @commonDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get commonDecline;

  /// No description provided for @blockUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Block user?'**
  String get blockUserTitle;

  /// No description provided for @unblockUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Unblock user?'**
  String get unblockUserTitle;

  /// No description provided for @thisUser.
  ///
  /// In en, this message translates to:
  /// **'this user'**
  String get thisUser;

  /// No description provided for @waitUsersFollowRequestFinish.
  ///
  /// In en, this message translates to:
  /// **'Wait for this user’s follow request to finish.'**
  String get waitUsersFollowRequestFinish;

  /// No description provided for @serverDidNotConfirmRequestedBlock.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm the requested block state'**
  String get serverDidNotConfirmRequestedBlock;

  /// No description provided for @unableUpdateBlockStatusTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to update block status. Please try again.'**
  String get unableUpdateBlockStatusTryAgain;

  /// No description provided for @invalidBlockResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid block response'**
  String get invalidBlockResponse;

  /// No description provided for @invalidBlockStatusResponse.
  ///
  /// In en, this message translates to:
  /// **'Invalid block status response'**
  String get invalidBlockStatusResponse;

  /// No description provided for @invalidBlockedUserList.
  ///
  /// In en, this message translates to:
  /// **'Invalid blocked-user list'**
  String get invalidBlockedUserList;

  /// No description provided for @blockExistingFollowsWillRemain.
  ///
  /// In en, this message translates to:
  /// **'Block {thisUser}? Existing follows will remain.'**
  String blockExistingFollowsWillRemain(Object thisUser);

  /// No description provided for @unblockExistingFollowRelationshipsWillRemain.
  ///
  /// In en, this message translates to:
  /// **'Unblock {thisUser}? Existing follow relationships will remain.'**
  String unblockExistingFollowRelationshipsWillRemain(Object thisUser);

  /// No description provided for @buddiesHeadlineAccent.
  ///
  /// In en, this message translates to:
  /// **'adventure'**
  String get buddiesHeadlineAccent;

  /// No description provided for @signInAllowLocation.
  ///
  /// In en, this message translates to:
  /// **'Sign in to allow location.'**
  String get signInAllowLocation;

  /// No description provided for @unableSaveCurrentCityTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to save your current city. Try again.'**
  String get unableSaveCurrentCityTryAgain;

  /// No description provided for @chooseCurrentCityFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose your current city first.'**
  String get chooseCurrentCityFirst;

  /// No description provided for @citySavedRetryTurningOnBuddies.
  ///
  /// In en, this message translates to:
  /// **'Your city is saved. Retry turning on Buddies.'**
  String get citySavedRetryTurningOnBuddies;

  /// No description provided for @unableTurnOnBuddiesTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to turn on Buddies. Try again.'**
  String get unableTurnOnBuddiesTryAgain;

  /// No description provided for @signInDiscoverTravelers.
  ///
  /// In en, this message translates to:
  /// **'Sign in to discover travelers.'**
  String get signInDiscoverTravelers;

  /// No description provided for @unableLoadTravelersTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load travelers. Please try again.'**
  String get unableLoadTravelersTryAgain;

  /// No description provided for @paginationDidNotAdvancePullDown.
  ///
  /// In en, this message translates to:
  /// **'Pagination did not advance. Pull down to refresh.'**
  String get paginationDidNotAdvancePullDown;

  /// No description provided for @recentDestinationCouldNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Recent destination could not be saved.'**
  String get recentDestinationCouldNotSaved;

  /// No description provided for @signInSearchTravelers.
  ///
  /// In en, this message translates to:
  /// **'Sign in to search travelers.'**
  String get signInSearchTravelers;

  /// No description provided for @unableSearchTravelersTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to search travelers. Please try again.'**
  String get unableSearchTravelersTryAgain;

  /// No description provided for @inYourCity.
  ///
  /// In en, this message translates to:
  /// **'In Your City'**
  String get inYourCity;

  /// No description provided for @withSameInterests.
  ///
  /// In en, this message translates to:
  /// **'With Same Interests'**
  String get withSameInterests;

  /// No description provided for @unableReadRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Unable to read recent searches.'**
  String get unableReadRecentSearches;

  /// No description provided for @unableReadTravelerDiscoveryTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read traveler discovery. Please try again.'**
  String get unableReadTravelerDiscoveryTryAgain;

  /// No description provided for @serverReturnedInvalidSearchPageLink.
  ///
  /// In en, this message translates to:
  /// **'The server returned an invalid search page link.'**
  String get serverReturnedInvalidSearchPageLink;

  /// No description provided for @serverReturnedInvalidPaginationLink.
  ///
  /// In en, this message translates to:
  /// **'The server returned an invalid pagination link.'**
  String get serverReturnedInvalidPaginationLink;

  /// No description provided for @serverReturnedUnsafePaginationLink.
  ///
  /// In en, this message translates to:
  /// **'The server returned an unsafe pagination link.'**
  String get serverReturnedUnsafePaginationLink;

  /// No description provided for @unableReadTravelerSearchTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the traveler search. Please try again.'**
  String get unableReadTravelerSearchTryAgain;

  /// No description provided for @unableReadTravelerListTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the traveler list. Please try again.'**
  String get unableReadTravelerListTryAgain;

  /// No description provided for @use1120Characters.
  ///
  /// In en, this message translates to:
  /// **'Use 1–120 characters.'**
  String get use1120Characters;

  /// No description provided for @unableLoadFilterOptions.
  ///
  /// In en, this message translates to:
  /// **'Unable to load {path} options.'**
  String unableLoadFilterOptions(Object path);

  /// No description provided for @retryNamed.
  ///
  /// In en, this message translates to:
  /// **'Retry {title}'**
  String retryNamed(Object title);

  /// No description provided for @optionsAreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Options are unavailable.'**
  String get optionsAreUnavailable;

  /// No description provided for @selectedNamed.
  ///
  /// In en, this message translates to:
  /// **'Selected: {slug}'**
  String selectedNamed(Object slug);

  /// No description provided for @previouslyAppliedSelectionNotInAvailable.
  ///
  /// In en, this message translates to:
  /// **'Previously applied selection; not in the available {title} options'**
  String previouslyAppliedSelectionNotInAvailable(Object title);

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @sessionChangedReopenFilters.
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Reopen filters.'**
  String get sessionChangedReopenFilters;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get gender;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @selectNationality.
  ///
  /// In en, this message translates to:
  /// **'Select nationality'**
  String get selectNationality;

  /// No description provided for @languages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get languages;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @noCurrentCityAvailable.
  ///
  /// In en, this message translates to:
  /// **'No current city is available.'**
  String get noCurrentCityAvailable;

  /// No description provided for @noTravelersFound.
  ///
  /// In en, this message translates to:
  /// **'No travelers found.'**
  String get noTravelersFound;

  /// No description provided for @buddiesHeadline.
  ///
  /// In en, this message translates to:
  /// **'Find people for your next '**
  String get buddiesHeadline;

  /// No description provided for @travelerDiscoveryNotAvailableYet.
  ///
  /// In en, this message translates to:
  /// **'Traveler discovery is not available yet.'**
  String get travelerDiscoveryNotAvailableYet;

  /// No description provided for @noTravelersFoundYet.
  ///
  /// In en, this message translates to:
  /// **'No travelers found yet.'**
  String get noTravelersFoundYet;

  /// No description provided for @destinationSearchUnavailableUntilApiIntegration.
  ///
  /// In en, this message translates to:
  /// **'Destination search is unavailable until API integration is verified'**
  String get destinationSearchUnavailableUntilApiIntegration;

  /// No description provided for @chooseDestination.
  ///
  /// In en, this message translates to:
  /// **'Choose Destination'**
  String get chooseDestination;

  /// No description provided for @searchByDestination.
  ///
  /// In en, this message translates to:
  /// **'Search by destination'**
  String get searchByDestination;

  /// No description provided for @typeAtLeast2CharactersChoose.
  ///
  /// In en, this message translates to:
  /// **'Type at least 2 characters and choose a city.'**
  String get typeAtLeast2CharactersChoose;

  /// No description provided for @noBuddiesFoundInCityYet.
  ///
  /// In en, this message translates to:
  /// **'No buddies found in this city yet.'**
  String get noBuddiesFoundInCityYet;

  /// No description provided for @resultsAvailableButRecentDestinationCould.
  ///
  /// In en, this message translates to:
  /// **'Results are available, but the recent destination could not be saved.'**
  String get resultsAvailableButRecentDestinationCould;

  /// No description provided for @completeYourProfile.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile'**
  String get completeYourProfile;

  /// No description provided for @addMoreDetailsSoPeopleCan.
  ///
  /// In en, this message translates to:
  /// **'Add more details so people can get to know you more.'**
  String get addMoreDetailsSoPeopleCan;

  /// No description provided for @completeProfileAction.
  ///
  /// In en, this message translates to:
  /// **'Complete Profile'**
  String get completeProfileAction;

  /// No description provided for @filtersActive.
  ///
  /// In en, this message translates to:
  /// **'Filters, {count} active'**
  String filtersActive(Object count);

  /// No description provided for @loadingBuddies.
  ///
  /// In en, this message translates to:
  /// **'Loading buddies'**
  String get loadingBuddies;

  /// No description provided for @seeAllNavigationPendingDesignVerification.
  ///
  /// In en, this message translates to:
  /// **'See All — navigation pending design verification'**
  String get seeAllNavigationPendingDesignVerification;

  /// No description provided for @seeAllTravelers.
  ///
  /// In en, this message translates to:
  /// **'See all travelers'**
  String get seeAllTravelers;

  /// No description provided for @loadingTravelers.
  ///
  /// In en, this message translates to:
  /// **'Loading travelers'**
  String get loadingTravelers;

  /// No description provided for @meetPeopleInCity.
  ///
  /// In en, this message translates to:
  /// **'Meet People in Your City'**
  String get meetPeopleInCity;

  /// No description provided for @turnOnVisibilityShareCurrentCity.
  ///
  /// In en, this message translates to:
  /// **'Turn on visibility to share your current city and let others discover you.'**
  String get turnOnVisibilityShareCurrentCity;

  /// No description provided for @turnOnVisibility.
  ///
  /// In en, this message translates to:
  /// **'Turn On Visibility'**
  String get turnOnVisibility;

  /// No description provided for @canTurnOffFromSettings.
  ///
  /// In en, this message translates to:
  /// **'You can turn this off from settings.'**
  String get canTurnOffFromSettings;

  /// No description provided for @youreNowVisibleInBuddies.
  ///
  /// In en, this message translates to:
  /// **'You\'re now visible in Buddies.'**
  String get youreNowVisibleInBuddies;

  /// No description provided for @shareCurrentCitySoTravelersIn.
  ///
  /// In en, this message translates to:
  /// **'Share your current city so travelers in your city can discover you.'**
  String get shareCurrentCitySoTravelersIn;

  /// No description provided for @showMeInBuddies.
  ///
  /// In en, this message translates to:
  /// **'Show me in Buddies'**
  String get showMeInBuddies;

  /// No description provided for @youllAppearTravelersIn.
  ///
  /// In en, this message translates to:
  /// **'You\'ll appear to travelers in {city}.'**
  String youllAppearTravelersIn(Object city);

  /// No description provided for @turnOnAction.
  ///
  /// In en, this message translates to:
  /// **'Turn On'**
  String get turnOnAction;

  /// No description provided for @chooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose City'**
  String get chooseCity;

  /// No description provided for @changeCity.
  ///
  /// In en, this message translates to:
  /// **'Change City'**
  String get changeCity;

  /// No description provided for @wellShowCityNotExactLocation.
  ///
  /// In en, this message translates to:
  /// **'We\'ll show your city, not your exact location.'**
  String get wellShowCityNotExactLocation;

  /// No description provided for @statPost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get statPost;

  /// No description provided for @statPosts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get statPosts;

  /// No description provided for @statFollower.
  ///
  /// In en, this message translates to:
  /// **'Follower'**
  String get statFollower;

  /// No description provided for @statFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get statFollowers;

  /// No description provided for @genderValue.
  ///
  /// In en, this message translates to:
  /// **'{gender}'**
  String genderValue(String gender);

  /// No description provided for @confirmPermanentAccountDeletionBeforeContinuing.
  ///
  /// In en, this message translates to:
  /// **'Confirm permanent account deletion before continuing.'**
  String get confirmPermanentAccountDeletionBeforeContinuing;

  /// No description provided for @signInBeforeDeletingAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in before deleting your account.'**
  String get signInBeforeDeletingAccount;

  /// No description provided for @unableUpdatePasswordRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to update your password. Please retry.'**
  String get unableUpdatePasswordRetry;

  /// No description provided for @currencyHasNotBeenConfirmedAs.
  ///
  /// In en, this message translates to:
  /// **'This currency has not been confirmed as supported.'**
  String get currencyHasNotBeenConfirmedAs;

  /// No description provided for @serverReturnedDifferentAccountReopenSettings.
  ///
  /// In en, this message translates to:
  /// **'The server returned a different account. Reopen Settings.'**
  String get serverReturnedDifferentAccountReopenSettings;

  /// No description provided for @accountChangedReopenProfile.
  ///
  /// In en, this message translates to:
  /// **'Your account changed. Reopen your profile.'**
  String get accountChangedReopenProfile;

  /// No description provided for @unableUpdateSettingsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to update settings. Please try again.'**
  String get unableUpdateSettingsTryAgain;

  /// No description provided for @chooseValidImageFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid image from your gallery.'**
  String get chooseValidImageFromGallery;

  /// No description provided for @openOwnProfileBeforeEditing.
  ///
  /// In en, this message translates to:
  /// **'Open your own profile before editing.'**
  String get openOwnProfileBeforeEditing;

  /// No description provided for @profileChangesWereSavedButReloading.
  ///
  /// In en, this message translates to:
  /// **'Your profile changes were saved, but reloading failed. Retry to continue saving your current city.'**
  String get profileChangesWereSavedButReloading;

  /// No description provided for @unableSaveProfileTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to save your profile. Please try again.'**
  String get unableSaveProfileTryAgain;

  /// No description provided for @sessionChangedReopenSettingsContinue.
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Reopen Settings to continue.'**
  String get sessionChangedReopenSettingsContinue;

  /// No description provided for @unableSendCodeRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to send the code. Please retry.'**
  String get unableSendCodeRetry;

  /// No description provided for @reopenEmailAddressRequestNewCode.
  ///
  /// In en, this message translates to:
  /// **'Reopen Email Address to request a new code.'**
  String get reopenEmailAddressRequestNewCode;

  /// No description provided for @reopenEmailAddressContinue.
  ///
  /// In en, this message translates to:
  /// **'Reopen Email Address to continue.'**
  String get reopenEmailAddressContinue;

  /// No description provided for @sessionChangedReopenSettings.
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Reopen Settings.'**
  String get sessionChangedReopenSettings;

  /// No description provided for @unableLoadProfileTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this profile. Please try again.'**
  String get unableLoadProfileTryAgain;

  /// No description provided for @sessionChangedReopenProfile.
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Reopen your profile.'**
  String get sessionChangedReopenProfile;

  /// No description provided for @reloadOwnProfileBeforeSavingIts.
  ///
  /// In en, this message translates to:
  /// **'Reload your own profile before saving its current city.'**
  String get reloadOwnProfileBeforeSavingIts;

  /// No description provided for @serverReturnedDifferentAccountReopenEdit.
  ///
  /// In en, this message translates to:
  /// **'The server returned a different account. Reopen Edit Profile.'**
  String get serverReturnedDifferentAccountReopenEdit;

  /// No description provided for @profileChangedReopenEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Your profile changed. Reopen Edit Profile.'**
  String get profileChangedReopenEditProfile;

  /// No description provided for @profileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This profile is unavailable.'**
  String get profileUnavailable;

  /// No description provided for @sessionChangedReopenProfile2.
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Reopen this profile.'**
  String get sessionChangedReopenProfile2;

  /// No description provided for @unableSendReportRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to send your report. Please retry.'**
  String get unableSendReportRetry;

  /// No description provided for @unableReadProfileResponseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the profile response. Please try again.'**
  String get unableReadProfileResponseTryAgain;

  /// No description provided for @unableReadSavedCurrentLocationReload.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the saved current location. Reload your profile.'**
  String get unableReadSavedCurrentLocationReload;

  /// No description provided for @chooseValidReportReason.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid report reason.'**
  String get chooseValidReportReason;

  /// No description provided for @serverReturnedDifferentProfileTryAgain.
  ///
  /// In en, this message translates to:
  /// **'The server returned a different profile. Please try again.'**
  String get serverReturnedDifferentProfileTryAgain;

  /// No description provided for @enterFullName1255Characters.
  ///
  /// In en, this message translates to:
  /// **'Enter a full name of 1–255 characters.'**
  String get enterFullName1255Characters;

  /// No description provided for @use330LettersNumbersUnderscores.
  ///
  /// In en, this message translates to:
  /// **'Use 3–30 letters, numbers, underscores or periods.'**
  String get use330LettersNumbersUnderscores;

  /// No description provided for @bioMustAtMost180Characters.
  ///
  /// In en, this message translates to:
  /// **'Bio must be at most 180 characters.'**
  String get bioMustAtMost180Characters;

  /// No description provided for @selectValidTwoLetterCountryCode.
  ///
  /// In en, this message translates to:
  /// **'Select a valid two-letter country code.'**
  String get selectValidTwoLetterCountryCode;

  /// No description provided for @invalidAvatarMediaId.
  ///
  /// In en, this message translates to:
  /// **'Invalid avatar media ID.'**
  String get invalidAvatarMediaId;

  /// No description provided for @select1DistinctOptionsOrExplicitly.
  ///
  /// In en, this message translates to:
  /// **'Select 1–{max} distinct options, or explicitly clear the selection.'**
  String select1DistinctOptionsOrExplicitly(Object max);

  /// No description provided for @unsupportedProfileField.
  ///
  /// In en, this message translates to:
  /// **'Unsupported profile field.'**
  String get unsupportedProfileField;

  /// No description provided for @unableReadConfirmedSettingsRefreshTry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the confirmed settings. Refresh and try again.'**
  String get unableReadConfirmedSettingsRefreshTry;

  /// No description provided for @chooseSettingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Choose a setting to update.'**
  String get chooseSettingUpdate;

  /// No description provided for @invalidSettingsUpdate.
  ///
  /// In en, this message translates to:
  /// **'Invalid settings update.'**
  String get invalidSettingsUpdate;

  /// No description provided for @blockedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Blocked Accounts'**
  String get blockedAccounts;

  /// No description provided for @noBlockedAccounts.
  ///
  /// In en, this message translates to:
  /// **'No blocked accounts'**
  String get noBlockedAccounts;

  /// No description provided for @passwordUpdated2.
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get passwordUpdated2;

  /// No description provided for @currentPasswordFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Current password.'**
  String get currentPasswordFieldTitle;

  /// No description provided for @enterCurrentPassword2.
  ///
  /// In en, this message translates to:
  /// **'enter your current password'**
  String get enterCurrentPassword2;

  /// No description provided for @enterCurrentPassword3.
  ///
  /// In en, this message translates to:
  /// **'Please enter your current password'**
  String get enterCurrentPassword3;

  /// No description provided for @enterNewPassword2.
  ///
  /// In en, this message translates to:
  /// **'enter your new password'**
  String get enterNewPassword2;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirmNewPassword;

  /// No description provided for @renterNewPassword.
  ///
  /// In en, this message translates to:
  /// **'renter your new password'**
  String get renterNewPassword;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @updatePassword.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get updatePassword;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @searchForCurrency.
  ///
  /// In en, this message translates to:
  /// **'Search for currency'**
  String get searchForCurrency;

  /// No description provided for @currencyNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get currencyNone;

  /// No description provided for @deleteYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteYourAccount;

  /// No description provided for @actionCannotUndoneTravibeAccountWill.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone. Your Travibe account will be permanently deleted.'**
  String get actionCannotUndoneTravibeAccountWill;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @deleteMyAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete my Account'**
  String get deleteMyAccount;

  /// No description provided for @deletingAccount.
  ///
  /// In en, this message translates to:
  /// **'Deleting account'**
  String get deletingAccount;

  /// No description provided for @accountProfilePostsMessagesRelatedData.
  ///
  /// In en, this message translates to:
  /// **'Your account, profile, posts, messages, and related data will be permanently deleted.'**
  String get accountProfilePostsMessagesRelatedData;

  /// No description provided for @currentPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPasswordTitle;

  /// No description provided for @problem.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get problem;

  /// No description provided for @whyWantDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Why you want to delete this account?'**
  String get whyWantDeleteAccount;

  /// No description provided for @sessionChangedReopenSettingsBeforeContinuing.
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Reopen Settings before continuing.'**
  String get sessionChangedReopenSettingsBeforeContinuing;

  /// No description provided for @unableLoadOptionsTapEditRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to load options. Tap Edit to retry.'**
  String get unableLoadOptionsTapEditRetry;

  /// No description provided for @clearProfileDetails.
  ///
  /// In en, this message translates to:
  /// **'Clear profile details?'**
  String get clearProfileDetails;

  /// No description provided for @clearingUsernameOrRequiredSelectionsMay.
  ///
  /// In en, this message translates to:
  /// **'Clearing your username or required selections may make your profile incomplete.'**
  String get clearingUsernameOrRequiredSelectionsMay;

  /// No description provided for @clearAndSave.
  ///
  /// In en, this message translates to:
  /// **'Clear and Save'**
  String get clearAndSave;

  /// No description provided for @removeYourCity.
  ///
  /// In en, this message translates to:
  /// **'Remove your city?'**
  String get removeYourCity;

  /// No description provided for @youllHiddenFromBuddiesUntilAdd.
  ///
  /// In en, this message translates to:
  /// **'You\'ll be hidden from Buddies until you add a city.'**
  String get youllHiddenFromBuddiesUntilAdd;

  /// No description provided for @removeCity.
  ///
  /// In en, this message translates to:
  /// **'Remove City'**
  String get removeCity;

  /// No description provided for @unableHideFromBuddiesTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to hide you from Buddies. Try again.'**
  String get unableHideFromBuddiesTryAgain;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @sessionChangedReopenEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Reopen Edit Profile.'**
  String get sessionChangedReopenEditProfile;

  /// No description provided for @selectYourNationality.
  ///
  /// In en, this message translates to:
  /// **'Select your nationality'**
  String get selectYourNationality;

  /// No description provided for @notSpecified.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get notSpecified;

  /// No description provided for @genderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get genderOther;

  /// No description provided for @changeProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changeProfilePhoto;

  /// No description provided for @enterYourFullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get enterYourFullNameHint;

  /// No description provided for @enterYourUsernameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your username'**
  String get enterYourUsernameHint;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @chooseCurrentCity.
  ///
  /// In en, this message translates to:
  /// **'Choose current city'**
  String get chooseCurrentCity;

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get bio;

  /// No description provided for @savingProfile.
  ///
  /// In en, this message translates to:
  /// **'Saving profile'**
  String get savingProfile;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @verifyNewEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify your new email'**
  String get verifyNewEmail;

  /// No description provided for @emailAddressUpdated.
  ///
  /// In en, this message translates to:
  /// **'Your email address was updated'**
  String get emailAddressUpdated;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddress;

  /// No description provided for @verifyNewEmail2.
  ///
  /// In en, this message translates to:
  /// **'Verify New Email'**
  String get verifyNewEmail2;

  /// No description provided for @currentEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Current email address'**
  String get currentEmailAddress;

  /// No description provided for @changeEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Change Email Address'**
  String get changeEmailAddress;

  /// No description provided for @newEmail.
  ///
  /// In en, this message translates to:
  /// **'New email'**
  String get newEmail;

  /// No description provided for @enterNewEmail.
  ///
  /// In en, this message translates to:
  /// **'enter your new email'**
  String get enterNewEmail;

  /// No description provided for @alreadyEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'This is already your email address'**
  String get alreadyEmailAddress;

  /// No description provided for @wellSendOtpNewEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send an OTP to your new email address'**
  String get wellSendOtpNewEmailAddress;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @notVerified.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get notVerified;

  /// No description provided for @confirmYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm your password'**
  String get confirmYourPassword;

  /// No description provided for @enterCurrentPasswordSendCode.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password to send a code to {email}.'**
  String enterCurrentPasswordSendCode(Object email);

  /// No description provided for @sendCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCodeAction;

  /// No description provided for @sendingCode.
  ///
  /// In en, this message translates to:
  /// **'Sending code'**
  String get sendingCode;

  /// No description provided for @viewMyStory.
  ///
  /// In en, this message translates to:
  /// **'View my Story'**
  String get viewMyStory;

  /// No description provided for @myProfilePicture.
  ///
  /// In en, this message translates to:
  /// **'My profile picture'**
  String get myProfilePicture;

  /// No description provided for @unableShareProfileTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to share your profile. Please try again.'**
  String get unableShareProfileTryAgain;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @refreshingProfile.
  ///
  /// In en, this message translates to:
  /// **'Refreshing profile'**
  String get refreshingProfile;

  /// No description provided for @savedHotelsNotLoadedYet.
  ///
  /// In en, this message translates to:
  /// **'Saved hotels are not loaded yet.'**
  String get savedHotelsNotLoadedYet;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @noProfileDetailsDisplay.
  ///
  /// In en, this message translates to:
  /// **'No profile details to display'**
  String get noProfileDetailsDisplay;

  /// No description provided for @somePhotosWereSkippedUseJpeg2.
  ///
  /// In en, this message translates to:
  /// **'Some photos were skipped. Use JPEG, PNG, GIF or WebP up to 20 MB.'**
  String get somePhotosWereSkippedUseJpeg2;

  /// No description provided for @canAddUpScreenshots.
  ///
  /// In en, this message translates to:
  /// **'You can add up to {maxScreenshots} screenshots.'**
  String canAddUpScreenshots(Object maxScreenshots);

  /// No description provided for @thanksWeReceivedReport.
  ///
  /// In en, this message translates to:
  /// **'Thanks, we received your report'**
  String get thanksWeReceivedReport;

  /// No description provided for @reportAProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a Problem'**
  String get reportAProblem;

  /// No description provided for @sendingReport.
  ///
  /// In en, this message translates to:
  /// **'Sending report'**
  String get sendingReport;

  /// No description provided for @describeYourProblem.
  ///
  /// In en, this message translates to:
  /// **'Describe your problem'**
  String get describeYourProblem;

  /// No description provided for @addScreenshotLead.
  ///
  /// In en, this message translates to:
  /// **'Add Screenshot '**
  String get addScreenshotLead;

  /// No description provided for @addScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Add screenshot'**
  String get addScreenshot;

  /// No description provided for @removeScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Remove screenshot'**
  String get removeScreenshot;

  /// No description provided for @loadingSettings.
  ///
  /// In en, this message translates to:
  /// **'Loading settings'**
  String get loadingSettings;

  /// No description provided for @serverSettingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Server settings are unavailable.'**
  String get serverSettingsUnavailable;

  /// No description provided for @retrySettings.
  ///
  /// In en, this message translates to:
  /// **'Retry settings'**
  String get retrySettings;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @activeStatus.
  ///
  /// In en, this message translates to:
  /// **'Active Status'**
  String get activeStatus;

  /// No description provided for @showMeInBuddiesSetting.
  ///
  /// In en, this message translates to:
  /// **'Show Me in Buddies'**
  String get showMeInBuddiesSetting;

  /// No description provided for @showCurrentCity.
  ///
  /// In en, this message translates to:
  /// **'Show your current city.'**
  String get showCurrentCity;

  /// No description provided for @privateAccount.
  ///
  /// In en, this message translates to:
  /// **'Private Account'**
  String get privateAccount;

  /// No description provided for @appPreferences.
  ///
  /// In en, this message translates to:
  /// **'App Preferences'**
  String get appPreferences;

  /// No description provided for @commonSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get commonSaving;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @pushNotifications.
  ///
  /// In en, this message translates to:
  /// **'Push Notifications'**
  String get pushNotifications;

  /// No description provided for @receiveNotificationsOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Receive notifications on your phone'**
  String get receiveNotificationsOnPhone;

  /// No description provided for @helpLegal.
  ///
  /// In en, this message translates to:
  /// **'Help & Legal'**
  String get helpLegal;

  /// No description provided for @logOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logOutTitle;

  /// No description provided for @switchToPublic.
  ///
  /// In en, this message translates to:
  /// **'Switch to public?'**
  String get switchToPublic;

  /// No description provided for @allPendingFollowRequestsWillAccepted.
  ///
  /// In en, this message translates to:
  /// **'All pending follow requests will be accepted.'**
  String get allPendingFollowRequestsWillAccepted;

  /// No description provided for @switchToPublic2.
  ///
  /// In en, this message translates to:
  /// **'Switch to public'**
  String get switchToPublic2;

  /// No description provided for @settingsAndPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Settings and Privacy'**
  String get settingsAndPrivacy;

  /// No description provided for @storyStyle.
  ///
  /// In en, this message translates to:
  /// **'Story Style'**
  String get storyStyle;

  /// No description provided for @savingSetting.
  ///
  /// In en, this message translates to:
  /// **'Saving setting'**
  String get savingSetting;

  /// No description provided for @commonUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get commonUnavailable;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard Changes?'**
  String get discardChanges;

  /// No description provided for @haveUnsavedChangesSureWantLeave.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Are you sure you want to leave?'**
  String get haveUnsavedChangesSureWantLeave;

  /// No description provided for @requestedFollow.
  ///
  /// In en, this message translates to:
  /// **'Requested to follow you.'**
  String get requestedFollow;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out?'**
  String get logOut;

  /// No description provided for @sureWantLogOutTravibe.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out of Travibe?'**
  String get sureWantLogOutTravibe;

  /// No description provided for @loggingOut.
  ///
  /// In en, this message translates to:
  /// **'Logging out'**
  String get loggingOut;

  /// No description provided for @sessionChangedCloseDialogReopenSettings.
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Close this dialog and reopen Settings.'**
  String get sessionChangedCloseDialogReopenSettings;

  /// No description provided for @unblockUser.
  ///
  /// In en, this message translates to:
  /// **'Unblock user'**
  String get unblockUser;

  /// No description provided for @shareProfile.
  ///
  /// In en, this message translates to:
  /// **'Share profile'**
  String get shareProfile;

  /// No description provided for @copyProfileLink.
  ///
  /// In en, this message translates to:
  /// **'Copy profile link'**
  String get copyProfileLink;

  /// No description provided for @reportUser.
  ///
  /// In en, this message translates to:
  /// **'Report user'**
  String get reportUser;

  /// No description provided for @profileOptions.
  ///
  /// In en, this message translates to:
  /// **'Profile options'**
  String get profileOptions;

  /// No description provided for @unableCompleteActionRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to complete this action. Please retry.'**
  String get unableCompleteActionRetry;

  /// No description provided for @willNoLongerFollow.
  ///
  /// In en, this message translates to:
  /// **'{displayName} will no longer follow you.'**
  String willNoLongerFollow(Object displayName);

  /// No description provided for @reportSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Report submitted.'**
  String get reportSubmitted;

  /// No description provided for @opening.
  ///
  /// In en, this message translates to:
  /// **'Opening…'**
  String get opening;

  /// No description provided for @messageAction.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageAction;

  /// No description provided for @accountPrivate.
  ///
  /// In en, this message translates to:
  /// **'This account is private'**
  String get accountPrivate;

  /// No description provided for @followAccountSeeTheirPosts.
  ///
  /// In en, this message translates to:
  /// **'Follow this account to see their posts'**
  String get followAccountSeeTheirPosts;

  /// No description provided for @shareProfileButton.
  ///
  /// In en, this message translates to:
  /// **'Share Profile'**
  String get shareProfileButton;

  /// No description provided for @profilePictureOptions.
  ///
  /// In en, this message translates to:
  /// **'Profile picture options'**
  String get profilePictureOptions;

  /// No description provided for @addStory.
  ///
  /// In en, this message translates to:
  /// **'Add story'**
  String get addStory;

  /// No description provided for @uploadingYourPicture.
  ///
  /// In en, this message translates to:
  /// **'Uploading your picture'**
  String get uploadingYourPicture;

  /// No description provided for @couldntUploadPicture.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t upload your picture'**
  String get couldntUploadPicture;

  /// No description provided for @pictureUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Picture updated successfully'**
  String get pictureUpdatedSuccessfully;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @travelerHasntSharedAnyPostsYet.
  ///
  /// In en, this message translates to:
  /// **'This traveler hasn’t shared any posts yet.'**
  String get travelerHasntSharedAnyPostsYet;

  /// No description provided for @postHiddenFromFeedsRemainsVisible.
  ///
  /// In en, this message translates to:
  /// **'Post hidden from feeds. It remains visible on this profile.'**
  String get postHiddenFromFeedsRemainsVisible;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @savedTab.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedTab;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get myProfile;

  /// No description provided for @commonSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get commonSettings;

  /// No description provided for @notificationText.
  ///
  /// In en, this message translates to:
  /// **'{type, select, post_liked{liked your post} story_liked{liked your story} comment_liked{liked your comment} post_commented{commented on your post} comment_replied{replied to your comment} user_followed{followed you} follow_requested{requested to follow you} follow_request_accepted{accepted your follow request} message_received{sent you a message} user_mentioned{mentioned you} story_reshared{reshared your story} reel_published{Your reel is live} reel_failed{Your reel couldn\'t be published} other{New notification}}'**
  String notificationText(String type);

  /// No description provided for @notificationTextOthers.
  ///
  /// In en, this message translates to:
  /// **'{type, select, post_liked{liked your post} story_liked{liked your story} comment_liked{liked your comment} post_commented{commented on your post} comment_replied{replied to your comment} user_followed{followed you} follow_requested{requested to follow you} follow_request_accepted{accepted your follow request} message_received{sent you a message} user_mentioned{mentioned you} story_reshared{reshared your story} reel_published{Your reel is live} reel_failed{Your reel couldn\'t be published} other{New notification}}'**
  String notificationTextOthers(String type);

  /// No description provided for @notificationWithOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{and 1 other {text}} other{and {count} others {text}}}'**
  String notificationWithOthers(int count, String text);

  /// No description provided for @notificationExcerpt.
  ///
  /// In en, this message translates to:
  /// **'{type, select, post_commented{commented} comment_replied{replied to your comment} other{mentioned you}}: {excerpt}'**
  String notificationExcerpt(String type, String excerpt);

  /// No description provided for @notificationStoryMention.
  ///
  /// In en, this message translates to:
  /// **'mentioned you in a story.'**
  String get notificationStoryMention;

  /// No description provided for @notificationStoryReply.
  ///
  /// In en, this message translates to:
  /// **'replied to your story'**
  String get notificationStoryReply;

  /// No description provided for @notificationMessageRequest.
  ///
  /// In en, this message translates to:
  /// **'sent you a message request'**
  String get notificationMessageRequest;

  /// No description provided for @mutualFollowers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 mutual follower} other{{count} mutual followers}}'**
  String mutualFollowers(int count);

  /// No description provided for @unableLoadNotificationCount.
  ///
  /// In en, this message translates to:
  /// **'Unable to load notification count.'**
  String get unableLoadNotificationCount;

  /// No description provided for @unableMarkNotificationsAsReadRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to mark notifications as read. Please retry.'**
  String get unableMarkNotificationsAsReadRetry;

  /// No description provided for @unsupportedNotificationDevice.
  ///
  /// In en, this message translates to:
  /// **'Unsupported notification device.'**
  String get unsupportedNotificationDevice;

  /// No description provided for @unableConfirmDeviceRegistrationRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to confirm device registration. Please retry.'**
  String get unableConfirmDeviceRegistrationRetry;

  /// No description provided for @invalidDeviceRecord.
  ///
  /// In en, this message translates to:
  /// **'Invalid device record.'**
  String get invalidDeviceRecord;

  /// No description provided for @unableConfirmDeviceRemovalRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to confirm device removal. Please retry.'**
  String get unableConfirmDeviceRemovalRetry;

  /// No description provided for @signInAgainSynchronizeNotifications.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to synchronize notifications.'**
  String get signInAgainSynchronizeNotifications;

  /// No description provided for @verifyEmailAccountAccessEnableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Verify your email and account access to enable notifications.'**
  String get verifyEmailAccountAccessEnableNotifications;

  /// No description provided for @unableReadNotificationCountRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read notification count. Please retry.'**
  String get unableReadNotificationCountRetry;

  /// No description provided for @notification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get notification;

  /// No description provided for @accountSessionChanged2.
  ///
  /// In en, this message translates to:
  /// **'Account session changed.'**
  String get accountSessionChanged2;

  /// No description provided for @storyHasExpired.
  ///
  /// In en, this message translates to:
  /// **'This Story has expired.'**
  String get storyHasExpired;

  /// No description provided for @commentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This comment is unavailable.'**
  String get commentUnavailable;

  /// No description provided for @conversationDetailsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Conversation details are unavailable.'**
  String get conversationDetailsUnavailable;

  /// No description provided for @conversationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This conversation is unavailable.'**
  String get conversationUnavailable;

  /// No description provided for @serverDidNotConfirmNotificationRead.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm notification read state. Please retry.'**
  String get serverDidNotConfirmNotificationRead;

  /// No description provided for @unableReadNotificationsRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read notifications. Please retry.'**
  String get unableReadNotificationsRetry;

  /// No description provided for @signInAgainViewContent.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to view this content.'**
  String get signInAgainViewContent;

  /// No description provided for @signInViewNotifications.
  ///
  /// In en, this message translates to:
  /// **'Sign in to view your notifications.'**
  String get signInViewNotifications;

  /// No description provided for @noNotificationsYet.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get noNotificationsYet;

  /// No description provided for @notificationHasNoAvailableDestination.
  ///
  /// In en, this message translates to:
  /// **'This notification has no available destination.'**
  String get notificationHasNoAvailableDestination;

  /// No description provided for @storyNoLongerAvailable.
  ///
  /// In en, this message translates to:
  /// **'This story is no longer available.'**
  String get storyNoLongerAvailable;

  /// No description provided for @contentUnavailableExpiredOrCannotAccessed.
  ///
  /// In en, this message translates to:
  /// **'This content is unavailable, expired, or cannot be accessed.'**
  String get contentUnavailableExpiredOrCannotAccessed;

  /// No description provided for @unreadNotification.
  ///
  /// In en, this message translates to:
  /// **'Unread notification'**
  String get unreadNotification;

  /// No description provided for @readNotification.
  ///
  /// In en, this message translates to:
  /// **'Read notification'**
  String get readNotification;

  /// No description provided for @openProfile.
  ///
  /// In en, this message translates to:
  /// **'Open profile'**
  String get openProfile;

  /// No description provided for @notificationsArentAllowedOnDeviceYet.
  ///
  /// In en, this message translates to:
  /// **'Notifications aren’t allowed on this device yet.'**
  String get notificationsArentAllowedOnDeviceYet;

  /// No description provided for @notificationsBlockedOnDeviceAllowThem.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked on this device. Allow them in device Settings.'**
  String get notificationsBlockedOnDeviceAllowThem;

  /// No description provided for @waitingAppleNotificationRegistration.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Apple notification registration.'**
  String get waitingAppleNotificationRegistration;

  /// No description provided for @checking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checking;

  /// No description provided for @enable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enable;

  /// No description provided for @check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// No description provided for @couldntReadPageTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read this page. Please try again.'**
  String get couldntReadPageTryAgain;

  /// No description provided for @couldntLoadCheckConnection.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load. Check your connection.'**
  String get couldntLoadCheckConnection;

  /// No description provided for @couldntOpenPageCheckConnection.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the page. Check your connection.'**
  String get couldntOpenPageCheckConnection;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @openInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get openInBrowser;

  /// No description provided for @lastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {formatLegalDate}'**
  String lastUpdated(Object formatLegalDate);

  /// No description provided for @viewOnWebsite.
  ///
  /// In en, this message translates to:
  /// **'View on website'**
  String get viewOnWebsite;

  /// No description provided for @commonAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get commonAccept;

  /// No description provided for @callNotificationIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming voice call'**
  String get callNotificationIncoming;

  /// No description provided for @callChannelIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming calls'**
  String get callChannelIncoming;

  /// No description provided for @callChannelIncomingDescription.
  ///
  /// In en, this message translates to:
  /// **'Rings when someone calls you.'**
  String get callChannelIncomingDescription;

  /// No description provided for @callNotificationOngoing.
  ///
  /// In en, this message translates to:
  /// **'Ongoing voice call'**
  String get callNotificationOngoing;

  /// No description provided for @callChannelOngoing.
  ///
  /// In en, this message translates to:
  /// **'Ongoing call'**
  String get callChannelOngoing;

  /// No description provided for @callChannelOngoingDescription.
  ///
  /// In en, this message translates to:
  /// **'Shown while you are in a call.'**
  String get callChannelOngoingDescription;

  /// No description provided for @cantCallPersonRightNow.
  ///
  /// In en, this message translates to:
  /// **'You can’t call this person right now.'**
  String get cantCallPersonRightNow;

  /// No description provided for @tooManyCallsTryAgainIn.
  ///
  /// In en, this message translates to:
  /// **'Too many calls. Try again in {inSeconds} seconds.'**
  String tooManyCallsTryAgainIn(Object inSeconds);

  /// No description provided for @unableConnectCallTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect the call. Please try again.'**
  String get unableConnectCallTryAgain;

  /// No description provided for @callCouldNotSecuredSoEnded.
  ///
  /// In en, this message translates to:
  /// **'This call could not be secured, so it was ended.'**
  String get callCouldNotSecuredSoEnded;

  /// No description provided for @callDisconnected.
  ///
  /// In en, this message translates to:
  /// **'The call was disconnected.'**
  String get callDisconnected;

  /// No description provided for @travibeMember.
  ///
  /// In en, this message translates to:
  /// **'Travibe member'**
  String get travibeMember;

  /// No description provided for @audioCall.
  ///
  /// In en, this message translates to:
  /// **'Audio call'**
  String get audioCall;

  /// No description provided for @declinedAudioCall.
  ///
  /// In en, this message translates to:
  /// **'Declined audio call'**
  String get declinedAudioCall;

  /// No description provided for @cancelledAudioCall.
  ///
  /// In en, this message translates to:
  /// **'Cancelled audio call'**
  String get cancelledAudioCall;

  /// No description provided for @missedAudioCall.
  ///
  /// In en, this message translates to:
  /// **'Missed audio call'**
  String get missedAudioCall;

  /// No description provided for @callUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This call is unavailable.'**
  String get callUnavailable;

  /// No description provided for @unableReadCallTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the call. Please try again.'**
  String get unableReadCallTryAgain;

  /// No description provided for @minimizeCall.
  ///
  /// In en, this message translates to:
  /// **'Minimize call'**
  String get minimizeCall;

  /// No description provided for @incomingVoiceCall.
  ///
  /// In en, this message translates to:
  /// **'Incoming voice Call'**
  String get incomingVoiceCall;

  /// No description provided for @voiceCall.
  ///
  /// In en, this message translates to:
  /// **'Voice Call'**
  String get voiceCall;

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting...'**
  String get reconnecting;

  /// No description provided for @isCallingYou.
  ///
  /// In en, this message translates to:
  /// **'Is calling you...'**
  String get isCallingYou;

  /// No description provided for @calling.
  ///
  /// In en, this message translates to:
  /// **'Calling...'**
  String get calling;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get connecting;

  /// No description provided for @mute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// No description provided for @speaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get speaker;

  /// No description provided for @end.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get end;

  /// No description provided for @callEnded.
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callEnded;

  /// No description provided for @callDeclined.
  ///
  /// In en, this message translates to:
  /// **'Call declined'**
  String get callDeclined;

  /// No description provided for @noAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get noAnswer;

  /// No description provided for @missedCall.
  ///
  /// In en, this message translates to:
  /// **'Missed call'**
  String get missedCall;

  /// No description provided for @lineBusyTryAgainLater.
  ///
  /// In en, this message translates to:
  /// **'Line busy. Try again later.'**
  String get lineBusyTryAgainLater;

  /// No description provided for @answeredOnAnotherDevice.
  ///
  /// In en, this message translates to:
  /// **'Answered on another device'**
  String get answeredOnAnotherDevice;

  /// No description provided for @callFailed.
  ///
  /// In en, this message translates to:
  /// **'Call failed'**
  String get callFailed;

  /// No description provided for @voiceCallToday.
  ///
  /// In en, this message translates to:
  /// **'Voice call · Today, {of}'**
  String voiceCallToday(Object of);

  /// No description provided for @tryAgainAction.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgainAction;

  /// No description provided for @thanksFeedback.
  ///
  /// In en, this message translates to:
  /// **'Thanks for your feedback'**
  String get thanksFeedback;

  /// No description provided for @howCallQuality.
  ///
  /// In en, this message translates to:
  /// **'How was the call quality?'**
  String get howCallQuality;

  /// No description provided for @good.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get good;

  /// No description provided for @bad.
  ///
  /// In en, this message translates to:
  /// **'Bad'**
  String get bad;

  /// No description provided for @ongoingCallTapReturn.
  ///
  /// In en, this message translates to:
  /// **'Ongoing call · {elapsed} · Tap to return'**
  String ongoingCallTapReturn(Object elapsed);

  /// No description provided for @ongoingCallTapReturn2.
  ///
  /// In en, this message translates to:
  /// **'Ongoing call · Tap to return'**
  String get ongoingCallTapReturn2;

  /// No description provided for @tapReturnCallCalling.
  ///
  /// In en, this message translates to:
  /// **'Tap to return to call - Calling you...'**
  String get tapReturnCallCalling;

  /// No description provided for @tapReturnCallConnecting.
  ///
  /// In en, this message translates to:
  /// **'Tap to return to call - Connecting...'**
  String get tapReturnCallConnecting;

  /// No description provided for @tapReturnCallRinging.
  ///
  /// In en, this message translates to:
  /// **'Tap to return to call - Ringing...'**
  String get tapReturnCallRinging;

  /// No description provided for @voiceCallTooltip.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get voiceCallTooltip;

  /// No description provided for @callingYou.
  ///
  /// In en, this message translates to:
  /// **'Calling you'**
  String get callingYou;

  /// No description provided for @startedAt.
  ///
  /// In en, this message translates to:
  /// **'Started at {time}'**
  String startedAt(Object time);

  /// No description provided for @at.
  ///
  /// In en, this message translates to:
  /// **'at {ended}'**
  String at(Object ended);

  /// No description provided for @endedAt.
  ///
  /// In en, this message translates to:
  /// **'Ended at {ended}'**
  String endedAt(Object ended);

  /// No description provided for @openAction.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openAction;

  /// No description provided for @useMicrophoneCalls.
  ///
  /// In en, this message translates to:
  /// **'Use your microphone for calls'**
  String get useMicrophoneCalls;

  /// No description provided for @travibeNeedsMicrophoneSoOtherPerson.
  ///
  /// In en, this message translates to:
  /// **'Travibe needs your microphone so the other person can hear you. It is only on during a call.'**
  String get travibeNeedsMicrophoneSoOtherPerson;

  /// No description provided for @messageFallbackName.
  ///
  /// In en, this message translates to:
  /// **'message'**
  String get messageFallbackName;

  /// No description provided for @unableOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Unable to open Settings.'**
  String get unableOpenSettings;

  /// No description provided for @unablePlayRecording.
  ///
  /// In en, this message translates to:
  /// **'Unable to play this recording.'**
  String get unablePlayRecording;

  /// No description provided for @microphoneAccessNeededTapMicrophoneTry.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is needed. Tap the microphone to try again.'**
  String get microphoneAccessNeededTapMicrophoneTry;

  /// No description provided for @microphoneAccessUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is unavailable.'**
  String get microphoneAccessUnavailable;

  /// No description provided for @unableStartRecordingTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to start recording. Please try again.'**
  String get unableStartRecordingTryAgain;

  /// No description provided for @voiceNoteTooShortTapMic.
  ///
  /// In en, this message translates to:
  /// **'Voice note too short. Tap the mic and record at least 1 second.'**
  String get voiceNoteTooShortTapMic;

  /// No description provided for @recordingTooLargeOrTooLong.
  ///
  /// In en, this message translates to:
  /// **'This recording is too large or too long.'**
  String get recordingTooLargeOrTooLong;

  /// No description provided for @unableFinishRecording.
  ///
  /// In en, this message translates to:
  /// **'Unable to finish this recording.'**
  String get unableFinishRecording;

  /// No description provided for @unablePreviewRecording.
  ///
  /// In en, this message translates to:
  /// **'Unable to preview recording.'**
  String get unablePreviewRecording;

  /// No description provided for @unableLoadMessagesRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to load messages. Please retry.'**
  String get unableLoadMessagesRetry;

  /// No description provided for @unableEditMessageTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to edit this message. Please try again.'**
  String get unableEditMessageTryAgain;

  /// No description provided for @unableConnectTapFailedMessageRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Tap the failed message to retry.'**
  String get unableConnectTapFailedMessageRetry;

  /// No description provided for @sendNotConfirmedCheckConversationBefore.
  ///
  /// In en, this message translates to:
  /// **'Send was not confirmed. Check the conversation before trying again.'**
  String get sendNotConfirmedCheckConversationBefore;

  /// No description provided for @unableIdentifyAccountRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to identify your account. Please retry.'**
  String get unableIdentifyAccountRetry;

  /// No description provided for @unableReadSearchPageRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read this search page. Please retry.'**
  String get unableReadSearchPageRetry;

  /// No description provided for @unavailableUser.
  ///
  /// In en, this message translates to:
  /// **'Unavailable user'**
  String get unavailableUser;

  /// No description provided for @sharedAPost.
  ///
  /// In en, this message translates to:
  /// **'Shared a post'**
  String get sharedAPost;

  /// No description provided for @photoLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photoLabel;

  /// No description provided for @voiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Voice message'**
  String get voiceMessage;

  /// No description provided for @videoLabel.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get videoLabel;

  /// No description provided for @storyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Story unavailable'**
  String get storyUnavailable;

  /// No description provided for @repliedStory.
  ///
  /// In en, this message translates to:
  /// **'Replied to your story'**
  String get repliedStory;

  /// No description provided for @repliedTheirStory.
  ///
  /// In en, this message translates to:
  /// **'You replied to their story'**
  String get repliedTheirStory;

  /// No description provided for @typing.
  ///
  /// In en, this message translates to:
  /// **'Typing…'**
  String get typing;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @lastSeenJustNow.
  ///
  /// In en, this message translates to:
  /// **'Last seen just now'**
  String get lastSeenJustNow;

  /// No description provided for @lastSeenAgo.
  ///
  /// In en, this message translates to:
  /// **'Last seen {relative} ago'**
  String lastSeenAgo(Object relative);

  /// No description provided for @messagingNotAvailableYetTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Messaging is not available yet. Please try again later.'**
  String get messagingNotAvailableYetTryAgain;

  /// No description provided for @unableConnectCheckConnectionTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Check your connection and try again.'**
  String get unableConnectCheckConnectionTryAgain;

  /// No description provided for @deliveryNotYetConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Delivery is not yet confirmed.'**
  String get deliveryNotYetConfirmed;

  /// No description provided for @signInUseMessaging.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use messaging.'**
  String get signInUseMessaging;

  /// No description provided for @messagingTimedOutRetry.
  ///
  /// In en, this message translates to:
  /// **'Messaging timed out. Please retry.'**
  String get messagingTimedOutRetry;

  /// No description provided for @serverDidNotConfirmOperationRefresh.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm this operation. Refresh before retrying.'**
  String get serverDidNotConfirmOperationRefresh;

  /// No description provided for @signInAgainUseMessaging.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to use messaging.'**
  String get signInAgainUseMessaging;

  /// No description provided for @messagingNotPermittedAccountOrConversation.
  ///
  /// In en, this message translates to:
  /// **'Messaging is not permitted for this account or conversation.'**
  String get messagingNotPermittedAccountOrConversation;

  /// No description provided for @conversationNoLongerAvailable.
  ///
  /// In en, this message translates to:
  /// **'This conversation is no longer available.'**
  String get conversationNoLongerAvailable;

  /// No description provided for @messageOrRequestNotAccepted.
  ///
  /// In en, this message translates to:
  /// **'The message or request was not accepted.'**
  String get messageOrRequestNotAccepted;

  /// No description provided for @tooManyRequestsWaitBeforeTrying.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait before trying again.'**
  String get tooManyRequestsWaitBeforeTrying;

  /// No description provided for @unableConnectMessagingRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect to messaging. Please retry.'**
  String get unableConnectMessagingRetry;

  /// No description provided for @unableReadMessagingResponseRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the messaging response. Please retry.'**
  String get unableReadMessagingResponseRetry;

  /// No description provided for @unableReadConversationRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read this conversation. Please retry.'**
  String get unableReadConversationRetry;

  /// No description provided for @enterAMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a message.'**
  String get enterAMessage;

  /// No description provided for @acceptanceNotConfirmedRefreshBeforeRetrying.
  ///
  /// In en, this message translates to:
  /// **'Acceptance was not confirmed. Refresh before retrying.'**
  String get acceptanceNotConfirmedRefreshBeforeRetrying;

  /// No description provided for @serverDidNotConfirmChangeRefresh.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm this change. Refresh before retrying.'**
  String get serverDidNotConfirmChangeRefresh;

  /// No description provided for @invalidMessagingIdentifier.
  ///
  /// In en, this message translates to:
  /// **'Invalid messaging identifier.'**
  String get invalidMessagingIdentifier;

  /// No description provided for @attachmentNotValidMessageType.
  ///
  /// In en, this message translates to:
  /// **'The attachment is not valid for this message type.'**
  String get attachmentNotValidMessageType;

  /// No description provided for @enterMessageUp5000Characters.
  ///
  /// In en, this message translates to:
  /// **'Enter a message of up to 5000 characters.'**
  String get enterMessageUp5000Characters;

  /// No description provided for @messageCanNoLongerEdited.
  ///
  /// In en, this message translates to:
  /// **'This message can no longer be edited.'**
  String get messageCanNoLongerEdited;

  /// No description provided for @messageNoLongerAvailable.
  ///
  /// In en, this message translates to:
  /// **'This message is no longer available.'**
  String get messageNoLongerAvailable;

  /// No description provided for @unableAuthorizeNotificationChannel.
  ///
  /// In en, this message translates to:
  /// **'Unable to authorize the notification channel.'**
  String get unableAuthorizeNotificationChannel;

  /// No description provided for @unableReadConversationResponseRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the conversation response. Please retry.'**
  String get unableReadConversationResponseRetry;

  /// No description provided for @chats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chats;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @requests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requests;

  /// No description provided for @requests2.
  ///
  /// In en, this message translates to:
  /// **'Requests ({requestCount})'**
  String requests2(Object requestCount);

  /// No description provided for @newConversation.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get newConversation;

  /// No description provided for @couldntLoadRequests.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load requests'**
  String get couldntLoadRequests;

  /// No description provided for @couldntLoadChats.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load chats'**
  String get couldntLoadChats;

  /// No description provided for @noResultsFound.
  ///
  /// In en, this message translates to:
  /// **'No Results Found'**
  String get noResultsFound;

  /// No description provided for @noMessageRequests.
  ///
  /// In en, this message translates to:
  /// **'No message requests'**
  String get noMessageRequests;

  /// No description provided for @noMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessagesYet;

  /// No description provided for @startConversationWithSomeoneChatsWill.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation with someone and your chats will appear here.'**
  String get startConversationWithSomeoneChatsWill;

  /// No description provided for @conversationDetails.
  ///
  /// In en, this message translates to:
  /// **'Conversation details'**
  String get conversationDetails;

  /// No description provided for @unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// No description provided for @refreshMessages.
  ///
  /// In en, this message translates to:
  /// **'Refresh messages'**
  String get refreshMessages;

  /// No description provided for @signInAgainViewSharedMedia.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to view shared media.'**
  String get signInAgainViewSharedMedia;

  /// No description provided for @userProfile.
  ///
  /// In en, this message translates to:
  /// **'User Profile'**
  String get userProfile;

  /// No description provided for @blockUserAction.
  ///
  /// In en, this message translates to:
  /// **'Block User'**
  String get blockUserAction;

  /// No description provided for @noSharedMediaInLoadedHistory.
  ///
  /// In en, this message translates to:
  /// **'No shared media in loaded history.'**
  String get noSharedMediaInLoadedHistory;

  /// No description provided for @loadOlderMedia.
  ///
  /// In en, this message translates to:
  /// **'Load older media'**
  String get loadOlderMedia;

  /// No description provided for @showingMediaFromLoadedHistory.
  ///
  /// In en, this message translates to:
  /// **'Showing media from loaded history.'**
  String get showingMediaFromLoadedHistory;

  /// No description provided for @deliveryUnknownTapCheck.
  ///
  /// In en, this message translates to:
  /// **'Delivery unknown. Tap to check.'**
  String get deliveryUnknownTapCheck;

  /// No description provided for @unableLoadConversationRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this conversation. Please retry.'**
  String get unableLoadConversationRetry;

  /// No description provided for @unableSynchronizeMessageUpdatesRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to synchronize message updates. Please retry.'**
  String get unableSynchronizeMessageUpdatesRetry;

  /// No description provided for @conversationOptions.
  ///
  /// In en, this message translates to:
  /// **'Conversation options'**
  String get conversationOptions;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @messagingBlockedConversation.
  ///
  /// In en, this message translates to:
  /// **'Messaging is blocked for this conversation.'**
  String get messagingBlockedConversation;

  /// No description provided for @acceptRequestFromMessageRequestsBefore.
  ///
  /// In en, this message translates to:
  /// **'Accept this request from Message Requests before replying.'**
  String get acceptRequestFromMessageRequestsBefore;

  /// No description provided for @sendingCurrentlyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sending is currently unavailable.'**
  String get sendingCurrentlyUnavailable;

  /// No description provided for @unableAcceptRequestTryAgainOr.
  ///
  /// In en, this message translates to:
  /// **'Unable to accept request. Please try again or refresh.'**
  String get unableAcceptRequestTryAgainOr;

  /// No description provided for @messageRequestDeclined.
  ///
  /// In en, this message translates to:
  /// **'Message request declined'**
  String get messageRequestDeclined;

  /// No description provided for @waitRequestUpdateFinish.
  ///
  /// In en, this message translates to:
  /// **'Wait for the request update to finish.'**
  String get waitRequestUpdateFinish;

  /// No description provided for @waitAttachmentUploadFinish.
  ///
  /// In en, this message translates to:
  /// **'Wait for the attachment upload to finish.'**
  String get waitAttachmentUploadFinish;

  /// No description provided for @discardAttachment.
  ///
  /// In en, this message translates to:
  /// **'Discard attachment?'**
  String get discardAttachment;

  /// No description provided for @unsentRecordingOrAttachmentWillDiscarded.
  ///
  /// In en, this message translates to:
  /// **'Your unsent recording or attachment will be discarded.'**
  String get unsentRecordingOrAttachmentWillDiscarded;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @deliveryUnknown.
  ///
  /// In en, this message translates to:
  /// **'Delivery unknown'**
  String get deliveryUnknown;

  /// No description provided for @historyRefreshedButSendCannotIdentified.
  ///
  /// In en, this message translates to:
  /// **'History was refreshed, but this send cannot be identified reliably. Sending again may create a duplicate.'**
  String get historyRefreshedButSendCannotIdentified;

  /// No description provided for @finishOrCancelRecordingBeforeOpening.
  ///
  /// In en, this message translates to:
  /// **'Finish or cancel the recording before opening shared media.'**
  String get finishOrCancelRecordingBeforeOpening;

  /// No description provided for @unableUpdateConversationRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to update the conversation. Please retry.'**
  String get unableUpdateConversationRetry;

  /// No description provided for @finishOrCancelCurrentSendOr.
  ///
  /// In en, this message translates to:
  /// **'Finish or cancel the current send or attachment before deleting this chat.'**
  String get finishOrCancelCurrentSendOr;

  /// No description provided for @deleteChat.
  ///
  /// In en, this message translates to:
  /// **'Delete chat?'**
  String get deleteChat;

  /// No description provided for @willRemoveChatFromMessages.
  ///
  /// In en, this message translates to:
  /// **'This will remove the chat from your messages.'**
  String get willRemoveChatFromMessages;

  /// No description provided for @unableDeleteChatTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to delete chat. Please try again.'**
  String get unableDeleteChatTryAgain;

  /// No description provided for @finishOrDiscardCurrentAttachmentFirst.
  ///
  /// In en, this message translates to:
  /// **'Finish or discard the current attachment first.'**
  String get finishOrDiscardCurrentAttachmentFirst;

  /// No description provided for @deleteForEveryone.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone?'**
  String get deleteForEveryone;

  /// No description provided for @messageWillRemovedBoth.
  ///
  /// In en, this message translates to:
  /// **'This message will be removed for both of you.'**
  String get messageWillRemovedBoth;

  /// No description provided for @unableChangeMessageRefreshBeforeRetrying.
  ///
  /// In en, this message translates to:
  /// **'Unable to change this message. Refresh before retrying.'**
  String get unableChangeMessageRefreshBeforeRetrying;

  /// No description provided for @originalMessageIsntAvailable.
  ///
  /// In en, this message translates to:
  /// **'Original message isn\'t available'**
  String get originalMessageIsntAvailable;

  /// No description provided for @chooseMediaSmallerThan100Mb.
  ///
  /// In en, this message translates to:
  /// **'Choose media smaller than 100 MB.'**
  String get chooseMediaSmallerThan100Mb;

  /// No description provided for @chooseSupportedImageOrMp4Mov.
  ///
  /// In en, this message translates to:
  /// **'Choose a supported image or MP4, MOV or WebM video.'**
  String get chooseSupportedImageOrMp4Mov;

  /// No description provided for @chooseImagesSmallerThan20Mb.
  ///
  /// In en, this message translates to:
  /// **'Choose images smaller than 20 MB.'**
  String get chooseImagesSmallerThan20Mb;

  /// No description provided for @unableSelectMediaTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to select this media. Please try again.'**
  String get unableSelectMediaTryAgain;

  /// No description provided for @imageCaptionsCanContainUp1000.
  ///
  /// In en, this message translates to:
  /// **'Image captions can contain up to 1000 characters.'**
  String get imageCaptionsCanContainUp1000;

  /// No description provided for @historyCouldNotConfirmAttachmentSending.
  ///
  /// In en, this message translates to:
  /// **'History could not confirm this attachment. Sending again may create a duplicate.'**
  String get historyCouldNotConfirmAttachmentSending;

  /// No description provided for @unableStartConversationRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to start conversation. Please retry.'**
  String get unableStartConversationRetry;

  /// No description provided for @searchPeople3Characters.
  ///
  /// In en, this message translates to:
  /// **'Search people (3+ characters)'**
  String get searchPeople3Characters;

  /// No description provided for @signInAgainFindPeople.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to find people.'**
  String get signInAgainFindPeople;

  /// No description provided for @enter3100CharactersFindPeople.
  ///
  /// In en, this message translates to:
  /// **'Enter 3–100 characters to find people.'**
  String get enter3100CharactersFindPeople;

  /// No description provided for @noAvailablePeopleMatchAccountBlocked.
  ///
  /// In en, this message translates to:
  /// **'No available people match. Your account and blocked users are hidden.'**
  String get noAvailablePeopleMatchAccountBlocked;

  /// No description provided for @noPeopleFoundTryAnotherName.
  ///
  /// In en, this message translates to:
  /// **'No people found. Try another name or username.'**
  String get noPeopleFoundTryAnotherName;

  /// No description provided for @viewProfile.
  ///
  /// In en, this message translates to:
  /// **'View {name} profile'**
  String viewProfile(Object name);

  /// No description provided for @cameraSource.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get cameraSource;

  /// No description provided for @gallerySource.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallerySource;

  /// No description provided for @cantRecordDuringCall.
  ///
  /// In en, this message translates to:
  /// **'You can’t record during a call.'**
  String get cantRecordDuringCall;

  /// No description provided for @editingMessage.
  ///
  /// In en, this message translates to:
  /// **'Editing message'**
  String get editingMessage;

  /// No description provided for @cancelEditing.
  ///
  /// In en, this message translates to:
  /// **'Cancel editing'**
  String get cancelEditing;

  /// No description provided for @cancelReply.
  ///
  /// In en, this message translates to:
  /// **'Cancel reply'**
  String get cancelReply;

  /// No description provided for @attachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get attachments;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type Message'**
  String get typeMessage;

  /// No description provided for @showEmojiPicker.
  ///
  /// In en, this message translates to:
  /// **'Show emoji picker'**
  String get showEmojiPicker;

  /// No description provided for @saveEdit.
  ///
  /// In en, this message translates to:
  /// **'Save edit'**
  String get saveEdit;

  /// No description provided for @sendAttachments.
  ///
  /// In en, this message translates to:
  /// **'Send attachments'**
  String get sendAttachments;

  /// No description provided for @sendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get sendMessage;

  /// No description provided for @recordVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Record voice message'**
  String get recordVoiceMessage;

  /// No description provided for @voiceRecordingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice recording unavailable'**
  String get voiceRecordingUnavailable;

  /// No description provided for @readLess.
  ///
  /// In en, this message translates to:
  /// **'Read Less'**
  String get readLess;

  /// No description provided for @readMore.
  ///
  /// In en, this message translates to:
  /// **'Read More...'**
  String get readMore;

  /// No description provided for @loadingImage.
  ///
  /// In en, this message translates to:
  /// **'Loading image'**
  String get loadingImage;

  /// No description provided for @imageFailedLoad.
  ///
  /// In en, this message translates to:
  /// **'Image failed to load'**
  String get imageFailedLoad;

  /// No description provided for @retryImage.
  ///
  /// In en, this message translates to:
  /// **'Retry image'**
  String get retryImage;

  /// No description provided for @loadingMessages.
  ///
  /// In en, this message translates to:
  /// **'Loading messages'**
  String get loadingMessages;

  /// No description provided for @loadingSharedMedia.
  ///
  /// In en, this message translates to:
  /// **'Loading shared media'**
  String get loadingSharedMedia;

  /// No description provided for @copyMessage.
  ///
  /// In en, this message translates to:
  /// **'Copy message'**
  String get copyMessage;

  /// No description provided for @deleteForMe.
  ///
  /// In en, this message translates to:
  /// **'Delete for me'**
  String get deleteForMe;

  /// No description provided for @deleteForEveryone2.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone'**
  String get deleteForEveryone2;

  /// No description provided for @viewUserProfile.
  ///
  /// In en, this message translates to:
  /// **'View user profile'**
  String get viewUserProfile;

  /// No description provided for @deleteChat2.
  ///
  /// In en, this message translates to:
  /// **'Delete chat'**
  String get deleteChat2;

  /// No description provided for @userActionsUnavailableReopenConversation.
  ///
  /// In en, this message translates to:
  /// **'User actions are unavailable. Please reopen this conversation.'**
  String get userActionsUnavailableReopenConversation;

  /// No description provided for @unableCompleteActionTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to complete this action. Please try again.'**
  String get unableCompleteActionTryAgain;

  /// No description provided for @voiceNote.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get voiceNote;

  /// No description provided for @voiceNoteDuration.
  ///
  /// In en, this message translates to:
  /// **'Voice note · {formatVoiceClock}'**
  String voiceNoteDuration(Object formatVoiceClock);

  /// No description provided for @failedSendTapRetry.
  ///
  /// In en, this message translates to:
  /// **'Failed to send. Tap to retry.'**
  String get failedSendTapRetry;

  /// No description provided for @discardVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Discard voice note'**
  String get discardVoiceNote;

  /// No description provided for @uploadingAttachment.
  ///
  /// In en, this message translates to:
  /// **'Uploading attachment'**
  String get uploadingAttachment;

  /// No description provided for @cancelUpload.
  ///
  /// In en, this message translates to:
  /// **'Cancel upload'**
  String get cancelUpload;

  /// No description provided for @postUnavailable2.
  ///
  /// In en, this message translates to:
  /// **'Post unavailable'**
  String get postUnavailable2;

  /// No description provided for @sharedPostByOpenPost.
  ///
  /// In en, this message translates to:
  /// **'Shared post by {name}. Open post'**
  String sharedPostByOpenPost(Object name);

  /// No description provided for @refreshing.
  ///
  /// In en, this message translates to:
  /// **'Refreshing'**
  String get refreshing;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'📷 Photo'**
  String get photo;

  /// No description provided for @video.
  ///
  /// In en, this message translates to:
  /// **'🎥 Video'**
  String get video;

  /// No description provided for @voiceNote2.
  ///
  /// In en, this message translates to:
  /// **'🎤 Voice note'**
  String get voiceNote2;

  /// No description provided for @voiceNote3.
  ///
  /// In en, this message translates to:
  /// **'🎤 Voice note · {clock}'**
  String voiceNote3(Object clock);

  /// No description provided for @messageNoun.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageNoun;

  /// No description provided for @storyReply.
  ///
  /// In en, this message translates to:
  /// **'Story reply'**
  String get storyReply;

  /// No description provided for @storyReply2.
  ///
  /// In en, this message translates to:
  /// **'Story reply · {label}'**
  String storyReply2(Object label);

  /// No description provided for @messageDeleted.
  ///
  /// In en, this message translates to:
  /// **'Message deleted'**
  String get messageDeleted;

  /// No description provided for @showOriginalMessage.
  ///
  /// In en, this message translates to:
  /// **'Show original message'**
  String get showOriginalMessage;

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'{label} in progress'**
  String inProgress(Object label);

  /// No description provided for @acceptRequestReply.
  ///
  /// In en, this message translates to:
  /// **'Accept request to reply'**
  String get acceptRequestReply;

  /// No description provided for @declineMessageRequest.
  ///
  /// In en, this message translates to:
  /// **'Decline message request?'**
  String get declineMessageRequest;

  /// No description provided for @requestWillRemovedFromRequests.
  ///
  /// In en, this message translates to:
  /// **'This request will be removed from your requests.'**
  String get requestWillRemovedFromRequests;

  /// No description provided for @unableDeclineRequestTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to decline request. Please try again.'**
  String get unableDeclineRequestTryAgain;

  /// No description provided for @removeSelectedAttachment.
  ///
  /// In en, this message translates to:
  /// **'Remove selected attachment {index}'**
  String removeSelectedAttachment(Object index);

  /// No description provided for @sendingAttachments.
  ///
  /// In en, this message translates to:
  /// **'Sending attachments'**
  String get sendingAttachments;

  /// No description provided for @videoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Video unavailable'**
  String get videoUnavailable;

  /// No description provided for @unablePlayVideo.
  ///
  /// In en, this message translates to:
  /// **'Unable to play this video.'**
  String get unablePlayVideo;

  /// No description provided for @pauseVideo.
  ///
  /// In en, this message translates to:
  /// **'Pause video'**
  String get pauseVideo;

  /// No description provided for @discardVoiceNote2.
  ///
  /// In en, this message translates to:
  /// **'Discard voice note?'**
  String get discardVoiceNote2;

  /// No description provided for @recordingWillDeleted.
  ///
  /// In en, this message translates to:
  /// **'This recording will be deleted.'**
  String get recordingWillDeleted;

  /// No description provided for @sendVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Send voice note'**
  String get sendVoiceNote;

  /// No description provided for @stopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get stopRecording;

  /// No description provided for @liveMicrophoneLevel.
  ///
  /// In en, this message translates to:
  /// **'Live microphone level'**
  String get liveMicrophoneLevel;

  /// No description provided for @pauseVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Pause voice note'**
  String get pauseVoiceNote;

  /// No description provided for @playVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Play voice note'**
  String get playVoiceNote;

  /// No description provided for @voiceMessagePosition.
  ///
  /// In en, this message translates to:
  /// **'Voice message position'**
  String get voiceMessagePosition;

  /// No description provided for @loadingConversations.
  ///
  /// In en, this message translates to:
  /// **'Loading conversations'**
  String get loadingConversations;

  /// No description provided for @audio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audio;

  /// No description provided for @voicePlaybackUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice playback unavailable'**
  String get voicePlaybackUnavailable;

  /// No description provided for @pauseVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Pause voice message'**
  String get pauseVoiceMessage;

  /// No description provided for @playVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Play voice message'**
  String get playVoiceMessage;

  /// No description provided for @retryFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Retry failed message'**
  String get retryFailedMessage;

  /// No description provided for @hideMessageDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide message details'**
  String get hideMessageDetails;

  /// No description provided for @showMessageDetails.
  ///
  /// In en, this message translates to:
  /// **'Show message details'**
  String get showMessageDetails;

  /// No description provided for @unsupportedMessage.
  ///
  /// In en, this message translates to:
  /// **'Unsupported message'**
  String get unsupportedMessage;

  /// No description provided for @edited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get edited;

  /// No description provided for @openStory.
  ///
  /// In en, this message translates to:
  /// **'Open story'**
  String get openStory;

  /// No description provided for @imageMessageOpenPreview.
  ///
  /// In en, this message translates to:
  /// **'Image message. Open preview'**
  String get imageMessageOpenPreview;

  /// No description provided for @failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failed;

  /// No description provided for @seen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get seen;

  /// No description provided for @delivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get delivered;

  /// No description provided for @sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sent;

  /// No description provided for @thanksWellReviewMessage.
  ///
  /// In en, this message translates to:
  /// **'Thanks, we\'ll review this message'**
  String get thanksWellReviewMessage;

  /// No description provided for @youveAlreadyReportedMessageWereReviewing.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already reported this message. We\'re reviewing it.'**
  String get youveAlreadyReportedMessageWereReviewing;

  /// No description provided for @messageCanNoLongerReported.
  ///
  /// In en, this message translates to:
  /// **'This message can no longer be reported.'**
  String get messageCanNoLongerReported;

  /// No description provided for @unableLoadStoriesRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to load Stories. Please retry.'**
  String get unableLoadStoriesRetry;

  /// No description provided for @storyNoLongerAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'This Story is no longer available.'**
  String get storyNoLongerAvailableTitle;

  /// No description provided for @unableUpdateStoryLike.
  ///
  /// In en, this message translates to:
  /// **'Unable to update this Story like.'**
  String get unableUpdateStoryLike;

  /// No description provided for @likeStatusCouldNotConfirmedTap.
  ///
  /// In en, this message translates to:
  /// **'Like status could not be confirmed. Tap again to refresh its status before making another change.'**
  String get likeStatusCouldNotConfirmedTap;

  /// No description provided for @imageCouldNotOpenedChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'This image could not be opened. Please choose another photo.'**
  String get imageCouldNotOpenedChooseAnother;

  /// No description provided for @cameraUnavailableOnDevice.
  ///
  /// In en, this message translates to:
  /// **'The camera is unavailable on this device.'**
  String get cameraUnavailableOnDevice;

  /// No description provided for @photoPickerUnavailableOnDevice.
  ///
  /// In en, this message translates to:
  /// **'The photo picker is unavailable on this device.'**
  String get photoPickerUnavailableOnDevice;

  /// No description provided for @unableTakePhotoTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to take a photo. Please try again.'**
  String get unableTakePhotoTryAgain;

  /// No description provided for @unableOpenThatPhotoTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to open that photo. Please try again.'**
  String get unableOpenThatPhotoTryAgain;

  /// No description provided for @preparingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Preparing photo…'**
  String get preparingPhoto;

  /// No description provided for @uploadingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Uploading photo…'**
  String get uploadingPhoto;

  /// No description provided for @processingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Processing photo…'**
  String get processingPhoto;

  /// No description provided for @publishingStory.
  ///
  /// In en, this message translates to:
  /// **'Publishing Story…'**
  String get publishingStory;

  /// No description provided for @couldntMentionSomePeople.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t mention some people'**
  String get couldntMentionSomePeople;

  /// No description provided for @couldntPublishStoryCheckConnectionTry.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t publish your story. Check your connection and try again.'**
  String get couldntPublishStoryCheckConnectionTry;

  /// No description provided for @signedOutSoStoryWasntPosted.
  ///
  /// In en, this message translates to:
  /// **'You signed out, so your story wasn’t posted.'**
  String get signedOutSoStoryWasntPosted;

  /// No description provided for @signInWithVerifiedEmailPublish.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a verified email to publish a Story.'**
  String get signInWithVerifiedEmailPublish;

  /// No description provided for @couldntPublishStory.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t publish your story'**
  String get couldntPublishStory;

  /// No description provided for @storyResponseDidNotMatchAuthor.
  ///
  /// In en, this message translates to:
  /// **'The Story response did not match this author.'**
  String get storyResponseDidNotMatchAuthor;

  /// No description provided for @sessionHasExpiredSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get sessionHasExpiredSignInAgain;

  /// No description provided for @doNotHaveAccessStory.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this Story.'**
  String get doNotHaveAccessStory;

  /// No description provided for @storyHasExpiredOrNoLonger.
  ///
  /// In en, this message translates to:
  /// **'This Story has expired or is no longer available.'**
  String get storyHasExpiredOrNoLonger;

  /// No description provided for @deletionCouldNotConfirmedRetryWill.
  ///
  /// In en, this message translates to:
  /// **'Deletion could not be confirmed. Retry will check whether this story still exists first.'**
  String get deletionCouldNotConfirmedRetryWill;

  /// No description provided for @storyHasNoAvailablePhoto.
  ///
  /// In en, this message translates to:
  /// **'This Story has no available photo.'**
  String get storyHasNoAvailablePhoto;

  /// No description provided for @storyContainsUnsupportedTextDocument.
  ///
  /// In en, this message translates to:
  /// **'This Story contains an unsupported text document.'**
  String get storyContainsUnsupportedTextDocument;

  /// No description provided for @unableLoadStoryRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this Story. Please retry.'**
  String get unableLoadStoryRetry;

  /// No description provided for @unableDisplayStoryPhotoRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to display this Story photo. Please retry.'**
  String get unableDisplayStoryPhotoRetry;

  /// No description provided for @unableLoadViewersRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to load viewers. Please retry.'**
  String get unableLoadViewersRetry;

  /// No description provided for @weCouldntConfirmStoryPostedWell.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t confirm your story was posted. We’ll check before trying again.'**
  String get weCouldntConfirmStoryPostedWell;

  /// No description provided for @unableReshareStoryTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to reshare this story. Please try again.'**
  String get unableReshareStoryTryAgain;

  /// No description provided for @youveAlreadyResharedStory.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already reshared this story.'**
  String get youveAlreadyResharedStory;

  /// No description provided for @cantReshareStory.
  ///
  /// In en, this message translates to:
  /// **'You can\'t reshare this story.'**
  String get cantReshareStory;

  /// No description provided for @thisStoryExpiredLower.
  ///
  /// In en, this message translates to:
  /// **'This story has expired.'**
  String get thisStoryExpiredLower;

  /// No description provided for @unableSendReplyTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to send your reply. Please try again.'**
  String get unableSendReplyTryAgain;

  /// No description provided for @cantReplyStory.
  ///
  /// In en, this message translates to:
  /// **'You can\'t reply to this story.'**
  String get cantReplyStory;

  /// No description provided for @unableReadStoriesRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read Stories. Please retry.'**
  String get unableReadStoriesRetry;

  /// No description provided for @unableReadStoryRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to read this Story. Please retry.'**
  String get unableReadStoryRetry;

  /// No description provided for @unableConfirmView.
  ///
  /// In en, this message translates to:
  /// **'Unable to confirm this view.'**
  String get unableConfirmView;

  /// No description provided for @storyLikeCouldNotUpdated.
  ///
  /// In en, this message translates to:
  /// **'This Story like could not be updated.'**
  String get storyLikeCouldNotUpdated;

  /// No description provided for @unableUpdateStoryLikeRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to update this Story like. Please retry.'**
  String get unableUpdateStoryLikeRetry;

  /// No description provided for @deletionCouldNotConfirmedRefreshStories.
  ///
  /// In en, this message translates to:
  /// **'Deletion could not be confirmed. Refresh Stories before retrying.'**
  String get deletionCouldNotConfirmedRefreshStories;

  /// No description provided for @unableReadStoryViewers.
  ///
  /// In en, this message translates to:
  /// **'Unable to read Story viewers.'**
  String get unableReadStoryViewers;

  /// No description provided for @unableConfirmWhetherStoryPosted.
  ///
  /// In en, this message translates to:
  /// **'Unable to confirm whether the Story was posted.'**
  String get unableConfirmWhetherStoryPosted;

  /// No description provided for @circle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get circle;

  /// No description provided for @rectangle.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get rectangle;

  /// No description provided for @unableOpenStoryRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to open this story. Please retry.'**
  String get unableOpenStoryRetry;

  /// No description provided for @somePeopleCantMentioned.
  ///
  /// In en, this message translates to:
  /// **'Some people can\'t be mentioned.'**
  String get somePeopleCantMentioned;

  /// No description provided for @storyCanContainAtMost30.
  ///
  /// In en, this message translates to:
  /// **'A Story can contain at most 30 emojis.'**
  String get storyCanContainAtMost30;

  /// No description provided for @storyCanContainAtMost50.
  ///
  /// In en, this message translates to:
  /// **'A Story can contain at most 50 text elements.'**
  String get storyCanContainAtMost50;

  /// No description provided for @publishStory.
  ///
  /// In en, this message translates to:
  /// **'Publish Story'**
  String get publishStory;

  /// No description provided for @addText.
  ///
  /// In en, this message translates to:
  /// **'Add text'**
  String get addText;

  /// No description provided for @draw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get draw;

  /// No description provided for @mentionSomeone.
  ///
  /// In en, this message translates to:
  /// **'Mention someone'**
  String get mentionSomeone;

  /// No description provided for @mentioned.
  ///
  /// In en, this message translates to:
  /// **'Mentioned: {map}'**
  String mentioned(Object map);

  /// No description provided for @undoLastStroke.
  ///
  /// In en, this message translates to:
  /// **'Undo last stroke'**
  String get undoLastStroke;

  /// No description provided for @brushSize.
  ///
  /// In en, this message translates to:
  /// **'Brush size {round}'**
  String brushSize(Object round);

  /// No description provided for @brushColor.
  ///
  /// In en, this message translates to:
  /// **'Brush color'**
  String get brushColor;

  /// No description provided for @storyReshared.
  ///
  /// In en, this message translates to:
  /// **'Story reshared'**
  String get storyReshared;

  /// No description provided for @replySent.
  ///
  /// In en, this message translates to:
  /// **'Reply sent'**
  String get replySent;

  /// No description provided for @deleteStory.
  ///
  /// In en, this message translates to:
  /// **'Delete story'**
  String get deleteStory;

  /// No description provided for @deleteStory2.
  ///
  /// In en, this message translates to:
  /// **'Delete story?'**
  String get deleteStory2;

  /// No description provided for @storyWillRemoved.
  ///
  /// In en, this message translates to:
  /// **'This story will be removed.'**
  String get storyWillRemoved;

  /// No description provided for @nextStory.
  ///
  /// In en, this message translates to:
  /// **'Next Story'**
  String get nextStory;

  /// No description provided for @storyOptions.
  ///
  /// In en, this message translates to:
  /// **'Story options'**
  String get storyOptions;

  /// No description provided for @closeStory.
  ///
  /// In en, this message translates to:
  /// **'Close Story'**
  String get closeStory;

  /// No description provided for @resharedFrom.
  ///
  /// In en, this message translates to:
  /// **'{time} • reshared from @{handle}'**
  String resharedFrom(Object time, Object handle);

  /// No description provided for @resharedFromOpenProfile.
  ///
  /// In en, this message translates to:
  /// **'Reshared from {name}. Open profile'**
  String resharedFromOpenProfile(Object name);

  /// No description provided for @reshare.
  ///
  /// In en, this message translates to:
  /// **'Reshare'**
  String get reshare;

  /// No description provided for @discardStory.
  ///
  /// In en, this message translates to:
  /// **'Discard story?'**
  String get discardStory;

  /// No description provided for @storyWontPosted.
  ///
  /// In en, this message translates to:
  /// **'Your story won’t be posted.'**
  String get storyWontPosted;

  /// No description provided for @postAStory.
  ///
  /// In en, this message translates to:
  /// **'Post a Story'**
  String get postAStory;

  /// No description provided for @takeAPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Take a Photo'**
  String get takeAPhotoTitle;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get chooseFromGallery;

  /// No description provided for @unableDisplayPhoto.
  ///
  /// In en, this message translates to:
  /// **'Unable to display this photo.'**
  String get unableDisplayPhoto;

  /// No description provided for @dropHereDelete.
  ///
  /// In en, this message translates to:
  /// **'Drop here to delete'**
  String get dropHereDelete;

  /// No description provided for @editText.
  ///
  /// In en, this message translates to:
  /// **'Edit text: {text}'**
  String editText(Object text);

  /// No description provided for @emoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji {emoji}'**
  String emoji(Object emoji);

  /// No description provided for @refreshLikeStatus.
  ///
  /// In en, this message translates to:
  /// **'Refresh like status'**
  String get refreshLikeStatus;

  /// No description provided for @unlikeStory.
  ///
  /// In en, this message translates to:
  /// **'Unlike Story'**
  String get unlikeStory;

  /// No description provided for @likeStory.
  ///
  /// In en, this message translates to:
  /// **'Like Story'**
  String get likeStory;

  /// No description provided for @viewProfile2.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get viewProfile2;

  /// No description provided for @viewProfileOf.
  ///
  /// In en, this message translates to:
  /// **'View profile of {username}'**
  String viewProfileOf(Object username);

  /// No description provided for @canMentionUpPeople.
  ///
  /// In en, this message translates to:
  /// **'You can mention up to {maxMentions} people.'**
  String canMentionUpPeople(Object maxMentions);

  /// No description provided for @followPeopleMentionThemOrSearch.
  ///
  /// In en, this message translates to:
  /// **'Follow people to mention them, or search by name.'**
  String get followPeopleMentionThemOrSearch;

  /// No description provided for @mention.
  ///
  /// In en, this message translates to:
  /// **'Mention'**
  String get mention;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @searchPeople.
  ///
  /// In en, this message translates to:
  /// **'Search people'**
  String get searchPeople;

  /// No description provided for @peopleMentionCanReshareStory.
  ///
  /// In en, this message translates to:
  /// **'People you mention can reshare this story'**
  String get peopleMentionCanReshareStory;

  /// No description provided for @sendMessage2.
  ///
  /// In en, this message translates to:
  /// **'Send Message'**
  String get sendMessage2;

  /// No description provided for @sendReply.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get sendReply;

  /// No description provided for @writeSomething.
  ///
  /// In en, this message translates to:
  /// **'Write something…'**
  String get writeSomething;

  /// No description provided for @uploadingYourStory.
  ///
  /// In en, this message translates to:
  /// **'Uploading your story'**
  String get uploadingYourStory;

  /// No description provided for @postAnyway.
  ///
  /// In en, this message translates to:
  /// **'Post anyway'**
  String get postAnyway;

  /// No description provided for @somePeopleCouldntMentioned.
  ///
  /// In en, this message translates to:
  /// **'Some people couldn\'t be mentioned'**
  String get somePeopleCouldntMentioned;

  /// No description provided for @onlyCanSeeWhoViewedStory.
  ///
  /// In en, this message translates to:
  /// **'Only you can see who viewed your story.'**
  String get onlyCanSeeWhoViewedStory;

  /// No description provided for @noViewersYet.
  ///
  /// In en, this message translates to:
  /// **'No viewers yet.'**
  String get noViewersYet;

  /// No description provided for @openSProfile.
  ///
  /// In en, this message translates to:
  /// **'Open {name}\'s profile'**
  String openSProfile(Object name);

  /// No description provided for @likedThisStory.
  ///
  /// In en, this message translates to:
  /// **'Liked this story'**
  String get likedThisStory;

  /// No description provided for @viewerOptions.
  ///
  /// In en, this message translates to:
  /// **'Viewer options'**
  String get viewerOptions;

  /// No description provided for @viewStory.
  ///
  /// In en, this message translates to:
  /// **'View Story'**
  String get viewStory;

  /// No description provided for @addToStory.
  ///
  /// In en, this message translates to:
  /// **'Add to Story'**
  String get addToStory;

  /// No description provided for @yourStory.
  ///
  /// In en, this message translates to:
  /// **'Your Story'**
  String get yourStory;

  /// No description provided for @viewerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{viewStoryLabel}. Viewer unavailable.'**
  String viewerUnavailable(Object viewStoryLabel);

  /// No description provided for @viewerUnavailable2.
  ///
  /// In en, this message translates to:
  /// **'Viewer unavailable'**
  String get viewerUnavailable2;

  /// No description provided for @viewProfilePicture.
  ///
  /// In en, this message translates to:
  /// **'View profile picture'**
  String get viewProfilePicture;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'{semanticsLabel}. {viewStoryLabel} or {addStoryLabel}'**
  String or(Object semanticsLabel, Object viewStoryLabel, Object addStoryLabel);

  /// No description provided for @monthName.
  ///
  /// In en, this message translates to:
  /// **'{month, select, m1{January} m2{February} m3{March} m4{April} m5{May} m6{June} m7{July} m8{August} m9{September} m10{October} m11{November} m12{December} other{}}'**
  String monthName(String month);

  /// No description provided for @tabReels.
  ///
  /// In en, this message translates to:
  /// **'Reels'**
  String get tabReels;

  /// No description provided for @reelNoun.
  ///
  /// In en, this message translates to:
  /// **'Reel'**
  String get reelNoun;

  /// No description provided for @newReel.
  ///
  /// In en, this message translates to:
  /// **'New Reel'**
  String get newReel;

  /// No description provided for @writeCaption.
  ///
  /// In en, this message translates to:
  /// **'Write a caption...'**
  String get writeCaption;

  /// No description provided for @shareNow.
  ///
  /// In en, this message translates to:
  /// **'Share Now'**
  String get shareNow;

  /// No description provided for @noReelsYet.
  ///
  /// In en, this message translates to:
  /// **'No reels yet'**
  String get noReelsYet;

  /// No description provided for @beFirstToShareReel.
  ///
  /// In en, this message translates to:
  /// **'Be the first to share one.'**
  String get beFirstToShareReel;

  /// No description provided for @reelsWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Reels will appear here.'**
  String get reelsWillAppearHere;

  /// No description provided for @unableLoadReelsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to load reels. Try again.'**
  String get unableLoadReelsTryAgain;

  /// No description provided for @reelCouldNotPlay.
  ///
  /// In en, this message translates to:
  /// **'This reel couldn\'t be played.'**
  String get reelCouldNotPlay;

  /// No description provided for @playbackSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get playbackSpeed;

  /// No description provided for @deleteReel.
  ///
  /// In en, this message translates to:
  /// **'Delete reel'**
  String get deleteReel;

  /// No description provided for @deleteThisReel.
  ///
  /// In en, this message translates to:
  /// **'Delete this reel?'**
  String get deleteThisReel;

  /// No description provided for @deletedReelCantBeRestored.
  ///
  /// In en, this message translates to:
  /// **'A deleted reel can\'t be restored.'**
  String get deletedReelCantBeRestored;

  /// No description provided for @reelDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reel deleted'**
  String get reelDeleted;

  /// No description provided for @hideReel.
  ///
  /// In en, this message translates to:
  /// **'Hide reel'**
  String get hideReel;

  /// No description provided for @reelHidden.
  ///
  /// In en, this message translates to:
  /// **'Reel hidden'**
  String get reelHidden;

  /// No description provided for @reelOptions.
  ///
  /// In en, this message translates to:
  /// **'Reel options'**
  String get reelOptions;

  /// No description provided for @openReel.
  ///
  /// In en, this message translates to:
  /// **'Open reel'**
  String get openReel;

  /// No description provided for @captionMore.
  ///
  /// In en, this message translates to:
  /// **'more...'**
  String get captionMore;

  /// No description provided for @reelTooLong.
  ///
  /// In en, this message translates to:
  /// **'This video is too long. Reels can be up to {seconds} seconds.'**
  String reelTooLong(int seconds);

  /// No description provided for @reelTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This video is too large. Reels can be up to {size}.'**
  String reelTooLarge(String size);

  /// No description provided for @reelUnsupportedVideo.
  ///
  /// In en, this message translates to:
  /// **'This video can\'t be used. Choose an MP4, MOV or WebM video.'**
  String get reelUnsupportedVideo;

  /// No description provided for @reelCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The camera isn\'t available. Choose a video from your gallery.'**
  String get reelCameraUnavailable;

  /// No description provided for @reelRecordingFailed.
  ///
  /// In en, this message translates to:
  /// **'The recording failed. Try again.'**
  String get reelRecordingFailed;

  /// No description provided for @startRecording.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get startRecording;

  /// No description provided for @switchCamera.
  ///
  /// In en, this message translates to:
  /// **'Switch camera'**
  String get switchCamera;

  /// No description provided for @chooseVideoFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose a video from the gallery'**
  String get chooseVideoFromGallery;

  /// No description provided for @uploadingYourReel.
  ///
  /// In en, this message translates to:
  /// **'Uploading your reel'**
  String get uploadingYourReel;

  /// No description provided for @reelProcessing.
  ///
  /// In en, this message translates to:
  /// **'Your reel is processing. It will be published when it\'s ready.'**
  String get reelProcessing;

  /// No description provided for @reelFailedShort.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get reelFailedShort;

  /// No description provided for @reelProcessingShort.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get reelProcessingShort;

  /// No description provided for @reelPublished.
  ///
  /// In en, this message translates to:
  /// **'Your reel is live'**
  String get reelPublished;

  /// No description provided for @couldntPublishReel.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t publish your reel'**
  String get couldntPublishReel;

  /// No description provided for @reelUploadInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The upload was interrupted. Check your connection and retry.'**
  String get reelUploadInterrupted;

  /// No description provided for @reelVideoGone.
  ///
  /// In en, this message translates to:
  /// **'The video is no longer on this phone. Create the reel again.'**
  String get reelVideoGone;

  /// No description provided for @reelNotEnoughSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough space on your phone. Free up {size} and try again.'**
  String reelNotEnoughSpace(String size);

  /// No description provided for @mobileData.
  ///
  /// In en, this message translates to:
  /// **'Mobile data'**
  String get mobileData;

  /// No description provided for @reelUseMobileData.
  ///
  /// In en, this message translates to:
  /// **'This video is {size} MB. Upload using mobile data?'**
  String reelUseMobileData(String size);

  /// No description provided for @uploadAction.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get uploadAction;

  /// No description provided for @waitForWifi.
  ///
  /// In en, this message translates to:
  /// **'Wait for Wi-Fi'**
  String get waitForWifi;

  /// No description provided for @reelWaitingForWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi'**
  String get reelWaitingForWifi;

  /// No description provided for @reelUploadPaused.
  ///
  /// In en, this message translates to:
  /// **'Upload paused: waiting for Wi-Fi'**
  String get reelUploadPaused;

  /// No description provided for @continueOnMobileData.
  ///
  /// In en, this message translates to:
  /// **'Continue on mobile data'**
  String get continueOnMobileData;

  /// No description provided for @reelUploadsChannel.
  ///
  /// In en, this message translates to:
  /// **'Reel uploads'**
  String get reelUploadsChannel;

  /// No description provided for @reelUploadsChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Tells you when an upload waits for Wi-Fi'**
  String get reelUploadsChannelDescription;

  /// No description provided for @couldntDeleteReel.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the reel. Try again.'**
  String get couldntDeleteReel;

  /// No description provided for @reelProcessingFailed.
  ///
  /// In en, this message translates to:
  /// **'The video couldn\'t be processed. Try another one.'**
  String get reelProcessingFailed;

  /// No description provided for @discardReel.
  ///
  /// In en, this message translates to:
  /// **'Discard reel?'**
  String get discardReel;

  /// No description provided for @reelWontBePublished.
  ///
  /// In en, this message translates to:
  /// **'This reel won\'t be published.'**
  String get reelWontBePublished;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Update ready'**
  String get updateReady;

  /// No description provided for @updateRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get updateRestart;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
