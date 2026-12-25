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
  /// **'Travibe needs your camera to take photos for your posts, stories and chats. You can turn it on in Settings.'**
  String get travibeNeedsCameraTakePhotosPosts;

  /// No description provided for @allowMicrophoneAccess.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access'**
  String get allowMicrophoneAccess;

  /// No description provided for @travibeNeedsMicrophoneVoiceCallsVoice.
  ///
  /// In en, this message translates to:
  /// **'Travibe needs your microphone for voice calls and voice messages. You can turn it on in Settings.'**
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
