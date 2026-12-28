// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get unableLoadResultsTryAgain => 'تعذر تحميل النتائج. حاول مرة أخرى.';

  @override
  String get unableSynchronizeNotificationsRetry =>
      'تعذرت مزامنة الإشعارات. حاول مرة أخرى.';

  @override
  String get errorGeneric => 'حدث خطأ ما. حاول مرة أخرى.';

  @override
  String get requestCancelledTryAgain => 'تم إلغاء الطلب. حاول مرة أخرى.';

  @override
  String get connectionTimedOutTryAgain => 'انتهت مهلة الاتصال. حاول مرة أخرى.';

  @override
  String get serverTookTooLongRespondTry =>
      'استغرق الخادم وقتًا طويلًا للرد. حاول مرة أخرى.';

  @override
  String get noInternetConnectionCheckConnectionRetry =>
      'لا يوجد اتصال بالإنترنت. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get unableConnectSecurelyTryAgain =>
      'تعذر الاتصال بشكل آمن. حاول مرة أخرى.';

  @override
  String get serverDidNotConfirmSignOut =>
      'لم يؤكد الخادم تسجيل الخروج. حاول مرة أخرى.';

  @override
  String get enterCurrentPassword => 'أدخل كلمة المرور الحالية.';

  @override
  String get accountDeletedSuccessfully => 'تم حذف الحساب بنجاح.';

  @override
  String get passwordNotAcceptedCheckTryAgain =>
      'كلمة المرور غير مقبولة. تحقق منها وحاول مرة أخرى.';

  @override
  String get sessionCouldNotVerifiedSignIn =>
      'تعذر التحقق من جلستك. سجّل الدخول للتأكد من حالة حسابك.';

  @override
  String get deletionResultCouldNotConfirmedDo =>
      'تعذر تأكيد نتيجة الحذف. لا تُعد الإرسال تلقائيًا. تأكد من إمكانية تسجيل الدخول، أو تواصل مع الدعم للتحقق من حالة حسابك.';

  @override
  String get accountSessionChanged => 'تغيّرت جلسة الحساب.';

  @override
  String get videoSavedGallery => 'تم حفظ الفيديو في المعرض';

  @override
  String get imageSavedGallery => 'تم حفظ الصورة في المعرض';

  @override
  String get unableSaveImageCheckConnectionAvailable =>
      'تعذر حفظ الصورة. تحقق من اتصالك ومساحة التخزين المتاحة، ثم حاول مرة أخرى.';

  @override
  String get imageUnavailable => 'الصورة غير متاحة';

  @override
  String get signInAgainViewImage => 'سجّل الدخول مرة أخرى لعرض هذه الصورة.';

  @override
  String get media => 'الوسائط';

  @override
  String get saveVideoGallery => 'حفظ الفيديو في المعرض';

  @override
  String get saveImageGallery => 'حفظ الصورة في المعرض';

  @override
  String get existingPhotoUploadHasNotFinished =>
      'لم تنتهِ معالجة الصورة المرفوعة بعد. تم الاحتفاظ بصورتك وتعديلاتك. اضغط حفظ مرة أخرى للتحقق من حالتها.';

  @override
  String get uploadResultUncertainPhotoEditsKept =>
      'نتيجة الرفع غير مؤكدة. تم الاحتفاظ بصورتك وتعديلاتك. اضغط حفظ مرة أخرى للتحقق من حالتها، ولا ترفعها من جديد حتى يؤكد الخادم النتيجة.';

  @override
  String get photoUploadCancelled => 'تم إلغاء رفع الصورة.';

  @override
  String get chooseJpegPngGifOrWebp =>
      'اختر صورة JPEG أو PNG أو GIF أو WebP باسم ملف صالح.';

  @override
  String get selectedMediaTooLarge => 'الملف المختار كبير جدًا.';

  @override
  String get photoUploadAuthorizationExpiredSaveAgain =>
      'انتهت صلاحية إذن رفع الصورة. اضغط حفظ مرة أخرى لإعادة المحاولة.';

  @override
  String get photoCouldNotProcessedSaveAgain =>
      'تعذرت معالجة الصورة. اضغط حفظ مرة أخرى لإعادة المحاولة.';

  @override
  String get serverReturnedUnexpectedUploadResponsePhoto =>
      'أرسل الخادم ردًا غير متوقع على الرفع. تم الاحتفاظ بصورتك وتعديلاتك. اضغط حفظ مرة أخرى للتحقق من حالة الصورة.';

  @override
  String get photoBytesWereUploadedButProcessing =>
      'تم رفع الصورة، لكن تعذر تأكيد معالجتها. تم الاحتفاظ بصورتك وتعديلاتك. اضغط حفظ مرة أخرى للتحقق من حالة الصورة.';

  @override
  String get unableUploadPhotoSaveAgainRetry =>
      'تعذر رفع صورتك. اضغط حفظ مرة أخرى لإعادة المحاولة.';

  @override
  String get unableReadCursorPaginationRetry =>
      'تعذرت قراءة بيانات الصفحات. حاول مرة أخرى.';

  @override
  String get unableReadPaginatedResultsRetry =>
      'تعذرت قراءة صفحات النتائج. حاول مرة أخرى.';

  @override
  String get turnOnNotifications => 'تفعيل الإشعارات';

  @override
  String get getNotifiedWhenSomeoneFollowsLikes =>
      'اعرف أولًا بأول عندما يتابعك أحد أو يُعجب بمنشوراتك أو يرسل إليك رسالة';

  @override
  String get turnOnNotificationsCalls => 'تفعيل إشعارات المكالمات';

  @override
  String get seeIncomingCallsReturnToCall =>
      'اعرف من يتصل بك، وارجع إلى المكالمة من أعلى الشاشة. يمكنك الاتصال حتى بدونها.';

  @override
  String get commonTurnOn => 'تفعيل';

  @override
  String get unableRefreshNotifications => 'تعذر تحديث الإشعارات.';

  @override
  String get unableReceiveNotifications => 'تعذر استلام الإشعارات.';

  @override
  String get unableOpenNotifications => 'تعذر فتح الإشعارات.';

  @override
  String get unableReadInitialNotification => 'تعذرت قراءة الإشعار الأول.';

  @override
  String get notificationsCurrentlyUnavailable => 'الإشعارات غير متاحة حاليًا.';

  @override
  String get unableResetNotificationRegistration =>
      'تعذرت إعادة ضبط تسجيل الإشعارات.';

  @override
  String get unableCheckNotificationPermission =>
      'تعذر التحقق من إذن الإشعارات.';

  @override
  String get unableRequestNotificationPermission => 'تعذر طلب إذن الإشعارات.';

  @override
  String get unableRetrieveNotificationToken =>
      'تعذر الحصول على رمز الإشعارات.';

  @override
  String get newNotificationTokenNotAvailableYet =>
      'رمز الإشعارات الجديد غير متاح بعد.';

  @override
  String get unableRegisterNotificationsRetry =>
      'تعذر تسجيل الإشعارات. حاول مرة أخرى.';

  @override
  String get unableRevokePreviousNotificationRegistration =>
      'تعذر إلغاء تسجيل الإشعارات السابق.';

  @override
  String get unableRemoveEarlierNotificationRegistrationRetry =>
      'تعذرت إزالة تسجيل إشعارات سابق. حاول مرة أخرى.';

  @override
  String get notificationsAreOff => 'الإشعارات متوقفة';

  @override
  String get turnOnNotificationsInSettingsKnow =>
      'فعّل الإشعارات من الإعدادات لتعرف عندما يتابعك أحد أو يُعجب بمنشوراتك أو يرسل إليك رسالة.';

  @override
  String get allowPhotoAccess => 'السماح بالوصول إلى الصور';

  @override
  String get travibeNeedsAccessPhotosSoCan =>
      'يحتاج Travibe إلى الوصول إلى صورك حتى تتمكن من إضافتها إلى منشوراتك وقصصك وملفك الشخصي ومحادثاتك. يمكنك تفعيل ذلك من الإعدادات.';

  @override
  String get allowSavingPhotos => 'السماح بالحفظ في الصور';

  @override
  String get travibeNeedsPermissionAddPhotosSo =>
      'يحتاج Travibe إلى إذن لإضافة الصور حتى يتمكن من حفظ الوسائط من محادثاتك. يمكنك تفعيل ذلك من الإعدادات.';

  @override
  String get allowCameraAccess => 'السماح بالوصول إلى الكاميرا';

  @override
  String get travibeNeedsCameraTakePhotosPosts =>
      'يحتاج Travibe إلى الكاميرا لالتقاط صور لمنشوراتك وقصصك ومحادثاتك ولتسجيل مقاطع الريلز. يمكنك تفعيل ذلك من الإعدادات.';

  @override
  String get allowMicrophoneAccess => 'السماح بالوصول إلى الميكروفون';

  @override
  String get travibeNeedsMicrophoneVoiceCallsVoice =>
      'يحتاج Travibe إلى الميكروفون للمكالمات والرسائل الصوتية وصوت مقاطع الريلز. يمكنك تفعيل ذلك من الإعدادات.';

  @override
  String get openSettingsTravibeChangePermission =>
      'افتح الإعدادات ‹ Travibe لتغيير هذا الإذن.';

  @override
  String get commonNotNow => 'ليس الآن';

  @override
  String get commonOpenSettings => 'فتح الإعدادات';

  @override
  String get signInChooseCity => 'سجّل الدخول لاختيار مدينة.';

  @override
  String get unableLoadCitySuggestionsTryAgain =>
      'تعذر تحميل اقتراحات المدن. حاول مرة أخرى.';

  @override
  String get unableConfirmCityChooseCityAgain =>
      'تعذر تأكيد هذه المدينة. اختر مدينة مرة أخرى.';

  @override
  String get openstreetmapContributors => '© مساهمو OpenStreetMap';

  @override
  String get confirmingCity => 'جارٍ تأكيد المدينة…';

  @override
  String get findingCities => 'جارٍ البحث عن المدن…';

  @override
  String get retryCities => 'إعادة تحميل المدن';

  @override
  String get noCitiesFoundTryAnotherName =>
      'لم يتم العثور على مدن. جرّب اسمًا آخر.';

  @override
  String get currentCity => 'المدينة الحالية';

  @override
  String get searchCurrentCity => 'ابحث عن مدينتك الحالية';

  @override
  String get cityRequestTimedOut => 'انتهت مهلة البحث عن المدينة.';

  @override
  String citySearchBusyTryAgainIn(Object seconds) {
    return 'البحث عن المدن مزدحم. حاول مرة أخرى بعد $seconds ث.';
  }

  @override
  String get citySearchBusyTryAgainShortly =>
      'البحث عن المدن مزدحم. حاول مرة أخرى بعد قليل.';

  @override
  String get unableReadCountriesTryAgain =>
      'تعذرت قراءة قائمة الدول. حاول مرة أخرى.';

  @override
  String get nationality => 'الجنسية';

  @override
  String get unableLoadCountries => 'تعذر تحميل الدول.';

  @override
  String get noCountriesFound => 'لم يتم العثور على دول.';

  @override
  String get searchCountry => 'ابحث عن دولة';

  @override
  String fieldRequired(Object text) {
    return '$text، مطلوب';
  }

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get captionReadMore => 'اقرأ المزيد...';

  @override
  String get captionShowLess => ' عرض أقل';

  @override
  String showAll(Object length) {
    return 'عرض الكل $length';
  }

  @override
  String get moreOptions => 'خيارات إضافية';

  @override
  String mediaPosition(Object image, Object index, Object length) {
    return '$image $index من $length';
  }

  @override
  String get playVideo => 'تشغيل الفيديو';

  @override
  String get viewImage => 'عرض الصورة';

  @override
  String get openPost => 'فتح المنشور';

  @override
  String get commonUpdating => 'جارٍ التحديث…';

  @override
  String get followStateFollowing => 'تتابعه';

  @override
  String get followStateRequested => 'تم الطلب';

  @override
  String get followAction => 'متابعة';

  @override
  String get sharePost => 'مشاركة المنشور';

  @override
  String get unsavePost => 'إلغاء حفظ المنشور';

  @override
  String get savePost => 'حفظ المنشور';

  @override
  String get unlikePost => 'إلغاء الإعجاب بالمنشور';

  @override
  String get likePost => 'الإعجاب بالمنشور';

  @override
  String get likeAction => 'إعجاب';

  @override
  String get viewLikes => 'عرض الإعجابات';

  @override
  String get recentSearches => 'عمليات البحث الأخيرة';

  @override
  String get clearAll => 'مسح الكل';

  @override
  String removeItem(Object labelOf) {
    return 'إزالة $labelOf';
  }

  @override
  String get showLess => 'عرض أقل';

  @override
  String get showMore => 'عرض المزيد';

  @override
  String get commonLoading => 'جارٍ التحميل';

  @override
  String get commonDismiss => 'إغلاق';

  @override
  String uploadedPercent(Object round) {
    return 'تم رفع $round%';
  }

  @override
  String countThousands(Object count) {
    return '$count ألف';
  }

  @override
  String countMillions(Object count) {
    return '$count مليون';
  }

  @override
  String get timeNow => 'الآن';

  @override
  String timeMinutes(Object count) {
    return '$count د';
  }

  @override
  String timeHours(Object count) {
    return '$count س';
  }

  @override
  String timeDays(Object count) {
    return '$count ي';
  }

  @override
  String timeWeeks(Object count) {
    return '$count أسبوع';
  }

  @override
  String likesCount(num count, String text) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$text إعجاب',
      many: '$text إعجابًا',
      few: '$text إعجابات',
      two: 'إعجابان',
      one: 'إعجاب واحد',
    );
    return '$_temp0';
  }

  @override
  String viewsCount(num count, String text) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$text مشاهدة',
      many: '$text مشاهدة',
      few: '$text مشاهدات',
      two: 'مشاهدتان',
      one: 'مشاهدة واحدة',
    );
    return '$_temp0';
  }

  @override
  String repliesCount(num count, String text) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$text رد',
      many: '$text ردًا',
      few: '$text ردود',
      two: 'ردان',
      one: 'رد واحد',
    );
    return '$_temp0';
  }

  @override
  String followersCount(num count, String text) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$text متابع',
      many: '$text متابعًا',
      few: '$text متابعين',
      two: 'متابعان',
      one: 'متابع واحد',
    );
    return '$_temp0';
  }

  @override
  String followingCount(Object count) {
    return 'يتابع $count';
  }

  @override
  String likesSpoken(num count, String text) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$text إعجاب',
      many: '$text إعجابًا',
      few: '$text إعجابات',
      two: 'إعجابان',
      one: 'إعجاب واحد',
    );
    return '$_temp0';
  }

  @override
  String viewsSpoken(num count, String text) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$text مشاهدة',
      many: '$text مشاهدة',
      few: '$text مشاهدات',
      two: 'مشاهدتان',
      one: 'مشاهدة واحدة',
    );
    return '$_temp0';
  }

  @override
  String nationalityName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'AC': 'أسنسيوني',
      'AD': 'أندوري',
      'AE': 'إماراتي',
      'AF': 'أفغاني',
      'AG': 'أنتيغوي',
      'AI': 'أنغويلي',
      'AL': 'ألباني',
      'AM': 'أرميني',
      'AO': 'أنغولي',
      'AQ': 'من أنتاركتيكا',
      'AR': 'أرجنتيني',
      'AS': 'من ساموا الأمريكية',
      'AT': 'نمساوي',
      'AU': 'أسترالي',
      'AW': 'أروبي',
      'AX': 'أولاندي',
      'AZ': 'أذربيجاني',
      'BA': 'بوسني',
      'BB': 'بربادوسي',
      'BD': 'بنغلاديشي',
      'BE': 'بلجيكي',
      'BF': 'بوركيني',
      'BG': 'بلغاري',
      'BH': 'بحريني',
      'BI': 'بوروندي',
      'BJ': 'بنيني',
      'BL': 'من سان بارتيلمي',
      'BM': 'برمودي',
      'BN': 'بروناوي',
      'BO': 'بوليفي',
      'BQ': 'بونيري',
      'BR': 'برازيلي',
      'BS': 'باهامي',
      'BT': 'بوتاني',
      'BV': 'من جزيرة بوفيه',
      'BW': 'بوتسواني',
      'BY': 'بيلاروسي',
      'BZ': 'بليزي',
      'CA': 'كندي',
      'CC': 'من جزر كوكوس',
      'CD': 'كونغولي',
      'CF': 'من أفريقيا الوسطى',
      'CG': 'كونغولي',
      'CH': 'سويسري',
      'CI': 'إيفواري',
      'CK': 'من جزر كوك',
      'CL': 'تشيلي',
      'CM': 'كاميروني',
      'CN': 'صيني',
      'CO': 'كولومبي',
      'CR': 'كوستاريكي',
      'CU': 'كوبي',
      'CV': 'من الرأس الأخضر',
      'CW': 'كوراساوي',
      'CX': 'من جزيرة كريسماس',
      'CY': 'قبرصي',
      'CZ': 'تشيكي',
      'DE': 'ألماني',
      'DJ': 'جيبوتي',
      'DK': 'دنماركي',
      'DM': 'دومينيكي',
      'DO': 'دومينيكاني',
      'DZ': 'جزائري',
      'EC': 'إكوادوري',
      'EE': 'إستوني',
      'EG': 'مصري',
      'EH': 'صحراوي',
      'ER': 'إريتري',
      'ES': 'إسباني',
      'ET': 'إثيوبي',
      'FI': 'فنلندي',
      'FJ': 'فيجي',
      'FK': 'من جزر فوكلاند',
      'FM': 'ميكرونيزي',
      'FO': 'فاروي',
      'FR': 'فرنسي',
      'GA': 'غابوني',
      'GB': 'بريطاني',
      'GD': 'غرينادي',
      'GE': 'جورجي',
      'GF': 'من غويانا الفرنسية',
      'GG': 'غيرنزي',
      'GH': 'غاني',
      'GI': 'من جبل طارق',
      'GL': 'غرينلاندي',
      'GM': 'غامبي',
      'GN': 'غيني',
      'GP': 'غوادلوبي',
      'GQ': 'من غينيا الاستوائية',
      'GR': 'يوناني',
      'GS': 'من جورجيا الجنوبية',
      'GT': 'غواتيمالي',
      'GU': 'غوامي',
      'GW': 'من غينيا بيساو',
      'GY': 'غياني',
      'HK': 'من هونغ كونغ',
      'HM': 'من جزيرة هيرد',
      'HN': 'هندوراسي',
      'HR': 'كرواتي',
      'HT': 'هايتي',
      'HU': 'مجري',
      'ID': 'إندونيسي',
      'IE': 'أيرلندي',
      'IL': 'إسرائيلي',
      'IM': 'مانكسي',
      'IN': 'هندي',
      'IO': 'تشاغوسي',
      'IQ': 'عراقي',
      'IR': 'إيراني',
      'IS': 'آيسلندي',
      'IT': 'إيطالي',
      'JE': 'من جزيرة جيرسي',
      'JM': 'جامايكي',
      'JO': 'أردني',
      'JP': 'ياباني',
      'KE': 'كيني',
      'KG': 'قيرغيزي',
      'KH': 'كمبودي',
      'KI': 'كيريباتي',
      'KM': 'قمري',
      'KN': 'من سانت كيتس',
      'KP': 'كوري شمالي',
      'KR': 'كوري جنوبي',
      'KW': 'كويتي',
      'KY': 'من جزر كايمان',
      'KZ': 'كازاخستاني',
      'LA': 'لاوسي',
      'LB': 'لبناني',
      'LC': 'من سانت لوسيا',
      'LI': 'ليختنشتايني',
      'LK': 'سريلانكي',
      'LR': 'ليبيري',
      'LS': 'ليسوتي',
      'LT': 'ليتواني',
      'LU': 'لوكسمبورغي',
      'LV': 'لاتفي',
      'LY': 'ليبي',
      'MA': 'مغربي',
      'MC': 'من موناكو',
      'MD': 'مولدوفي',
      'ME': 'من الجبل الأسود',
      'MF': 'من سان مارتن',
      'MG': 'مدغشقري',
      'MH': 'من جزر مارشال',
      'MK': 'مقدوني شمالي',
      'ML': 'مالي',
      'MM': 'بورمي',
      'MN': 'منغولي',
      'MO': 'من ماكاو',
      'MP': 'من جزر ماريانا الشمالية',
      'MQ': 'مارتينيكي',
      'MR': 'موريتاني',
      'MS': 'من مونتسرات',
      'MT': 'مالطي',
      'MU': 'موريشيوسي',
      'MV': 'مالديفي',
      'MW': 'مالاوي',
      'MX': 'مكسيكي',
      'MY': 'ماليزي',
      'MZ': 'موزمبيقي',
      'NA': 'ناميبي',
      'NC': 'من كاليدونيا الجديدة',
      'NE': 'نيجري',
      'NF': 'من جزيرة نورفولك',
      'NG': 'نيجيري',
      'NI': 'نيكاراغوي',
      'NL': 'هولندي',
      'NO': 'نرويجي',
      'NP': 'نيبالي',
      'NR': 'ناوروي',
      'NU': 'نيوي',
      'NZ': 'نيوزيلندي',
      'OM': 'عُماني',
      'PA': 'بنمي',
      'PE': 'بيروفي',
      'PF': 'من بولينيزيا الفرنسية',
      'PG': 'من بابوا غينيا الجديدة',
      'PH': 'فلبيني',
      'PK': 'باكستاني',
      'PL': 'بولندي',
      'PM': 'من سان بيير وميكلون',
      'PN': 'من جزر بيتكيرن',
      'PR': 'بورتوريكي',
      'PS': 'فلسطيني',
      'PT': 'برتغالي',
      'PW': 'بالاوي',
      'PY': 'باراغواياني',
      'QA': 'قطري',
      'RE': 'ريونيوني',
      'RO': 'روماني',
      'RS': 'صربي',
      'RU': 'روسي',
      'RW': 'رواندي',
      'SA': 'سعودي',
      'SB': 'من جزر سليمان',
      'SC': 'سيشيلي',
      'SD': 'سوداني',
      'SE': 'سويدي',
      'SG': 'سنغافوري',
      'SH': 'من سانت هيلينا',
      'SI': 'سلوفيني',
      'SJ': 'من سفالبارد',
      'SK': 'سلوفاكي',
      'SL': 'سيراليوني',
      'SM': 'من سان مارينو',
      'SN': 'سنغالي',
      'SO': 'صومالي',
      'SR': 'سورينامي',
      'SS': 'جنوب سوداني',
      'ST': 'من ساو تومي',
      'SV': 'سلفادوري',
      'SX': 'من سينت مارتن',
      'SY': 'سوري',
      'SZ': 'إسواتيني',
      'TA': 'من تريستان دا كونا',
      'TC': 'من جزر توركس وكايكوس',
      'TD': 'تشادي',
      'TF': 'من الأراضي الفرنسية الجنوبية',
      'TG': 'توغولي',
      'TH': 'تايلاندي',
      'TJ': 'طاجيكستاني',
      'TK': 'توكيلاوي',
      'TL': 'تيموري',
      'TM': 'تركمانستاني',
      'TN': 'تونسي',
      'TO': 'تونغي',
      'TR': 'تركي',
      'TT': 'ترينيدادي',
      'TV': 'توفالي',
      'TW': 'تايواني',
      'TZ': 'تنزاني',
      'UA': 'أوكراني',
      'UG': 'أوغندي',
      'UM': 'أمريكي',
      'US': 'أمريكي',
      'UY': 'أوروغواياني',
      'UZ': 'أوزبكي',
      'VA': 'من الفاتيكان',
      'VC': 'من سانت فنسنت',
      'VE': 'فنزويلي',
      'VG': 'من جزر العذراء البريطانية',
      'VI': 'من جزر العذراء الأمريكية',
      'VN': 'فيتنامي',
      'VU': 'من فانواتو',
      'WF': 'من واليس وفوتونا',
      'WS': 'ساموي',
      'XK': 'كوسوفي',
      'YE': 'يمني',
      'YT': 'من مايوت',
      'ZA': 'جنوب أفريقي',
      'ZM': 'زامبي',
      'ZW': 'زيمبابوي',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get unableVerifySessionCheckConnectionRetry =>
      'تعذر التحقق من جلستك. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String unableLoadOnboardingData(Object path) {
    return 'تعذر تحميل البيانات. حاول مرة أخرى.';
  }

  @override
  String get unableSaveChoiceRetry => 'تعذر حفظ اختيارك. حاول مرة أخرى.';

  @override
  String get unableLoadOnboarding => 'تعذر تحميل المقدمة.';

  @override
  String get skip => 'تخطي';

  @override
  String get getStarted => 'ابدأ الآن';

  @override
  String get commonNext => 'التالي';

  @override
  String get unableLoadLanguages => 'تعذر تحميل اللغات.';

  @override
  String get unableSaveLanguageRetry => 'تعذر حفظ اللغة. حاول مرة أخرى.';

  @override
  String get language => 'اللغة';

  @override
  String get unableSignInWithGoogleRetry =>
      'تعذر تسجيل الدخول باستخدام Google. حاول مرة أخرى.';

  @override
  String get enterEmail => 'أدخل بريدك الإلكتروني';

  @override
  String get enterValidEmailAddress => 'أدخل بريدًا إلكترونيًا صالحًا';

  @override
  String get enterPassword => 'أدخل كلمة المرور';

  @override
  String get passwordMustAtLeast8Characters =>
      'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل وأن تحتوي على حرف ورقم';

  @override
  String get logOutCouldNotConfirmedStill =>
      'تعذر تأكيد تسجيل الخروج. ما زلت مسجّل الدخول على هذا الجهاز. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get unableVerifyAccountRetry => 'تعذر التحقق من حسابك. حاول مرة أخرى.';

  @override
  String get googleDidNotReturnIdToken =>
      'لم يُرسل Google رمز الهوية. حاول مرة أخرى.';

  @override
  String get signInInterrupted => 'انقطعت عملية تسجيل الدخول.';

  @override
  String get unableReadGoogleSignInResponse =>
      'تعذرت قراءة رد تسجيل الدخول من Google.';

  @override
  String get invalidResponseFormat => 'تنسيق الرد غير صالح';

  @override
  String get unableConfirmNewEmailRetry =>
      'تعذر تأكيد بريدك الإلكتروني الجديد. حاول مرة أخرى.';

  @override
  String get noResetTokenReturnedByServer =>
      'لم يُرسل الخادم رمز إعادة التعيين';

  @override
  String get googleSignInCurrentlyAvailableOn =>
      'تسجيل الدخول باستخدام Google متاح حاليًا على iOS.';

  @override
  String get cancelPasswordReset => 'إلغاء إعادة تعيين كلمة المرور؟';

  @override
  String get newPasswordWontSavedYoullReturn =>
      'لن يتم حفظ كلمة المرور الجديدة، وستعود إلى تسجيل الدخول.';

  @override
  String get cancelReset => 'إلغاء إعادة التعيين';

  @override
  String get commonContinue => 'متابعة';

  @override
  String get createNewPassword => 'إنشاء كلمة مرور جديدة';

  @override
  String get newPasswordMustDifferentFromPrevious =>
      'يجب أن تكون كلمة المرور الجديدة مختلفة عن السابقة.';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get enterYourPasswordHint => 'أدخل كلمة المرور';

  @override
  String get enterNewPassword => 'أدخل كلمة مرور جديدة';

  @override
  String get passwordMustAtLeast8Characters2 =>
      'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get reEnterPassword => 'أعد إدخال كلمة المرور';

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get resetting => 'جارٍ إعادة التعيين...';

  @override
  String get resetPassword => 'إعادة تعيين كلمة المرور';

  @override
  String get atLeast8Characters => '8 أحرف على الأقل';

  @override
  String get passwordUpdated => 'تم تحديث كلمة المرور!';

  @override
  String get passwordHasBeenChangedSuccessfullyCan =>
      'تم تغيير كلمة المرور بنجاح. يمكنك الآن تسجيل الدخول بكلمة المرور الجديدة.';

  @override
  String get logInNow => 'سجّل الدخول الآن';

  @override
  String get forgotYourPassword => 'هل نسيت كلمة المرور؟';

  @override
  String get noWorriesEnterEmailAddressWell =>
      'لا تقلق! أدخل بريدك الإلكتروني وسنرسل إليك رمز تحقق لإعادة تعيين كلمة المرور.';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get enterYourEmailHint => 'أدخل بريدك الإلكتروني';

  @override
  String get commonSendingDots => 'جارٍ الإرسال...';

  @override
  String get sendCode => 'إرسال الرمز';

  @override
  String get rememberYourPassword => 'هل تتذكر كلمة المرور؟';

  @override
  String get logInAction => 'تسجيل الدخول';

  @override
  String get newCodeHasBeenSentEmail =>
      'تم إرسال رمز جديد إلى بريدك الإلكتروني';

  @override
  String get verifyYourEmail => 'تأكيد البريد الإلكتروني';

  @override
  String get enter4DigitCodeWeSent =>
      'أدخل الرمز المكوّن من 4 أرقام الذي أرسلناه إلى بريدك الإلكتروني';

  @override
  String get verifying => 'جارٍ التحقق...';

  @override
  String get verify => 'تحقق';

  @override
  String get didntGetOtp => 'لم يصلك الرمز؟ ';

  @override
  String get resendOtp => 'إعادة إرسال الرمز';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get heyWelcomeBack => 'أهلًا،\nمرحبًا بعودتك!';

  @override
  String get password => 'كلمة المرور';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get loggingIn => 'جارٍ تسجيل الدخول...';

  @override
  String get google => 'Google';

  @override
  String get apple => 'Apple';

  @override
  String get dontHaveAccount => 'ليس لديك حساب؟';

  @override
  String get signUp => 'إنشاء حساب';

  @override
  String get wrongOtpTryAgain => 'الرمز غير صحيح، حاول مرة أخرى';

  @override
  String get tooManyAttemptsTapResendOtp =>
      'محاولات كثيرة جدًا. اضغط على إعادة إرسال الرمز';

  @override
  String get createYourAccount => 'أنشئ\nحسابك';

  @override
  String get enterPassword2 => 'أدخل كلمة مرور';

  @override
  String get confirmPassword2 => 'أكّد كلمة المرور';

  @override
  String get alreadyHaveAccount => 'هل لديك حساب بالفعل؟';

  @override
  String get orLoginWith => 'أو تسجيل الدخول باستخدام';

  @override
  String get emailAlreadyExists => 'البريد الإلكتروني مستخدم بالفعل';

  @override
  String get accountWithEmailExistsLogIn =>
      'يوجد حساب بهذا البريد الإلكتروني. سجّل الدخول أو استخدم بريدًا آخر.';

  @override
  String get logInInstead => 'تسجيل الدخول بدلًا من ذلك';

  @override
  String get tryAnotherEmail => 'جرّب بريدًا آخر';

  @override
  String get termsAgreement =>
      'عمري 13 عامًا أو أكثر وأوافق على شروط الخدمة وسياسة الخصوصية';

  @override
  String get termsAgreementLead => 'عمري 13 عامًا أو أكثر وأوافق على ';

  @override
  String get termsOfService => 'شروط الخدمة';

  @override
  String get termsAgreementAnd => ' و';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get unableRestoreSavedProfileDetailsRetry =>
      'تعذرت استعادة بيانات الملف الشخصي المحفوظة. حاول مرة أخرى أو تابع تعديل بياناتك.';

  @override
  String get unableClearCurrentCity => 'تعذر مسح مدينتك الحالية.';

  @override
  String get unableSaveCurrentCity => 'تعذر حفظ مدينتك الحالية.';

  @override
  String get yourSessionChanged => 'تغيّرت جلستك.';

  @override
  String get chooseJpegPngGifOrWebp2 =>
      'اختر صورة JPEG أو PNG أو GIF أو WebP من المعرض.';

  @override
  String get photoSelectionUnavailableOnDevice =>
      'اختيار الصور غير متاح على هذا الجهاز.';

  @override
  String get unableSelectPhotoTryAgain => 'تعذر اختيار صورة. حاول مرة أخرى.';

  @override
  String get chooseJpegPngGifOrWebp3 => 'اختر صورة JPEG أو PNG أو GIF أو WebP.';

  @override
  String get photoSavedButItsPreviewNot =>
      'تم حفظ الصورة لكن معاينتها غير متاحة بعد. أعد المحاولة لتحديثها.';

  @override
  String get usernameIsRequired => 'اسم المستخدم مطلوب.';

  @override
  String get checkYourUsername => 'تحقق من اسم المستخدم.';

  @override
  String get usernameTakenSentence => 'اسم المستخدم محجوز بالفعل.';

  @override
  String get accountChangedReopenProfileSetup =>
      'تغيّر حسابك. أعد فتح إعداد الملف الشخصي.';

  @override
  String get serverHasNotConfirmedProfileCompletion =>
      'لم يؤكد الخادم اكتمال الملف الشخصي. حاول مرة أخرى.';

  @override
  String get fullNameRequired => 'الاسم الكامل مطلوب.';

  @override
  String get useAtMost255Characters => 'استخدم 255 حرفًا كحد أقصى.';

  @override
  String get use330Characters => 'استخدم من 3 إلى 30 حرفًا.';

  @override
  String get useLettersNumbersUnderscoresOrDots =>
      'استخدم حروفًا إنجليزية أو أرقامًا أو شرطات سفلية أو نقاطًا، ولا تبدأ أو تنتهِ بنقطة.';

  @override
  String selectUpDistinct(Object limit, Object path) {
    return 'اختر $limit كحد أقصى دون تكرار.';
  }

  @override
  String selectFromCurrentCatalog(Object path) {
    return 'اختر من القائمة الحالية.';
  }

  @override
  String get unableUpdateProfileSetupTryAgain =>
      'تعذر تحديث إعداد الملف الشخصي. حاول مرة أخرى.';

  @override
  String get invalidPhoto => 'الصورة غير صالحة.';

  @override
  String get selectMaleFemaleOrOther => 'اختر ذكر أو أنثى أو آخر.';

  @override
  String get unableReadProfileSetupResponseTry =>
      'تعذرت قراءة رد إعداد الملف الشخصي. حاول مرة أخرى.';

  @override
  String get referenceOptionsTemporarilyUnavailableTryAgain =>
      'الخيارات غير متاحة مؤقتًا. حاول مرة أخرى لاحقًا.';

  @override
  String get invalidReferenceCatalogResponse => 'رد قائمة الخيارات غير صالح.';

  @override
  String get duplicateReferenceCatalogValue =>
      'توجد قيمة مكررة في قائمة الخيارات.';

  @override
  String get commonRefresh => 'تحديث';

  @override
  String get profileSetup => 'إعداد الملف الشخصي';

  @override
  String get commonDone => 'تم';

  @override
  String get continueToHome => 'المتابعة إلى الرئيسية';

  @override
  String get noOptionsAvailableRightNow => 'لا توجد خيارات متاحة الآن.';

  @override
  String get skipForNow => 'تخطي الآن';

  @override
  String stepOf(Object current, Object count) {
    return 'الخطوة $current من $count';
  }

  @override
  String get addProfilePhoto => 'أضف صورة شخصية';

  @override
  String get helpOthersRecognize => 'ساعد الآخرين في التعرف عليك';

  @override
  String get retryPhoto => 'إعادة محاولة رفع الصورة';

  @override
  String get removeSelectedPhoto => 'إزالة الصورة المختارة';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get enterFullName => 'أدخل اسمك الكامل';

  @override
  String get userName => 'اسم المستخدم';

  @override
  String get enterYourUsername => 'أدخل اسم المستخدم';

  @override
  String get commonSavingDots => 'جارٍ الحفظ...';

  @override
  String get checkingAvailability => 'جارٍ التحقق من التوفر...';

  @override
  String get usernameIsAvailable => 'اسم المستخدم متاح';

  @override
  String get usernameAlreadyTaken => 'اسم المستخدم محجوز بالفعل';

  @override
  String get invalidUsername => 'اسم المستخدم غير صالح';

  @override
  String get retryUsernameCheck => 'إعادة التحقق من اسم المستخدم';

  @override
  String get selectCurrentCity => 'اختر مدينتك الحالية';

  @override
  String get clearCurrentCity => 'مسح المدينة الحالية';

  @override
  String canSelectUpLanguages(Object maxLanguages) {
    return 'يمكنك اختيار $maxLanguages لغات كحد أقصى';
  }

  @override
  String canSelectUpInterests(Object maxInterests) {
    return 'يمكنك اختيار $maxInterests اهتمامات كحد أقصى';
  }

  @override
  String get languagesSpoken => 'اللغات المنطوقة';

  @override
  String selectLanguagesSpeakMax(Object maxLanguages) {
    return 'اختر اللغات التي تتحدثها ($maxLanguages كحد أقصى)';
  }

  @override
  String get interests => 'الاهتمامات';

  @override
  String whatExcitesMostMax(Object maxInterests) {
    return 'ما الذي يثير حماسك أكثر؟ ($maxInterests كحد أقصى)';
  }

  @override
  String get addAnother => 'إضافة أخرى';

  @override
  String canSelectUpTravelStyles(Object maxSelection) {
    return 'يمكنك اختيار $maxSelection أساليب سفر كحد أقصى';
  }

  @override
  String get travelStyle => 'أسلوب السفر';

  @override
  String howDoLoveTravelMax(Object maxSelection) {
    return 'كيف تحب السفر؟ ($maxSelection كحد أقصى)';
  }

  @override
  String get destinations => 'الوجهات';

  @override
  String get hotels => 'الفنادق';

  @override
  String get trips => 'الرحلات';

  @override
  String get localGuides => 'مرشدون محليون';

  @override
  String get explore => 'استكشاف';

  @override
  String get comingSoon => 'قريبًا';

  @override
  String get discoverDestinationsHotelsHiddenGemsWere =>
      'اكتشف الوجهات والفنادق والأماكن المخفية. نحن نبني شيئًا مميزًا من أجلك.';

  @override
  String get greetingFallbackName => 'صديقي';

  @override
  String reportThanks(String noun) {
    String _temp0 = intl.Intl.selectLogic(noun, {
      'reel': 'هذا الريل',
      'story': 'هذه القصة',
      'comment': 'هذا التعليق',
      'other': 'هذا المحتوى',
    });
    return 'شكرًا لك، سنراجع $_temp0';
  }

  @override
  String reportAlreadySent(String noun) {
    String _temp0 = intl.Intl.selectLogic(noun, {
      'reel': 'هذا الريل',
      'story': 'هذه القصة',
      'comment': 'هذا التعليق',
      'other': 'هذا المحتوى',
    });
    return 'لقد أبلغت عن $_temp0 من قبل. نحن نراجع البلاغ.';
  }

  @override
  String reportTargetGone(String noun) {
    String _temp0 = intl.Intl.selectLogic(noun, {
      'reel': 'هذا الريل لم يعد متاحًا.',
      'story': 'هذه القصة لم تعد متاحة.',
      'comment': 'هذا التعليق لم يعد متاحًا.',
      'other': 'هذا المحتوى لم يعد متاحًا.',
    });
    return '$_temp0';
  }

  @override
  String reportTargetClosed(String noun) {
    String _temp0 = intl.Intl.selectLogic(noun, {
      'reel': 'هذا الريل',
      'story': 'هذه القصة',
      'comment': 'هذا التعليق',
      'other': 'هذا المحتوى',
    });
    return 'لم يعد من الممكن الإبلاغ عن $_temp0.';
  }

  @override
  String get serverDidNotConfirmRequestedHidden =>
      'لم يؤكد الخادم حالة الإخفاء المطلوبة';

  @override
  String get unableUpdatePostTryAgain =>
      'تعذر تحديث هذا المنشور. حاول مرة أخرى.';

  @override
  String get unableLoadAccountTryAgain => 'تعذر تحميل حسابك. حاول مرة أخرى.';

  @override
  String get postUnavailable => 'هذا المنشور غير متاح.';

  @override
  String get unableLoadPostsTryAgain => 'تعذر تحميل المنشورات. حاول مرة أخرى.';

  @override
  String get invalidHiddenPostResponse => 'رد إخفاء المنشور غير صالح';

  @override
  String get unableReadAccountTryAgain => 'تعذرت قراءة حسابك. حاول مرة أخرى.';

  @override
  String get unableLoadFollowingCountTryAgain =>
      'تعذر تحميل عدد من تتابعهم. حاول مرة أخرى.';

  @override
  String get unableReadProfilePostsTryAgain =>
      'تعذرت قراءة منشورات الملف الشخصي. حاول مرة أخرى.';

  @override
  String get serverReturnedInvalidAuthorPostsTry =>
      'أرسل الخادم منشورات غير صالحة لهذا المستخدم. حاول مرة أخرى.';

  @override
  String get unableLoadProfilePostsTryAgain =>
      'تعذر تحميل منشورات الملف الشخصي. حاول مرة أخرى.';

  @override
  String get serverDidNotConfirmBookmarkRefresh =>
      'لم يؤكد الخادم حفظ المنشور. حدّث الصفحة وحاول مرة أخرى.';

  @override
  String get unableUpdateBookmarkTryAgain => 'تعذر تحديث الحفظ. حاول مرة أخرى.';

  @override
  String get unableLoadSavedPostsTryAgain =>
      'تعذر تحميل المنشورات المحفوظة. حاول مرة أخرى.';

  @override
  String get unableDeletePostTryAgain => 'تعذر حذف المنشور. حاول مرة أخرى.';

  @override
  String get serverDidNotConfirmCommentingChange =>
      'لم يؤكد الخادم تغيير إعداد التعليقات. حدّث الصفحة وحاول مرة أخرى.';

  @override
  String get unableUpdateCommentingTryAgain =>
      'تعذر تحديث إعداد التعليقات. حاول مرة أخرى.';

  @override
  String get invalidFeedResponseFormat => 'تنسيق رد المنشورات غير صالح';

  @override
  String get unableReadFeedResponse => 'تعذرت قراءة رد المنشورات';

  @override
  String get spamOrScam => 'محتوى مزعج أو احتيالي';

  @override
  String get harassment => 'مضايقة';

  @override
  String get inappropriateContent => 'محتوى غير لائق';

  @override
  String get somethingElse => 'سبب آخر';

  @override
  String get unableConfirmReportRetry => 'تعذر تأكيد البلاغ. حاول مرة أخرى.';

  @override
  String get unableSendReportTryAgain => 'تعذر إرسال البلاغ. حاول مرة أخرى.';

  @override
  String get noInternetConnection => 'لا يوجد اتصال بالإنترنت';

  @override
  String get couldntLoadTryAgain => 'تعذر التحميل. حاول مرة أخرى.';

  @override
  String get storyPublishedSuccessfully => 'تم نشر القصة بنجاح';

  @override
  String get postHidden => 'تم إخفاء المنشور';

  @override
  String get commonUndo => 'تراجع';

  @override
  String get loadingPosts => 'جارٍ تحميل المنشورات';

  @override
  String get noPostsYet => 'لا توجد منشورات بعد';

  @override
  String get newPostsFromPeopleFollowWill =>
      'ستظهر هنا المنشورات الجديدة ممن تتابعهم.';

  @override
  String get commonLoadMore => 'تحميل المزيد';

  @override
  String get loadingMorePosts => 'جارٍ تحميل المزيد من المنشورات';

  @override
  String get postNoun => 'منشور';

  @override
  String get postOptions => 'خيارات المنشور';

  @override
  String get signInAgainViewPost => 'سجّل الدخول مرة أخرى لعرض هذا المنشور.';

  @override
  String get tabHome => 'الرئيسية';

  @override
  String get tabExplore => 'استكشاف';

  @override
  String get tabBuddies => 'رفقاء السفر';

  @override
  String get tabProfile => 'الحساب';

  @override
  String get dontFollowAnyoneYet => 'أنت لا تتابع أحدًا بعد.';

  @override
  String get followPeopleSeeTheirStoriesAdventures =>
      'تابع أشخاصًا لترى قصصهم ومغامراتهم وأحدث منشوراتهم هنا.';

  @override
  String get explorePeople => 'استكشاف الأشخاص';

  @override
  String get commonYou => 'أنت';

  @override
  String get moreStories => 'المزيد من القصص';

  @override
  String get unseenStoriesSuffix => '، قصص لم تُشاهد';

  @override
  String get viewerUnavailableSuffix => '، العرض غير متاح';

  @override
  String get forYou => 'لك';

  @override
  String get feedFollowing => 'المتابَعون';

  @override
  String get commonSearch => 'بحث';

  @override
  String get hello => 'مرحبًا';

  @override
  String get helloComma => 'مرحبًا، ';

  @override
  String get discoverConnectExplore => 'اكتشف. تواصل. استكشف.';

  @override
  String unreadMessages(Object count) {
    return 'الرسائل غير المقروءة: $count';
  }

  @override
  String unreadNotifications(Object badgeCount) {
    return 'الإشعارات غير المقروءة: $badgeCount';
  }

  @override
  String get deleteThisPost => 'حذف هذا المنشور؟';

  @override
  String get actionCantUndone => 'لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get commonDelete => 'حذف';

  @override
  String get linkCopied => 'تم نسخ الرابط';

  @override
  String get unableCopyLinkTryAgain => 'تعذر نسخ الرابط. حاول مرة أخرى.';

  @override
  String get commentingTurnedOff => 'تم إيقاف التعليقات';

  @override
  String get commentingTurnedOn => 'تم تشغيل التعليقات';

  @override
  String get postDeleted => 'تم حذف المنشور';

  @override
  String get turnOnCommenting => 'تشغيل التعليقات';

  @override
  String get turnOffCommenting => 'إيقاف التعليقات';

  @override
  String get copyLink => 'نسخ الرابط';

  @override
  String get deletePost => 'حذف المنشور';

  @override
  String get commonUnfollow => 'إلغاء المتابعة';

  @override
  String get notInterested => 'غير مهتم';

  @override
  String get hidePost => 'إخفاء المنشور';

  @override
  String get commonReport => 'إبلاغ';

  @override
  String get blockUser => 'حظر المستخدم';

  @override
  String get thanksWellReviewPost => 'شكرًا لك، سنراجع هذا المنشور';

  @override
  String get youveAlreadyReportedPostWereReviewing =>
      'لقد أبلغت عن هذا المنشور من قبل. نحن نراجعه.';

  @override
  String get postCanNoLongerReported =>
      'لم يعد من الممكن الإبلاغ عن هذا المنشور.';

  @override
  String get gotWellShowFewerPostsLike =>
      'تم. سنعرض لك منشورات أقل من هذا النوع.';

  @override
  String get whyReporting => 'لماذا تبلغ عن هذا؟';

  @override
  String get tellUsMoreOptional => 'أخبرنا بالمزيد (اختياري)';

  @override
  String get submitReport => 'إرسال البلاغ';

  @override
  String get suggestedForYouTitle => 'مقترح لك';

  @override
  String get suggestedForYou => 'مقترح لك';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get noSuggestionsRightNow => 'لا توجد اقتراحات الآن';

  @override
  String get morePeople => 'المزيد من الأشخاص';

  @override
  String get uploadingYourPost => 'جارٍ رفع منشورك';

  @override
  String get couldntPublishPost => 'تعذر نشر منشورك';

  @override
  String get postPublishedSuccessfully => 'تم نشر المنشور بنجاح';

  @override
  String photosLimitSentence(Object maxImages) {
    return 'يمكنك إضافة $maxImages صور كحد أقصى.';
  }

  @override
  String get somePhotosWereSkippedUseJpeg =>
      'تم تخطي بعض الصور. استخدم JPEG أو PNG أو GIF أو WebP بحجم أقل من 20 ميجابايت.';

  @override
  String get unableLoadProfile => 'تعذر تحميل ملفك الشخصي.';

  @override
  String get couldntUploadPost => 'تعذر رفع منشورك.';

  @override
  String photosLimit(Object maxImages) {
    return 'يمكنك إضافة $maxImages صور كحد أقصى';
  }

  @override
  String get unableReadPublishedPostRefreshFeed =>
      'تعذرت قراءة المنشور بعد نشره. حدّث صفحة المنشورات.';

  @override
  String get unablePublishPostTryAgain => 'تعذر نشر منشورك. حاول مرة أخرى.';

  @override
  String get writeSomethingOrAddPhotoBefore =>
      'اكتب شيئًا أو أضف صورة قبل النشر.';

  @override
  String postsMustCharactersOrFewer(Object maxContentLength) {
    return 'يجب ألا يزيد المنشور عن $maxContentLength حرف.';
  }

  @override
  String get photosHaveNotFinishedUploading => 'لم يكتمل رفع صورك بعد.';

  @override
  String get unableOpenCamera => 'تعذر فتح الكاميرا.';

  @override
  String get unableOpenPhotos => 'تعذر فتح صورك.';

  @override
  String get createPost => 'إنشاء منشور';

  @override
  String get closeComposer => 'إغلاق شاشة الإنشاء';

  @override
  String get publishPost => 'نشر';

  @override
  String get retryProfile => 'إعادة تحميل الملف الشخصي';

  @override
  String get whatsOnMind => 'بماذا تفكر؟';

  @override
  String get addPost => 'أضف إلى منشورك';

  @override
  String get addPhotos => 'إضافة صور';

  @override
  String get takeAPhoto => 'التقاط صورة';

  @override
  String get showKeyboard => 'إظهار لوحة المفاتيح';

  @override
  String get addEmoji => 'إضافة رمز تعبيري';

  @override
  String get removePhoto => 'إزالة الصورة';

  @override
  String get discardPost => 'تجاهل المنشور؟';

  @override
  String get postWontSaved => 'لن يتم حفظ منشورك.';

  @override
  String get commonDiscard => 'تجاهل';

  @override
  String get commentNoun => 'تعليق';

  @override
  String get commentDeleted => 'تم حذف هذا التعليق.';

  @override
  String get waitLikeUpdateFinish => 'انتظر حتى يكتمل تحديث الإعجاب.';

  @override
  String get cannotEditComment => 'لا يمكنك تعديل هذا التعليق.';

  @override
  String get cannotDeleteComment => 'لا يمكنك حذف هذا التعليق.';

  @override
  String get unableLoadCommentsTryAgain =>
      'تعذر تحميل التعليقات. حاول مرة أخرى.';

  @override
  String get invalidCommentResponse => 'رد التعليق غير صالح';

  @override
  String get enterAComment => 'اكتب تعليقًا.';

  @override
  String get commentsMust2000CharactersOrFewer =>
      'يجب ألا يزيد التعليق عن 2000 حرف.';

  @override
  String get commentsReturnedDifferentThread =>
      'التعليقات المستلمة تخص محادثة أخرى';

  @override
  String get commentReturnedDifferentResource =>
      'التعليق المستلم يخص محتوى آخر';

  @override
  String get commentReturnedDifferentThread =>
      'التعليق المستلم يخص محادثة أخرى';

  @override
  String get invalidCommentDeletionResponse => 'رد حذف التعليق غير صالح';

  @override
  String get serverDidNotReturnCommentCount => 'لم يُرسل الخادم عدد التعليقات';

  @override
  String get deleteComment => 'حذف التعليق؟';

  @override
  String get repliesMayAlsoAffectedDeletedReplies =>
      'قد تتأثر الردود أيضًا. تتم استعادة الردود المحذوفة كلٌّ على حدة.';

  @override
  String restore(Object commentNoun) {
    return 'استعادة: $commentNoun';
  }

  @override
  String get comments => 'تعليقات';

  @override
  String get replies => 'الردود';

  @override
  String countRefreshFailed(Object message) {
    return 'تعذر تحديث العدد: $message';
  }

  @override
  String get discardComment => 'تجاهل التعليق؟';

  @override
  String get commentWontPosted => 'لن يتم نشر تعليقك.';

  @override
  String get dismissError => 'إخفاء الخطأ';

  @override
  String get editingComment => 'تعديل التعليق';

  @override
  String replyingTo(Object value) {
    return 'رد على $value';
  }

  @override
  String get user => 'مستخدم';

  @override
  String get newCommentsUnavailable => 'التعليقات الجديدة غير متاحة.';

  @override
  String get editComment => 'تعديل التعليق';

  @override
  String get addAComment => 'أضف تعليقًا';

  @override
  String get addAReply => 'أضف ردًا';

  @override
  String get commonSend => 'إرسال';

  @override
  String get commonSave => 'حفظ';

  @override
  String get mediaComment => 'تعليق وسائط';

  @override
  String get noCommentsYet => 'لا توجد تعليقات بعد';

  @override
  String get noRepliesYet => 'لا توجد ردود بعد';

  @override
  String get loadMoreReplies => 'تحميل المزيد من الردود';

  @override
  String get commonReply => 'رد';

  @override
  String get hideReplies => 'إخفاء الردود';

  @override
  String get viewReplies => 'عرض الردود';

  @override
  String view(Object countLabel) {
    return 'عرض $countLabel';
  }

  @override
  String comment(Object value, Object countLabel) {
    return '$value بالتعليق، $countLabel';
  }

  @override
  String get unlike => 'إلغاء الإعجاب';

  @override
  String get commentOptions => 'خيارات التعليق';

  @override
  String get commonEdit => 'تعديل';

  @override
  String get likeStatusUnavailableRefresh =>
      'حالة الإعجاب غير متاحة. حدّث الصفحة.';

  @override
  String get unableUpdateLikeTryAgain => 'تعذر تحديث الإعجاب. حاول مرة أخرى.';

  @override
  String likeUpdated(Object message) {
    return 'تم تحديث الإعجاب. $message';
  }

  @override
  String get unableReadLikeResponseTryAgain =>
      'تعذرت قراءة رد الإعجاب. حاول مرة أخرى.';

  @override
  String get contentUnavailable => 'هذا المحتوى غير متاح.';

  @override
  String get unableReadLikesTryAgain => 'تعذرت قراءة الإعجابات. حاول مرة أخرى.';

  @override
  String get likedBy => 'أعجب به';

  @override
  String get noLikesYet => 'لا توجد إعجابات بعد';

  @override
  String get userOptions => 'خيارات المستخدم';

  @override
  String get signInViewSavedPosts => 'سجّل الدخول لعرض المنشورات المحفوظة.';

  @override
  String get signInSavePosts => 'سجّل الدخول لحفظ المنشورات.';

  @override
  String get bookmarkStatusUnavailableRefresh =>
      'حالة الحفظ غير متاحة. حدّث الصفحة.';

  @override
  String get serverDidNotConfirmBookmark => 'لم يؤكد الخادم حفظ المنشور.';

  @override
  String get unableReadSavedPostsTryAgain =>
      'تعذرت قراءة المنشورات المحفوظة. حاول مرة أخرى.';

  @override
  String get noSavedItemsYet => 'لا توجد عناصر محفوظة بعد';

  @override
  String get savePostsHotelsFindThemHere =>
      'احفظ المنشورات والفنادق لتجدها هنا.';

  @override
  String get savePostsFindThemHere => 'احفظ المنشورات لتجدها هنا.';

  @override
  String get loadSavedPosts => 'حمّل منشوراتك المحفوظة.';

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شخص',
      many: '$count شخصًا',
      few: '$count أشخاص',
      two: 'شخصين',
      one: 'شخص واحد',
    );
    return '$_temp0';
  }

  @override
  String sentToPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم الإرسال إلى $count شخص',
      many: 'تم الإرسال إلى $count شخصًا',
      few: 'تم الإرسال إلى $count أشخاص',
      two: 'تم الإرسال إلى شخصين',
      one: 'تم الإرسال إلى شخص واحد',
    );
    return '$_temp0';
  }

  @override
  String get unableReadPeopleTryAgain =>
      'تعذرت قراءة قائمة الأشخاص. حاول مرة أخرى.';

  @override
  String get unableLoadPeopleTryAgain => 'تعذر تحميل الأشخاص. حاول مرة أخرى.';

  @override
  String get postCannotShared => 'لا يمكن مشاركة هذا المنشور.';

  @override
  String mayNotHaveBeenSent(Object name) {
    return 'ربما لم يتم الإرسال إلى $name.';
  }

  @override
  String youCantMessage(Object name) {
    return 'لا يمكنك مراسلة $name.';
  }

  @override
  String cantSeePost(Object name) {
    return 'لا يستطيع $name رؤية هذا المنشور.';
  }

  @override
  String get unableSendTryAgain => 'تعذر الإرسال. حاول مرة أخرى.';

  @override
  String get postNoLongerAvailable => 'هذا المنشور لم يعد متاحًا.';

  @override
  String get postOnTravibe => 'منشور على Travibe.';

  @override
  String get onlyPublicPostsCanShared => 'يمكن مشاركة المنشورات العامة فقط.';

  @override
  String sentTo(Object name) {
    return 'تم الإرسال إلى $name';
  }

  @override
  String messageDidntSend(Object label, Object who) {
    return '$label. لم تصل رسالتك إلى $who.';
  }

  @override
  String get copyLinkTitle => 'نسخ الرابط';

  @override
  String get moreOptions2 => 'خيارات إضافية';

  @override
  String get unableOpenSharingOptionsTryAgain =>
      'تعذر فتح خيارات المشاركة. حاول مرة أخرى.';

  @override
  String get sendPost => 'إرسال المنشور';

  @override
  String get searchMustContain3100Characters =>
      'يجب أن يكون البحث من 3 إلى 100 حرف.';

  @override
  String get loadingPeople => 'جارٍ تحميل الأشخاص';

  @override
  String get noSuggestedPeopleYet => 'لا يوجد أشخاص مقترحون بعد.';

  @override
  String get noPeopleFound => 'لم يتم العثور على أشخاص.';

  @override
  String get commonLoading2 => 'جارٍ التحميل…';

  @override
  String get retryPeople => 'إعادة تحميل الأشخاص';

  @override
  String get writeMessage => 'اكتب رسالة';

  @override
  String get commonSending => 'جارٍ الإرسال…';

  @override
  String get openingShareAction => 'جارٍ فتح المشاركة';

  @override
  String unableSearch(Object people) {
    return 'تعذر البحث. حاول مرة أخرى.';
  }

  @override
  String get unableReadUserSearchResponseRetry =>
      'تعذرت قراءة رد البحث عن المستخدمين. حاول مرة أخرى.';

  @override
  String get unableSearchPeopleTryAgain =>
      'تعذر البحث عن أشخاص. حاول مرة أخرى.';

  @override
  String get unableReadPostSearchResponseRetry =>
      'تعذرت قراءة رد البحث عن المنشورات. حاول مرة أخرى.';

  @override
  String get unableSearchPostsTryAgain =>
      'تعذر البحث عن منشورات. حاول مرة أخرى.';

  @override
  String get unableReadUserSearchListResponse =>
      'تعذرت قراءة رد قائمة المستخدمين. حاول مرة أخرى.';

  @override
  String get typeAtLeast3CharactersSearch => 'اكتب 3 أحرف على الأقل للبحث';

  @override
  String get useNoMoreThan100Characters => 'استخدم 100 حرف كحد أقصى';

  @override
  String noPeopleFound2(Object searchTerm) {
    return 'لم يتم العثور على أشخاص لـ«$searchTerm»';
  }

  @override
  String get searchTravelersPosts => 'ابحث عن مسافرين ومنشورات..';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get noPostsFound => 'لم يتم العثور على منشورات';

  @override
  String get postsTab => 'المنشورات';

  @override
  String get peopleTab => 'الأشخاص';

  @override
  String get unblockUserBeforeChangingFollowStatus =>
      'ألغِ حظر هذا المستخدم قبل تغيير حالة المتابعة.';

  @override
  String get followReturnedDifferentUser => 'رد المتابعة يخص مستخدمًا آخر';

  @override
  String get userUnavailable => 'هذا المستخدم غير متاح.';

  @override
  String get unableUpdateFollowStatusTryAgain =>
      'تعذر تحديث حالة المتابعة. حاول مرة أخرى.';

  @override
  String get cantFollowAccount => 'لا يمكنك متابعة هذا الحساب.';

  @override
  String get alreadyFollowOrRequestedAccount =>
      'أنت تتابع هذا الحساب أو طلبت متابعته بالفعل.';

  @override
  String get followRequestAlreadyHandled =>
      'تم التعامل مع طلب المتابعة هذا من قبل.';

  @override
  String get requestAlreadyHandled => 'تم التعامل مع هذا الطلب من قبل.';

  @override
  String get invalidFollowStatusResponse => 'رد حالة المتابعة غير صالح';

  @override
  String get invalidFollowResponse => 'رد المتابعة غير صالح';

  @override
  String get serverDidNotConfirmFollowerRemoval =>
      'لم يؤكد الخادم إزالة المتابع. حدّث الصفحة.';

  @override
  String get followStatusReturnedDifferentUser =>
      'حالة المتابعة تخص مستخدمًا آخر';

  @override
  String get invalidUserListResponse => 'رد قائمة المستخدمين غير صالح';

  @override
  String get removeFollower => 'إزالة المتابع؟';

  @override
  String removeFromFollowers(Object name) {
    return 'إزالة $name من متابعيك؟';
  }

  @override
  String get commonRemove => 'إزالة';

  @override
  String get suggestedPeople => 'أشخاص مقترحون';

  @override
  String get followersTitle => 'المتابعون';

  @override
  String get followingTitle => 'يتابع';

  @override
  String get refreshingPeople => 'جارٍ تحديث القائمة';

  @override
  String get noFollowersYet => 'لا يوجد متابعون بعد';

  @override
  String get notFollowingAnyoneYet => 'لا يتابع أحدًا بعد';

  @override
  String get noPeopleYet => 'لا يوجد أشخاص بعد';

  @override
  String get travelCommunityJustGettingStarted => 'مجتمع سفرك ما زال في بدايته';

  @override
  String get discoverTravelersStartBuildingTravelCommunity =>
      'اكتشف المسافرين وابدأ في بناء مجتمع سفرك';

  @override
  String get discoverTravelersInBuddies => 'اكتشف المسافرين في رفقاء السفر.';

  @override
  String get cancelFollowRequest => 'إلغاء طلب المتابعة؟';

  @override
  String get canRequestFollowAccountAgainLater =>
      'يمكنك طلب متابعة هذا الحساب مرة أخرى لاحقًا.';

  @override
  String get cancelFollowRequest2 => 'إلغاء الطلب';

  @override
  String get keepRequest => 'الإبقاء عليه';

  @override
  String unfollow(Object name) {
    return 'إلغاء متابعة $name؟';
  }

  @override
  String get theirPostsWillNoLongerAppear =>
      'لن تظهر منشوراته بعد الآن في صفحة المتابَعين.';

  @override
  String get updatingFollowStatus => 'جارٍ تحديث حالة المتابعة';

  @override
  String get commonUnblock => 'إلغاء الحظر';

  @override
  String get commonBlock => 'حظر';

  @override
  String get removeFollower2 => 'إزالة المتابع';

  @override
  String get followsYou => 'يتابعك';

  @override
  String get invalidFollowRequestsResponse => 'رد طلبات المتابعة غير صالح';

  @override
  String get invalidFollowRequestResponse => 'رد طلب المتابعة غير صالح';

  @override
  String get followRequests => 'طلبات المتابعة';

  @override
  String get noFollowRequests => 'لا توجد طلبات متابعة';

  @override
  String get commonDecline => 'رفض';

  @override
  String get blockUserTitle => 'حظر المستخدم؟';

  @override
  String get unblockUserTitle => 'إلغاء حظر المستخدم؟';

  @override
  String get thisUser => 'هذا المستخدم';

  @override
  String get waitUsersFollowRequestFinish =>
      'انتظر حتى يكتمل طلب متابعة هذا المستخدم.';

  @override
  String get serverDidNotConfirmRequestedBlock =>
      'لم يؤكد الخادم حالة الحظر المطلوبة';

  @override
  String get unableUpdateBlockStatusTryAgain =>
      'تعذر تحديث حالة الحظر. حاول مرة أخرى.';

  @override
  String get invalidBlockResponse => 'رد الحظر غير صالح';

  @override
  String get invalidBlockStatusResponse => 'رد حالة الحظر غير صالح';

  @override
  String get invalidBlockedUserList => 'قائمة المستخدمين المحظورين غير صالحة';

  @override
  String blockExistingFollowsWillRemain(Object thisUser) {
    return 'حظر $thisUser؟ ستبقى المتابعات الحالية كما هي.';
  }

  @override
  String unblockExistingFollowRelationshipsWillRemain(Object thisUser) {
    return 'إلغاء حظر $thisUser؟ ستبقى المتابعات الحالية كما هي.';
  }

  @override
  String get buddiesHeadlineAccent => 'مغامرتك القادمة';

  @override
  String get signInAllowLocation => 'سجّل الدخول للسماح باستخدام الموقع.';

  @override
  String get unableSaveCurrentCityTryAgain =>
      'تعذر حفظ مدينتك الحالية. حاول مرة أخرى.';

  @override
  String get chooseCurrentCityFirst => 'اختر مدينتك الحالية أولًا.';

  @override
  String get citySavedRetryTurningOnBuddies =>
      'تم حفظ مدينتك. حاول تشغيل رفقاء السفر مرة أخرى.';

  @override
  String get unableTurnOnBuddiesTryAgain =>
      'تعذر تشغيل رفقاء السفر. حاول مرة أخرى.';

  @override
  String get signInDiscoverTravelers => 'سجّل الدخول لاكتشاف المسافرين.';

  @override
  String get unableLoadTravelersTryAgain =>
      'تعذر تحميل المسافرين. حاول مرة أخرى.';

  @override
  String get paginationDidNotAdvancePullDown =>
      'تعذر تحميل الصفحة التالية. اسحب لأسفل للتحديث.';

  @override
  String get recentDestinationCouldNotSaved => 'تعذر حفظ الوجهة الأخيرة.';

  @override
  String get signInSearchTravelers => 'سجّل الدخول للبحث عن مسافرين.';

  @override
  String get unableSearchTravelersTryAgain =>
      'تعذر البحث عن مسافرين. حاول مرة أخرى.';

  @override
  String get inYourCity => 'في مدينتك';

  @override
  String get withSameInterests => 'بنفس اهتماماتك';

  @override
  String get unableReadRecentSearches => 'تعذرت قراءة عمليات البحث الأخيرة.';

  @override
  String get unableReadTravelerDiscoveryTryAgain =>
      'تعذرت قراءة قائمة اكتشاف المسافرين. حاول مرة أخرى.';

  @override
  String get serverReturnedInvalidSearchPageLink =>
      'أرسل الخادم رابط صفحة بحث غير صالح.';

  @override
  String get serverReturnedInvalidPaginationLink =>
      'أرسل الخادم رابط صفحة غير صالح.';

  @override
  String get serverReturnedUnsafePaginationLink =>
      'أرسل الخادم رابط صفحة غير آمن.';

  @override
  String get unableReadTravelerSearchTryAgain =>
      'تعذرت قراءة نتائج البحث عن المسافرين. حاول مرة أخرى.';

  @override
  String get unableReadTravelerListTryAgain =>
      'تعذرت قراءة قائمة المسافرين. حاول مرة أخرى.';

  @override
  String get use1120Characters => 'استخدم من 1 إلى 120 حرفًا.';

  @override
  String unableLoadFilterOptions(Object path) {
    return 'تعذر تحميل الخيارات.';
  }

  @override
  String retryNamed(Object title) {
    return 'إعادة تحميل $title';
  }

  @override
  String get optionsAreUnavailable => 'الخيارات غير متاحة.';

  @override
  String selectedNamed(Object slug) {
    return 'المختار: $slug';
  }

  @override
  String previouslyAppliedSelectionNotInAvailable(Object title) {
    return 'اختيار مطبّق سابقًا، غير موجود ضمن خيارات $title المتاحة';
  }

  @override
  String get filters => 'عوامل التصفية';

  @override
  String get sessionChangedReopenFilters =>
      'تغيّرت جلستك. أعد فتح عوامل التصفية.';

  @override
  String get gender => 'الجنس';

  @override
  String get genderMale => 'ذكر';

  @override
  String get genderFemale => 'أنثى';

  @override
  String get selectNationality => 'اختر الجنسية';

  @override
  String get languages => 'اللغات';

  @override
  String get reset => 'إعادة ضبط';

  @override
  String get apply => 'تطبيق';

  @override
  String get noCurrentCityAvailable => 'لا توجد مدينة حالية متاحة.';

  @override
  String get noTravelersFound => 'لم يتم العثور على مسافرين.';

  @override
  String get buddiesHeadline => 'ابحث عن رفقاء سفر من أجل ';

  @override
  String get travelerDiscoveryNotAvailableYet =>
      'اكتشاف المسافرين غير متاح بعد.';

  @override
  String get noTravelersFoundYet => 'لم يتم العثور على مسافرين بعد.';

  @override
  String get destinationSearchUnavailableUntilApiIntegration =>
      'البحث عن الوجهات غير متاح حاليًا';

  @override
  String get chooseDestination => 'اختر الوجهة';

  @override
  String get searchByDestination => 'ابحث بالوجهة';

  @override
  String get typeAtLeast2CharactersChoose =>
      'اكتب حرفين على الأقل واختر مدينة.';

  @override
  String get noBuddiesFoundInCityYet => 'لا يوجد رفقاء سفر في هذه المدينة بعد.';

  @override
  String get resultsAvailableButRecentDestinationCould =>
      'النتائج متاحة، لكن تعذر حفظ الوجهة الأخيرة.';

  @override
  String get completeYourProfile => 'أكمل ملفك الشخصي';

  @override
  String get addMoreDetailsSoPeopleCan =>
      'أضف مزيدًا من التفاصيل ليتعرف الناس عليك أكثر.';

  @override
  String get completeProfileAction => 'إكمال الملف الشخصي';

  @override
  String filtersActive(Object count) {
    return 'عوامل التصفية، $count مفعّلة';
  }

  @override
  String get loadingBuddies => 'جارٍ تحميل رفقاء السفر';

  @override
  String get seeAllNavigationPendingDesignVerification => 'عرض كل المسافرين';

  @override
  String get seeAllTravelers => 'عرض كل المسافرين';

  @override
  String get loadingTravelers => 'جارٍ تحميل المسافرين';

  @override
  String get meetPeopleInCity => 'تعرّف على أشخاص في مدينتك';

  @override
  String get turnOnVisibilityShareCurrentCity =>
      'شغّل الظهور لمشاركة مدينتك الحالية والسماح للآخرين باكتشافك.';

  @override
  String get turnOnVisibility => 'تشغيل الظهور';

  @override
  String get canTurnOffFromSettings => 'يمكنك إيقاف هذا من الإعدادات.';

  @override
  String get youreNowVisibleInBuddies => 'أنت ظاهر الآن في رفقاء السفر.';

  @override
  String get shareCurrentCitySoTravelersIn =>
      'شارك مدينتك الحالية ليتمكن المسافرون فيها من اكتشافك.';

  @override
  String get showMeInBuddies => 'أظهرني في رفقاء السفر';

  @override
  String youllAppearTravelersIn(Object city) {
    return 'ستظهر للمسافرين في $city.';
  }

  @override
  String get turnOnAction => 'تشغيل';

  @override
  String get chooseCity => 'اختيار المدينة';

  @override
  String get changeCity => 'تغيير المدينة';

  @override
  String get wellShowCityNotExactLocation =>
      'سنعرض مدينتك، وليس موقعك بالتحديد.';

  @override
  String get statPost => 'منشور';

  @override
  String get statPosts => 'منشورات';

  @override
  String get statFollower => 'متابع';

  @override
  String get statFollowers => 'متابعون';

  @override
  String genderValue(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'male': 'ذكر',
      'Male': 'ذكر',
      'female': 'أنثى',
      'Female': 'أنثى',
      'other': 'آخر',
    });
    return '$_temp0';
  }

  @override
  String get confirmPermanentAccountDeletionBeforeContinuing =>
      'أكّد حذف الحساب نهائيًا قبل المتابعة.';

  @override
  String get signInBeforeDeletingAccount => 'سجّل الدخول قبل حذف حسابك.';

  @override
  String get unableUpdatePasswordRetry =>
      'تعذر تحديث كلمة المرور. حاول مرة أخرى.';

  @override
  String get currencyHasNotBeenConfirmedAs => 'لم يتم تأكيد دعم هذه العملة.';

  @override
  String get serverReturnedDifferentAccountReopenSettings =>
      'أرسل الخادم حسابًا مختلفًا. أعد فتح الإعدادات.';

  @override
  String get accountChangedReopenProfile => 'تغيّر حسابك. أعد فتح ملفك الشخصي.';

  @override
  String get unableUpdateSettingsTryAgain =>
      'تعذر تحديث الإعدادات. حاول مرة أخرى.';

  @override
  String get chooseValidImageFromGallery => 'اختر صورة صالحة من المعرض.';

  @override
  String get openOwnProfileBeforeEditing => 'افتح ملفك الشخصي قبل التعديل.';

  @override
  String get profileChangesWereSavedButReloading =>
      'تم حفظ تغييرات ملفك الشخصي، لكن تعذرت إعادة تحميله. أعد المحاولة لمتابعة حفظ مدينتك الحالية.';

  @override
  String get unableSaveProfileTryAgain =>
      'تعذر حفظ ملفك الشخصي. حاول مرة أخرى.';

  @override
  String get sessionChangedReopenSettingsContinue =>
      'تغيّرت جلستك. أعد فتح الإعدادات للمتابعة.';

  @override
  String get unableSendCodeRetry => 'تعذر إرسال الرمز. حاول مرة أخرى.';

  @override
  String get reopenEmailAddressRequestNewCode =>
      'أعد فتح صفحة البريد الإلكتروني لطلب رمز جديد.';

  @override
  String get reopenEmailAddressContinue =>
      'أعد فتح صفحة البريد الإلكتروني للمتابعة.';

  @override
  String get sessionChangedReopenSettings => 'تغيّرت جلستك. أعد فتح الإعدادات.';

  @override
  String get unableLoadProfileTryAgain =>
      'تعذر تحميل هذا الملف الشخصي. حاول مرة أخرى.';

  @override
  String get sessionChangedReopenProfile =>
      'تغيّرت جلستك. أعد فتح ملفك الشخصي.';

  @override
  String get reloadOwnProfileBeforeSavingIts =>
      'أعد تحميل ملفك الشخصي قبل حفظ مدينته الحالية.';

  @override
  String get serverReturnedDifferentAccountReopenEdit =>
      'أرسل الخادم حسابًا مختلفًا. أعد فتح تعديل الملف.';

  @override
  String get profileChangedReopenEditProfile =>
      'تغيّر ملفك الشخصي. أعد فتح تعديل الملف.';

  @override
  String get profileUnavailable => 'هذا الملف الشخصي غير متاح.';

  @override
  String get sessionChangedReopenProfile2 =>
      'تغيّرت جلستك. أعد فتح هذا الملف الشخصي.';

  @override
  String get unableSendReportRetry => 'تعذر إرسال بلاغك. حاول مرة أخرى.';

  @override
  String get unableReadProfileResponseTryAgain =>
      'تعذرت قراءة رد الملف الشخصي. حاول مرة أخرى.';

  @override
  String get unableReadSavedCurrentLocationReload =>
      'تعذرت قراءة الموقع الحالي المحفوظ. أعد تحميل ملفك الشخصي.';

  @override
  String get chooseValidReportReason => 'اختر سببًا صالحًا للبلاغ.';

  @override
  String get serverReturnedDifferentProfileTryAgain =>
      'أرسل الخادم ملفًا شخصيًا مختلفًا. حاول مرة أخرى.';

  @override
  String get enterFullName1255Characters =>
      'أدخل اسمًا كاملًا من 1 إلى 255 حرفًا.';

  @override
  String get use330LettersNumbersUnderscores =>
      'استخدم من 3 إلى 30 حرفًا إنجليزيًا أو رقمًا أو شرطة سفلية أو نقطة.';

  @override
  String get bioMustAtMost180Characters =>
      'يجب ألا تزيد السيرة الذاتية عن 180 حرفًا.';

  @override
  String get selectValidTwoLetterCountryCode =>
      'اختر رمز دولة صالحًا من حرفين.';

  @override
  String get invalidAvatarMediaId => 'معرّف صورة الملف الشخصي غير صالح.';

  @override
  String select1DistinctOptionsOrExplicitly(Object max) {
    return 'اختر من 1 إلى $max خيارات مختلفة، أو امسح الاختيار.';
  }

  @override
  String get unsupportedProfileField => 'حقل غير مدعوم في الملف الشخصي.';

  @override
  String get unableReadConfirmedSettingsRefreshTry =>
      'تعذرت قراءة الإعدادات المؤكدة. حدّث الصفحة وحاول مرة أخرى.';

  @override
  String get chooseSettingUpdate => 'اختر إعدادًا لتحديثه.';

  @override
  String get invalidSettingsUpdate => 'تحديث الإعدادات غير صالح.';

  @override
  String get blockedAccounts => 'الحسابات المحظورة';

  @override
  String get noBlockedAccounts => 'لا توجد حسابات محظورة';

  @override
  String get passwordUpdated2 => 'تم تحديث كلمة المرور';

  @override
  String get currentPasswordFieldTitle => 'كلمة المرور الحالية';

  @override
  String get enterCurrentPassword2 => 'أدخل كلمة المرور الحالية';

  @override
  String get enterCurrentPassword3 => 'أدخل كلمة المرور الحالية';

  @override
  String get enterNewPassword2 => 'أدخل كلمة المرور الجديدة';

  @override
  String get confirmNewPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get renterNewPassword => 'أعد إدخال كلمة المرور الجديدة';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get updatePassword => 'تحديث كلمة المرور';

  @override
  String get currency => 'العملة';

  @override
  String get searchForCurrency => 'ابحث عن عملة';

  @override
  String get currencyNone => 'بدون';

  @override
  String get deleteYourAccount => 'حذف حسابك؟';

  @override
  String get actionCannotUndoneTravibeAccountWill =>
      'لا يمكن التراجع عن هذا الإجراء. سيتم حذف حسابك على Travibe نهائيًا.';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteMyAccount => 'حذف حسابي';

  @override
  String get deletingAccount => 'جارٍ حذف الحساب';

  @override
  String get accountProfilePostsMessagesRelatedData =>
      'سيتم حذف حسابك وملفك الشخصي ومنشوراتك ورسائلك والبيانات المرتبطة بها بشكل دائم.';

  @override
  String get currentPasswordTitle => 'كلمة المرور الحالية';

  @override
  String get problem => 'المشكلة';

  @override
  String get whyWantDeleteAccount => 'لماذا تريد حذف هذا الحساب؟';

  @override
  String get sessionChangedReopenSettingsBeforeContinuing =>
      'تغيّرت جلستك. أعد فتح الإعدادات قبل المتابعة.';

  @override
  String get unableLoadOptionsTapEditRetry =>
      'تعذر تحميل الخيارات. اضغط على تعديل للمحاولة مرة أخرى.';

  @override
  String get clearProfileDetails => 'مسح بيانات الملف الشخصي؟';

  @override
  String get clearingUsernameOrRequiredSelectionsMay =>
      'قد يؤدي مسح اسم المستخدم أو الاختيارات المطلوبة إلى جعل ملفك الشخصي غير مكتمل.';

  @override
  String get clearAndSave => 'مسح وحفظ';

  @override
  String get removeYourCity => 'إزالة مدينتك؟';

  @override
  String get youllHiddenFromBuddiesUntilAdd =>
      'لن تظهر في رفقاء السفر حتى تضيف مدينة.';

  @override
  String get removeCity => 'إزالة المدينة';

  @override
  String get unableHideFromBuddiesTryAgain =>
      'تعذر إخفاؤك من رفقاء السفر. حاول مرة أخرى.';

  @override
  String get editProfile => 'تعديل الملف';

  @override
  String get sessionChangedReopenEditProfile =>
      'تغيّرت جلستك. أعد فتح تعديل الملف.';

  @override
  String get selectYourNationality => 'اختر جنسيتك';

  @override
  String get notSpecified => 'غير محدد';

  @override
  String get genderOther => 'آخر';

  @override
  String get changeProfilePhoto => 'تغيير صورة الملف الشخصي';

  @override
  String get enterYourFullNameHint => 'أدخل اسمك الكامل';

  @override
  String get enterYourUsernameHint => 'أدخل اسم المستخدم';

  @override
  String get commonClear => 'مسح';

  @override
  String get chooseCurrentCity => 'اختيار المدينة الحالية';

  @override
  String get bio => 'السيرة الذاتية';

  @override
  String get savingProfile => 'جارٍ حفظ الملف الشخصي';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get verifyNewEmail => 'تأكيد بريدك الإلكتروني الجديد';

  @override
  String get emailAddressUpdated => 'تم تحديث عنوان بريدك الإلكتروني';

  @override
  String get emailAddress => 'عنوان البريد الإلكتروني';

  @override
  String get verifyNewEmail2 => 'تأكيد البريد الجديد';

  @override
  String get currentEmailAddress => 'عنوان البريد الإلكتروني الحالي';

  @override
  String get changeEmailAddress => 'تغيير عنوان البريد الإلكتروني';

  @override
  String get newEmail => 'البريد الإلكتروني الجديد';

  @override
  String get enterNewEmail => 'أدخل بريدك الإلكتروني الجديد';

  @override
  String get alreadyEmailAddress => 'هذا هو عنوان بريدك الإلكتروني الحالي';

  @override
  String get wellSendOtpNewEmailAddress =>
      'سنرسل رمز تحقق إلى بريدك الإلكتروني الجديد';

  @override
  String get verified => 'تم التحقق';

  @override
  String get notVerified => 'لم يتم التحقق';

  @override
  String get confirmYourPassword => 'تأكيد كلمة المرور';

  @override
  String enterCurrentPasswordSendCode(Object email) {
    return 'أدخل كلمة المرور الحالية لإرسال رمز إلى $email.';
  }

  @override
  String get sendCodeAction => 'إرسال الرمز';

  @override
  String get sendingCode => 'جارٍ إرسال الرمز';

  @override
  String get viewMyStory => 'عرض قصتي';

  @override
  String get myProfilePicture => 'صورة ملفي الشخصي';

  @override
  String get unableShareProfileTryAgain =>
      'تعذرت مشاركة ملفك الشخصي. حاول مرة أخرى.';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get refreshingProfile => 'جارٍ تحديث الملف الشخصي';

  @override
  String get savedHotelsNotLoadedYet => 'لم يتم تحميل الفنادق المحفوظة بعد.';

  @override
  String get location => 'الموقع';

  @override
  String get noProfileDetailsDisplay => 'لا توجد تفاصيل لعرضها في الملف الشخصي';

  @override
  String get somePhotosWereSkippedUseJpeg2 =>
      'تم تخطي بعض الصور. استخدم JPEG أو PNG أو GIF أو WebP بحجم 20 ميجابايت كحد أقصى.';

  @override
  String canAddUpScreenshots(Object maxScreenshots) {
    return 'يمكنك إضافة $maxScreenshots لقطات شاشة كحد أقصى.';
  }

  @override
  String get thanksWeReceivedReport => 'شكرًا لك، تلقينا بلاغك';

  @override
  String get reportAProblem => 'الإبلاغ عن مشكلة';

  @override
  String get sendingReport => 'جارٍ إرسال البلاغ';

  @override
  String get describeYourProblem => 'صف مشكلتك';

  @override
  String get addScreenshotLead => 'إضافة لقطة شاشة ';

  @override
  String get addScreenshot => 'إضافة لقطة شاشة';

  @override
  String get removeScreenshot => 'إزالة لقطة الشاشة';

  @override
  String get loadingSettings => 'جارٍ تحميل الإعدادات';

  @override
  String get serverSettingsUnavailable => 'الإعدادات غير متاحة من الخادم.';

  @override
  String get retrySettings => 'إعادة تحميل الإعدادات';

  @override
  String get account => 'الحساب';

  @override
  String get privacy => 'الخصوصية';

  @override
  String get activeStatus => 'حالة النشاط';

  @override
  String get showMeInBuddiesSetting => 'أظهرني في رفقاء السفر';

  @override
  String get showCurrentCity => 'عرض مدينتك الحالية.';

  @override
  String get privateAccount => 'حساب خاص';

  @override
  String get appPreferences => 'تفضيلات التطبيق';

  @override
  String get commonSaving => 'جارٍ الحفظ…';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get pushNotifications => 'الإشعارات الفورية';

  @override
  String get receiveNotificationsOnPhone => 'استلم الإشعارات على هاتفك';

  @override
  String get helpLegal => 'المساعدة والقانونية';

  @override
  String get logOutTitle => 'تسجيل الخروج';

  @override
  String get switchToPublic => 'التحويل إلى حساب عام؟';

  @override
  String get allPendingFollowRequestsWillAccepted =>
      'سيتم قبول كل طلبات المتابعة المعلقة.';

  @override
  String get switchToPublic2 => 'التحويل إلى عام';

  @override
  String get settingsAndPrivacy => 'الإعدادات والخصوصية';

  @override
  String get storyStyle => 'شكل القصة';

  @override
  String get savingSetting => 'جارٍ حفظ الإعداد';

  @override
  String get commonUnavailable => 'غير متاح';

  @override
  String get discardChanges => 'تجاهل التغييرات؟';

  @override
  String get haveUnsavedChangesSureWantLeave =>
      'لديك تغييرات غير محفوظة. هل تريد المغادرة؟';

  @override
  String get requestedFollow => 'طلب متابعتك.';

  @override
  String get logOut => 'تسجيل الخروج؟';

  @override
  String get sureWantLogOutTravibe => 'هل تريد تسجيل الخروج من Travibe؟';

  @override
  String get loggingOut => 'جارٍ تسجيل الخروج';

  @override
  String get sessionChangedCloseDialogReopenSettings =>
      'تغيّرت جلستك. أغلق هذه النافذة وأعد فتح الإعدادات.';

  @override
  String get unblockUser => 'إلغاء حظر المستخدم';

  @override
  String get shareProfile => 'مشاركة الملف الشخصي';

  @override
  String get copyProfileLink => 'نسخ رابط الملف الشخصي';

  @override
  String get reportUser => 'الإبلاغ عن المستخدم';

  @override
  String get profileOptions => 'خيارات الملف الشخصي';

  @override
  String get unableCompleteActionRetry =>
      'تعذر إكمال هذا الإجراء. حاول مرة أخرى.';

  @override
  String willNoLongerFollow(Object displayName) {
    return 'لن يتابعك $displayName بعد الآن.';
  }

  @override
  String get reportSubmitted => 'تم إرسال البلاغ.';

  @override
  String get opening => 'جارٍ الفتح…';

  @override
  String get messageAction => 'مراسلة';

  @override
  String get accountPrivate => 'هذا الحساب خاص';

  @override
  String get followAccountSeeTheirPosts => 'تابع هذا الحساب لترى منشوراته';

  @override
  String get shareProfileButton => 'مشاركة الملف';

  @override
  String get profilePictureOptions => 'خيارات صورة الملف الشخصي';

  @override
  String get addStory => 'إضافة قصة';

  @override
  String get uploadingYourPicture => 'جارٍ رفع صورتك';

  @override
  String get couldntUploadPicture => 'تعذر رفع صورتك';

  @override
  String get pictureUpdatedSuccessfully => 'تم تحديث الصورة بنجاح';

  @override
  String get profileUpdated => 'تم تحديث الملف الشخصي';

  @override
  String get travelerHasntSharedAnyPostsYet =>
      'لم يشارك هذا المسافر أي منشورات بعد.';

  @override
  String get postHiddenFromFeedsRemainsVisible =>
      'تم إخفاء المنشور من صفحات المنشورات، وسيبقى ظاهرًا في هذا الملف الشخصي.';

  @override
  String get about => 'حول';

  @override
  String get savedTab => 'المحفوظات';

  @override
  String get myProfile => 'ملفي الشخصي';

  @override
  String get commonSettings => 'الإعدادات';

  @override
  String notificationText(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'post_liked': 'أعجب بمنشورك',
      'story_liked': 'أعجب بقصتك',
      'comment_liked': 'أعجب بتعليقك',
      'post_commented': 'علّق على منشورك',
      'comment_replied': 'رد على تعليقك',
      'user_followed': 'تابعك',
      'follow_requested': 'طلب متابعتك',
      'follow_request_accepted': 'قبل طلب متابعتك',
      'message_received': 'أرسل إليك رسالة',
      'user_mentioned': 'أشار إليك',
      'story_reshared': 'أعاد نشر قصتك',
      'reel_published': 'تم نشر الريل',
      'reel_failed': 'تعذر نشر الريل',
      'other': 'إشعار جديد',
    });
    return '$_temp0';
  }

  @override
  String notificationTextOthers(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'post_liked': 'أعجبوا بمنشورك',
      'story_liked': 'أعجبوا بقصتك',
      'comment_liked': 'أعجبوا بتعليقك',
      'post_commented': 'علّقوا على منشورك',
      'comment_replied': 'ردوا على تعليقك',
      'user_followed': 'تابعوك',
      'follow_requested': 'طلبوا متابعتك',
      'follow_request_accepted': 'قبلوا طلب متابعتك',
      'message_received': 'أرسلوا إليك رسائل',
      'user_mentioned': 'أشاروا إليك',
      'story_reshared': 'أعادوا نشر قصتك',
      'reel_published': 'تم نشر الريل',
      'reel_failed': 'تعذر نشر الريل',
      'other': 'إشعار جديد',
    });
    return '$_temp0';
  }

  @override
  String notificationWithOthers(int count, String text) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'و$count آخرون $text',
      many: 'و$count آخرون $text',
      few: 'و$count آخرون $text',
      two: 'وشخصان آخران $text',
      one: 'وشخص آخر $text',
    );
    return '$_temp0';
  }

  @override
  String notificationExcerpt(String type, String excerpt) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'post_commented': 'علّق',
      'comment_replied': 'رد على تعليقك',
      'other': 'أشار إليك',
    });
    return '$_temp0: $excerpt';
  }

  @override
  String get notificationStoryMention => 'أشار إليك في قصة.';

  @override
  String get notificationStoryReply => 'رد على قصتك';

  @override
  String get notificationMessageRequest => 'أرسل إليك طلب مراسلة';

  @override
  String mutualFollowers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count متابع مشترك',
      many: '$count متابعًا مشتركًا',
      few: '$count متابعين مشتركين',
      two: 'متابعان مشتركان',
      one: 'متابع مشترك واحد',
    );
    return '$_temp0';
  }

  @override
  String get unableLoadNotificationCount => 'تعذر تحميل عدد الإشعارات.';

  @override
  String get unableMarkNotificationsAsReadRetry =>
      'تعذر تعليم الإشعارات كمقروءة. حاول مرة أخرى.';

  @override
  String get unsupportedNotificationDevice => 'جهاز الإشعارات غير مدعوم.';

  @override
  String get unableConfirmDeviceRegistrationRetry =>
      'تعذر تأكيد تسجيل الجهاز. حاول مرة أخرى.';

  @override
  String get invalidDeviceRecord => 'بيانات الجهاز غير صالحة.';

  @override
  String get unableConfirmDeviceRemovalRetry =>
      'تعذر تأكيد إزالة الجهاز. حاول مرة أخرى.';

  @override
  String get signInAgainSynchronizeNotifications =>
      'سجّل الدخول مرة أخرى لمزامنة الإشعارات.';

  @override
  String get verifyEmailAccountAccessEnableNotifications =>
      'أكّد بريدك الإلكتروني وصلاحية حسابك لتفعيل الإشعارات.';

  @override
  String get unableReadNotificationCountRetry =>
      'تعذرت قراءة عدد الإشعارات. حاول مرة أخرى.';

  @override
  String get notification => 'إشعار';

  @override
  String get accountSessionChanged2 => 'تغيّرت جلسة الحساب.';

  @override
  String get storyHasExpired => 'انتهت صلاحية هذه القصة.';

  @override
  String get commentUnavailable => 'هذا التعليق غير متاح.';

  @override
  String get conversationDetailsUnavailable => 'تفاصيل المحادثة غير متاحة.';

  @override
  String get conversationUnavailable => 'هذه المحادثة غير متاحة.';

  @override
  String get serverDidNotConfirmNotificationRead =>
      'لم يؤكد الخادم حالة قراءة الإشعارات. حاول مرة أخرى.';

  @override
  String get unableReadNotificationsRetry =>
      'تعذرت قراءة الإشعارات. حاول مرة أخرى.';

  @override
  String get signInAgainViewContent => 'سجّل الدخول مرة أخرى لعرض هذا المحتوى.';

  @override
  String get signInViewNotifications => 'سجّل الدخول لعرض إشعاراتك.';

  @override
  String get noNotificationsYet => 'لا توجد إشعارات بعد.';

  @override
  String get notificationHasNoAvailableDestination =>
      'لا توجد وجهة متاحة لهذا الإشعار.';

  @override
  String get storyNoLongerAvailable => 'هذه القصة لم تعد متاحة.';

  @override
  String get contentUnavailableExpiredOrCannotAccessed =>
      'هذا المحتوى غير متاح أو انتهت صلاحيته أو لا يمكن الوصول إليه.';

  @override
  String get unreadNotification => 'إشعار غير مقروء';

  @override
  String get readNotification => 'إشعار مقروء';

  @override
  String get openProfile => 'فتح الملف الشخصي';

  @override
  String get notificationsArentAllowedOnDeviceYet =>
      'الإشعارات غير مسموح بها على هذا الجهاز بعد.';

  @override
  String get notificationsBlockedOnDeviceAllowThem =>
      'الإشعارات محظورة على هذا الجهاز. اسمح بها من إعدادات الجهاز.';

  @override
  String get waitingAppleNotificationRegistration =>
      'في انتظار تسجيل إشعارات Apple.';

  @override
  String get checking => 'جارٍ التحقق…';

  @override
  String get enable => 'تفعيل';

  @override
  String get check => 'تحقق';

  @override
  String get couldntReadPageTryAgain =>
      'تعذرت قراءة هذه الصفحة. حاول مرة أخرى.';

  @override
  String get couldntLoadCheckConnection => 'تعذر التحميل. تحقق من اتصالك.';

  @override
  String get couldntOpenPageCheckConnection =>
      'تعذر فتح الصفحة. تحقق من اتصالك.';

  @override
  String get copied => 'تم النسخ';

  @override
  String get openInBrowser => 'فتح في المتصفح';

  @override
  String lastUpdated(Object formatLegalDate) {
    return 'آخر تحديث: $formatLegalDate';
  }

  @override
  String get viewOnWebsite => 'عرض على الموقع';

  @override
  String get commonAccept => 'قبول';

  @override
  String get callNotificationIncoming => 'مكالمة صوتية واردة';

  @override
  String get callChannelIncoming => 'المكالمات الواردة';

  @override
  String get callChannelIncomingDescription => 'يرن عندما يتصل بك شخص ما.';

  @override
  String get callNotificationOngoing => 'مكالمة صوتية جارية';

  @override
  String get callChannelOngoing => 'المكالمة الجارية';

  @override
  String get callChannelOngoingDescription => 'يظهر أثناء المكالمة.';

  @override
  String get cantCallPersonRightNow => 'لا يمكنك الاتصال بهذا الشخص الآن.';

  @override
  String tooManyCallsTryAgainIn(Object inSeconds) {
    return 'مكالمات كثيرة جدًا. حاول مرة أخرى بعد $inSeconds ثانية.';
  }

  @override
  String get unableConnectCallTryAgain => 'تعذر الاتصال. حاول مرة أخرى.';

  @override
  String get callCouldNotSecuredSoEnded =>
      'تعذر تأمين هذه المكالمة، لذلك تم إنهاؤها.';

  @override
  String get callDisconnected => 'انقطعت المكالمة.';

  @override
  String get travibeMember => 'عضو في Travibe';

  @override
  String get audioCall => 'مكالمة صوتية';

  @override
  String get declinedAudioCall => 'مكالمة صوتية مرفوضة';

  @override
  String get cancelledAudioCall => 'مكالمة صوتية ملغاة';

  @override
  String get missedAudioCall => 'مكالمة صوتية فائتة';

  @override
  String get callUnavailable => 'هذه المكالمة غير متاحة.';

  @override
  String get unableReadCallTryAgain => 'تعذرت قراءة المكالمة. حاول مرة أخرى.';

  @override
  String get minimizeCall => 'تصغير المكالمة';

  @override
  String get incomingVoiceCall => 'مكالمة صوتية واردة';

  @override
  String get voiceCall => 'مكالمة صوتية';

  @override
  String get reconnecting => 'جارٍ إعادة الاتصال...';

  @override
  String get isCallingYou => 'يتصل بك...';

  @override
  String get calling => 'جارٍ الاتصال...';

  @override
  String get connecting => 'جارٍ التوصيل...';

  @override
  String get mute => 'كتم';

  @override
  String get speaker => 'مكبر الصوت';

  @override
  String get end => 'إنهاء';

  @override
  String get callEnded => 'انتهت المكالمة';

  @override
  String get callDeclined => 'تم رفض المكالمة';

  @override
  String get noAnswer => 'لا يوجد رد';

  @override
  String get missedCall => 'مكالمة فائتة';

  @override
  String get lineBusyTryAgainLater => 'الخط مشغول. حاول مرة أخرى لاحقًا.';

  @override
  String get answeredOnAnotherDevice => 'تم الرد من جهاز آخر';

  @override
  String get callFailed => 'فشلت المكالمة';

  @override
  String voiceCallToday(Object of) {
    return 'مكالمة صوتية · اليوم، $of';
  }

  @override
  String get tryAgainAction => 'حاول مرة أخرى';

  @override
  String get thanksFeedback => 'شكرًا على رأيك';

  @override
  String get howCallQuality => 'كيف كانت جودة المكالمة؟';

  @override
  String get good => 'جيدة';

  @override
  String get bad => 'سيئة';

  @override
  String ongoingCallTapReturn(Object elapsed) {
    return 'مكالمة جارية · $elapsed · اضغط للعودة';
  }

  @override
  String get ongoingCallTapReturn2 => 'مكالمة جارية · اضغط للعودة';

  @override
  String get tapReturnCallCalling => 'اضغط للعودة إلى المكالمة - يتصل بك...';

  @override
  String get tapReturnCallConnecting =>
      'اضغط للعودة إلى المكالمة - جارٍ التوصيل...';

  @override
  String get tapReturnCallRinging => 'اضغط للعودة إلى المكالمة - يرن...';

  @override
  String get voiceCallTooltip => 'مكالمة صوتية';

  @override
  String get callingYou => 'يتصل بك';

  @override
  String startedAt(Object time) {
    return 'بدأت في $time';
  }

  @override
  String at(Object ended) {
    return 'في $ended';
  }

  @override
  String endedAt(Object ended) {
    return 'انتهت في $ended';
  }

  @override
  String get openAction => 'فتح';

  @override
  String get useMicrophoneCalls => 'استخدام الميكروفون في المكالمات';

  @override
  String get travibeNeedsMicrophoneSoOtherPerson =>
      'يحتاج Travibe إلى الميكروفون ليسمعك الطرف الآخر. لا يعمل إلا أثناء المكالمة.';

  @override
  String get messageFallbackName => 'رسالة';

  @override
  String get unableOpenSettings => 'تعذر فتح الإعدادات.';

  @override
  String get unablePlayRecording => 'تعذر تشغيل هذا التسجيل.';

  @override
  String get microphoneAccessNeededTapMicrophoneTry =>
      'نحتاج إلى إذن الميكروفون. اضغط على الميكروفون للمحاولة مرة أخرى.';

  @override
  String get microphoneAccessUnavailable => 'الوصول إلى الميكروفون غير متاح.';

  @override
  String get unableStartRecordingTryAgain => 'تعذر بدء التسجيل. حاول مرة أخرى.';

  @override
  String get voiceNoteTooShortTapMic =>
      'الرسالة الصوتية قصيرة جدًا. اضغط على الميكروفون وسجّل ثانية واحدة على الأقل.';

  @override
  String get recordingTooLargeOrTooLong =>
      'هذا التسجيل كبير جدًا أو طويل جدًا.';

  @override
  String get unableFinishRecording => 'تعذر إنهاء هذا التسجيل.';

  @override
  String get unablePreviewRecording => 'تعذرت معاينة التسجيل.';

  @override
  String get unableLoadMessagesRetry => 'تعذر تحميل الرسائل. حاول مرة أخرى.';

  @override
  String get unableEditMessageTryAgain =>
      'تعذر تعديل هذه الرسالة. حاول مرة أخرى.';

  @override
  String get unableConnectTapFailedMessageRetry =>
      'تعذر الاتصال. اضغط على الرسالة التي لم تُرسل لإعادة المحاولة.';

  @override
  String get sendNotConfirmedCheckConversationBefore =>
      'لم يتم تأكيد الإرسال. تحقق من المحادثة قبل المحاولة مرة أخرى.';

  @override
  String get unableIdentifyAccountRetry =>
      'تعذر التعرف على حسابك. حاول مرة أخرى.';

  @override
  String get unableReadSearchPageRetry =>
      'تعذرت قراءة صفحة البحث. حاول مرة أخرى.';

  @override
  String get unavailableUser => 'مستخدم غير متاح';

  @override
  String get sharedAPost => 'شارك منشورًا';

  @override
  String get photoLabel => 'صورة';

  @override
  String get voiceMessage => 'رسالة صوتية';

  @override
  String get videoLabel => 'فيديو';

  @override
  String get storyUnavailable => 'القصة غير متاحة';

  @override
  String get repliedStory => 'رد على قصتك';

  @override
  String get repliedTheirStory => 'رددت على قصته';

  @override
  String get typing => 'يكتب الآن…';

  @override
  String get online => 'متصل الآن';

  @override
  String get lastSeenJustNow => 'آخر ظهور الآن';

  @override
  String lastSeenAgo(Object relative) {
    return 'آخر ظهور منذ $relative';
  }

  @override
  String get messagingNotAvailableYetTryAgain =>
      'المراسلة غير متاحة بعد. حاول مرة أخرى لاحقًا.';

  @override
  String get unableConnectCheckConnectionTryAgain =>
      'تعذر الاتصال. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get deliveryNotYetConfirmed => 'لم يتم تأكيد التسليم بعد.';

  @override
  String get signInUseMessaging => 'سجّل الدخول لاستخدام المراسلة.';

  @override
  String get messagingTimedOutRetry =>
      'انتهت مهلة الاتصال بالمراسلة. حاول مرة أخرى.';

  @override
  String get serverDidNotConfirmOperationRefresh =>
      'لم يؤكد الخادم هذه العملية. حدّث الصفحة قبل المحاولة مرة أخرى.';

  @override
  String get signInAgainUseMessaging =>
      'سجّل الدخول مرة أخرى لاستخدام المراسلة.';

  @override
  String get messagingNotPermittedAccountOrConversation =>
      'المراسلة غير مسموح بها لهذا الحساب أو هذه المحادثة.';

  @override
  String get conversationNoLongerAvailable => 'هذه المحادثة لم تعد متاحة.';

  @override
  String get messageOrRequestNotAccepted => 'لم يتم قبول الرسالة أو الطلب.';

  @override
  String get tooManyRequestsWaitBeforeTrying =>
      'طلبات كثيرة جدًا. انتظر قليلًا قبل المحاولة مرة أخرى.';

  @override
  String get unableConnectMessagingRetry =>
      'تعذر الاتصال بالمراسلة. حاول مرة أخرى.';

  @override
  String get unableReadMessagingResponseRetry =>
      'تعذرت قراءة رد المراسلة. حاول مرة أخرى.';

  @override
  String get unableReadConversationRetry =>
      'تعذرت قراءة هذه المحادثة. حاول مرة أخرى.';

  @override
  String get enterAMessage => 'اكتب رسالة.';

  @override
  String get acceptanceNotConfirmedRefreshBeforeRetrying =>
      'لم يتم تأكيد القبول. حدّث الصفحة قبل المحاولة مرة أخرى.';

  @override
  String get serverDidNotConfirmChangeRefresh =>
      'لم يؤكد الخادم هذا التغيير. حدّث الصفحة قبل المحاولة مرة أخرى.';

  @override
  String get invalidMessagingIdentifier => 'معرّف المراسلة غير صالح.';

  @override
  String get attachmentNotValidMessageType =>
      'المرفق غير صالح لهذا النوع من الرسائل.';

  @override
  String get enterMessageUp5000Characters => 'اكتب رسالة من 5000 حرف كحد أقصى.';

  @override
  String get messageCanNoLongerEdited => 'لم يعد من الممكن تعديل هذه الرسالة.';

  @override
  String get messageNoLongerAvailable => 'هذه الرسالة لم تعد متاحة.';

  @override
  String get unableAuthorizeNotificationChannel =>
      'تعذر السماح بقناة الإشعارات.';

  @override
  String get unableReadConversationResponseRetry =>
      'تعذرت قراءة رد المحادثة. حاول مرة أخرى.';

  @override
  String get chats => 'الدردشات';

  @override
  String get messages => 'الرسائل';

  @override
  String get requests => 'الطلبات';

  @override
  String requests2(Object requestCount) {
    return 'الطلبات ($requestCount)';
  }

  @override
  String get newConversation => 'محادثة جديدة';

  @override
  String get couldntLoadRequests => 'تعذر تحميل الطلبات';

  @override
  String get couldntLoadChats => 'تعذر تحميل الدردشات';

  @override
  String get noResultsFound => 'لم يتم العثور على نتائج';

  @override
  String get noMessageRequests => 'لا توجد طلبات مراسلة';

  @override
  String get noMessagesYet => 'لا توجد رسائل بعد';

  @override
  String get startConversationWithSomeoneChatsWill =>
      'ابدأ محادثة مع أحد الأشخاص وستظهر دردشاتك هنا.';

  @override
  String get conversationDetails => 'تفاصيل المحادثة';

  @override
  String get unmute => 'إلغاء الكتم';

  @override
  String get refreshMessages => 'تحديث الرسائل';

  @override
  String get signInAgainViewSharedMedia =>
      'سجّل الدخول مرة أخرى لعرض الوسائط المشتركة.';

  @override
  String get userProfile => 'الملف الشخصي للمستخدم';

  @override
  String get blockUserAction => 'حظر المستخدم';

  @override
  String get noSharedMediaInLoadedHistory =>
      'لا توجد وسائط مشتركة في الرسائل المحمّلة.';

  @override
  String get loadOlderMedia => 'تحميل وسائط أقدم';

  @override
  String get showingMediaFromLoadedHistory =>
      'تظهر الوسائط من الرسائل المحمّلة فقط.';

  @override
  String get deliveryUnknownTapCheck => 'حالة التسليم غير معروفة. اضغط للتحقق.';

  @override
  String get unableLoadConversationRetry =>
      'تعذر تحميل هذه المحادثة. حاول مرة أخرى.';

  @override
  String get unableSynchronizeMessageUpdatesRetry =>
      'تعذرت مزامنة تحديثات الرسائل. حاول مرة أخرى.';

  @override
  String get conversationOptions => 'خيارات المحادثة';

  @override
  String get today => 'اليوم';

  @override
  String get yesterday => 'أمس';

  @override
  String get messagingBlockedConversation => 'المراسلة محظورة في هذه المحادثة.';

  @override
  String get acceptRequestFromMessageRequestsBefore =>
      'اقبل هذا الطلب من طلبات المراسلة قبل الرد.';

  @override
  String get sendingCurrentlyUnavailable => 'الإرسال غير متاح حاليًا.';

  @override
  String get unableAcceptRequestTryAgainOr =>
      'تعذر قبول الطلب. حاول مرة أخرى أو حدّث الصفحة.';

  @override
  String get messageRequestDeclined => 'تم رفض طلب المراسلة';

  @override
  String get waitRequestUpdateFinish => 'انتظر حتى يكتمل تحديث الطلب.';

  @override
  String get waitAttachmentUploadFinish => 'انتظر حتى يكتمل رفع المرفق.';

  @override
  String get discardAttachment => 'تجاهل المرفق؟';

  @override
  String get unsentRecordingOrAttachmentWillDiscarded =>
      'سيتم تجاهل التسجيل أو المرفق الذي لم يُرسل.';

  @override
  String get commonConfirm => 'تأكيد';

  @override
  String get deliveryUnknown => 'حالة التسليم غير معروفة';

  @override
  String get historyRefreshedButSendCannotIdentified =>
      'تم تحديث المحادثة، لكن لا يمكن التأكد من هذه الرسالة. قد يؤدي الإرسال مرة أخرى إلى تكرارها.';

  @override
  String get finishOrCancelRecordingBeforeOpening =>
      'أنهِ التسجيل أو ألغِه قبل فتح الوسائط المشتركة.';

  @override
  String get unableUpdateConversationRetry =>
      'تعذر تحديث المحادثة. حاول مرة أخرى.';

  @override
  String get finishOrCancelCurrentSendOr =>
      'أنهِ الإرسال أو المرفق الحالي أو ألغِه قبل حذف هذه الدردشة.';

  @override
  String get deleteChat => 'حذف الدردشة؟';

  @override
  String get willRemoveChatFromMessages =>
      'سيؤدي هذا إلى إزالة الدردشة من رسائلك.';

  @override
  String get unableDeleteChatTryAgain => 'تعذر حذف الدردشة. حاول مرة أخرى.';

  @override
  String get finishOrDiscardCurrentAttachmentFirst =>
      'أنهِ المرفق الحالي أو تجاهله أولًا.';

  @override
  String get deleteForEveryone => 'الحذف لدى الجميع؟';

  @override
  String get messageWillRemovedBoth => 'ستتم إزالة هذه الرسالة لديكما.';

  @override
  String get unableChangeMessageRefreshBeforeRetrying =>
      'تعذر تغيير هذه الرسالة. حدّث الصفحة قبل المحاولة مرة أخرى.';

  @override
  String get originalMessageIsntAvailable => 'الرسالة الأصلية غير متاحة';

  @override
  String get chooseMediaSmallerThan100Mb => 'اختر وسائط أصغر من 100 ميجابايت.';

  @override
  String get chooseSupportedImageOrMp4Mov =>
      'اختر صورة مدعومة أو فيديو MP4 أو MOV أو WebM.';

  @override
  String get chooseImagesSmallerThan20Mb => 'اختر صورًا أصغر من 20 ميجابايت.';

  @override
  String get unableSelectMediaTryAgain =>
      'تعذر اختيار هذه الوسائط. حاول مرة أخرى.';

  @override
  String get imageCaptionsCanContainUp1000 =>
      'يمكن أن يحتوي وصف الصورة على 1000 حرف كحد أقصى.';

  @override
  String get historyCouldNotConfirmAttachmentSending =>
      'تعذر تأكيد هذا المرفق من سجل المحادثة. قد يؤدي الإرسال مرة أخرى إلى تكراره.';

  @override
  String get unableStartConversationRetry =>
      'تعذر بدء المحادثة. حاول مرة أخرى.';

  @override
  String get searchPeople3Characters => 'ابحث عن أشخاص (3 أحرف أو أكثر)';

  @override
  String get signInAgainFindPeople => 'سجّل الدخول مرة أخرى للعثور على أشخاص.';

  @override
  String get enter3100CharactersFindPeople =>
      'أدخل من 3 إلى 100 حرف للعثور على أشخاص.';

  @override
  String get noAvailablePeopleMatchAccountBlocked =>
      'لا يوجد أشخاص متاحون مطابقون. حسابك والمستخدمون المحظورون لا يظهرون.';

  @override
  String get noPeopleFoundTryAnotherName =>
      'لم يتم العثور على أشخاص. جرّب اسمًا أو اسم مستخدم آخر.';

  @override
  String viewProfile(Object name) {
    return 'عرض الملف الشخصي لـ$name';
  }

  @override
  String get cameraSource => 'الكاميرا';

  @override
  String get gallerySource => 'المعرض';

  @override
  String get cantRecordDuringCall => 'لا يمكنك التسجيل أثناء المكالمة.';

  @override
  String get editingMessage => 'تعديل الرسالة';

  @override
  String get cancelEditing => 'إلغاء التعديل';

  @override
  String get cancelReply => 'إلغاء الرد';

  @override
  String get attachments => 'المرفقات';

  @override
  String get typeMessage => 'اكتب رسالة';

  @override
  String get showEmojiPicker => 'إظهار الرموز التعبيرية';

  @override
  String get saveEdit => 'حفظ التعديل';

  @override
  String get sendAttachments => 'إرسال المرفقات';

  @override
  String get sendMessage => 'إرسال الرسالة';

  @override
  String get recordVoiceMessage => 'تسجيل رسالة صوتية';

  @override
  String get voiceRecordingUnavailable => 'تسجيل الصوت غير متاح';

  @override
  String get readLess => 'قراءة أقل';

  @override
  String get readMore => 'قراءة المزيد...';

  @override
  String get loadingImage => 'جارٍ تحميل الصورة';

  @override
  String get imageFailedLoad => 'تعذر تحميل الصورة';

  @override
  String get retryImage => 'إعادة تحميل الصورة';

  @override
  String get loadingMessages => 'جارٍ تحميل الرسائل';

  @override
  String get loadingSharedMedia => 'جارٍ تحميل الوسائط المشتركة';

  @override
  String get copyMessage => 'نسخ الرسالة';

  @override
  String get deleteForMe => 'حذف لدي فقط';

  @override
  String get deleteForEveryone2 => 'حذف لدى الجميع';

  @override
  String get viewUserProfile => 'عرض الملف الشخصي للمستخدم';

  @override
  String get deleteChat2 => 'حذف الدردشة';

  @override
  String get userActionsUnavailableReopenConversation =>
      'إجراءات المستخدم غير متاحة. أعد فتح هذه المحادثة.';

  @override
  String get unableCompleteActionTryAgain =>
      'تعذر إكمال هذا الإجراء. حاول مرة أخرى.';

  @override
  String get voiceNote => 'رسالة صوتية';

  @override
  String voiceNoteDuration(Object formatVoiceClock) {
    return 'رسالة صوتية · $formatVoiceClock';
  }

  @override
  String get failedSendTapRetry => 'فشل الإرسال. اضغط لإعادة المحاولة.';

  @override
  String get discardVoiceNote => 'تجاهل الرسالة الصوتية';

  @override
  String get uploadingAttachment => 'جارٍ رفع المرفق';

  @override
  String get cancelUpload => 'إلغاء الرفع';

  @override
  String get postUnavailable2 => 'المنشور غير متاح';

  @override
  String sharedPostByOpenPost(Object name) {
    return 'منشور شاركه $name. فتح المنشور';
  }

  @override
  String get refreshing => 'جارٍ التحديث';

  @override
  String get photo => '📷 صورة';

  @override
  String get video => '🎥 فيديو';

  @override
  String get voiceNote2 => '🎤 رسالة صوتية';

  @override
  String voiceNote3(Object clock) {
    return '🎤 رسالة صوتية · $clock';
  }

  @override
  String get messageNoun => 'رسالة';

  @override
  String get storyReply => 'رد على قصة';

  @override
  String storyReply2(Object label) {
    return 'رد على قصة · $label';
  }

  @override
  String get messageDeleted => 'تم حذف الرسالة';

  @override
  String get showOriginalMessage => 'إظهار الرسالة الأصلية';

  @override
  String inProgress(Object label) {
    return '$label: جارٍ التنفيذ';
  }

  @override
  String get acceptRequestReply => 'اقبل الطلب للرد';

  @override
  String get declineMessageRequest => 'رفض طلب المراسلة؟';

  @override
  String get requestWillRemovedFromRequests =>
      'ستتم إزالة هذا الطلب من طلباتك.';

  @override
  String get unableDeclineRequestTryAgain => 'تعذر رفض الطلب. حاول مرة أخرى.';

  @override
  String removeSelectedAttachment(Object index) {
    return 'إزالة المرفق المختار $index';
  }

  @override
  String get sendingAttachments => 'جارٍ إرسال المرفقات';

  @override
  String get videoUnavailable => 'الفيديو غير متاح';

  @override
  String get unablePlayVideo => 'تعذر تشغيل هذا الفيديو.';

  @override
  String get pauseVideo => 'إيقاف الفيديو مؤقتًا';

  @override
  String get discardVoiceNote2 => 'تجاهل الرسالة الصوتية؟';

  @override
  String get recordingWillDeleted => 'سيتم حذف هذا التسجيل.';

  @override
  String get sendVoiceNote => 'إرسال الرسالة الصوتية';

  @override
  String get stopRecording => 'إيقاف التسجيل';

  @override
  String get liveMicrophoneLevel => 'مستوى الميكروفون المباشر';

  @override
  String get pauseVoiceNote => 'إيقاف الرسالة الصوتية مؤقتًا';

  @override
  String get playVoiceNote => 'تشغيل الرسالة الصوتية';

  @override
  String get voiceMessagePosition => 'موضع الرسالة الصوتية';

  @override
  String get loadingConversations => 'جارٍ تحميل المحادثات';

  @override
  String get audio => 'صوت';

  @override
  String get voicePlaybackUnavailable => 'تشغيل الصوت غير متاح';

  @override
  String get pauseVoiceMessage => 'إيقاف الرسالة الصوتية مؤقتًا';

  @override
  String get playVoiceMessage => 'تشغيل الرسالة الصوتية';

  @override
  String get retryFailedMessage => 'إعادة إرسال الرسالة';

  @override
  String get hideMessageDetails => 'إخفاء تفاصيل الرسالة';

  @override
  String get showMessageDetails => 'إظهار تفاصيل الرسالة';

  @override
  String get unsupportedMessage => 'رسالة غير مدعومة';

  @override
  String get edited => 'تم التعديل';

  @override
  String get openStory => 'فتح القصة';

  @override
  String get imageMessageOpenPreview => 'رسالة تحتوي على صورة. فتح المعاينة';

  @override
  String get failed => 'فشل الإرسال';

  @override
  String get seen => 'تمت المشاهدة';

  @override
  String get delivered => 'تم التسليم';

  @override
  String get sent => 'تم الإرسال';

  @override
  String get thanksWellReviewMessage => 'شكرًا لك، سنراجع هذه الرسالة';

  @override
  String get youveAlreadyReportedMessageWereReviewing =>
      'لقد أبلغت عن هذه الرسالة من قبل. نحن نراجعها.';

  @override
  String get messageCanNoLongerReported =>
      'لم يعد من الممكن الإبلاغ عن هذه الرسالة.';

  @override
  String get unableLoadStoriesRetry => 'تعذر تحميل القصص. حاول مرة أخرى.';

  @override
  String get storyNoLongerAvailableTitle => 'هذه القصة لم تعد متاحة.';

  @override
  String get unableUpdateStoryLike => 'تعذر تحديث الإعجاب بهذه القصة.';

  @override
  String get likeStatusCouldNotConfirmedTap =>
      'تعذر تأكيد حالة الإعجاب. اضغط مرة أخرى لتحديثها قبل إجراء تغيير آخر.';

  @override
  String get imageCouldNotOpenedChooseAnother =>
      'تعذر فتح هذه الصورة. اختر صورة أخرى.';

  @override
  String get cameraUnavailableOnDevice => 'الكاميرا غير متاحة على هذا الجهاز.';

  @override
  String get photoPickerUnavailableOnDevice =>
      'اختيار الصور غير متاح على هذا الجهاز.';

  @override
  String get unableTakePhotoTryAgain => 'تعذر التقاط صورة. حاول مرة أخرى.';

  @override
  String get unableOpenThatPhotoTryAgain =>
      'تعذر فتح هذه الصورة. حاول مرة أخرى.';

  @override
  String get preparingPhoto => 'جارٍ تجهيز الصورة…';

  @override
  String get uploadingPhoto => 'جارٍ رفع الصورة…';

  @override
  String get processingPhoto => 'جارٍ معالجة الصورة…';

  @override
  String get publishingStory => 'جارٍ نشر القصة…';

  @override
  String get couldntMentionSomePeople => 'تعذرت الإشارة إلى بعض الأشخاص';

  @override
  String get couldntPublishStoryCheckConnectionTry =>
      'تعذر نشر قصتك. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get signedOutSoStoryWasntPosted =>
      'سجّلت الخروج، لذلك لم يتم نشر قصتك.';

  @override
  String get signInWithVerifiedEmailPublish =>
      'سجّل الدخول ببريد إلكتروني مؤكد لنشر قصة.';

  @override
  String get couldntPublishStory => 'تعذر نشر قصتك';

  @override
  String get storyResponseDidNotMatchAuthor => 'رد القصة لا يخص هذا المستخدم.';

  @override
  String get sessionHasExpiredSignInAgain =>
      'انتهت جلستك. سجّل الدخول مرة أخرى.';

  @override
  String get doNotHaveAccessStory => 'لا يمكنك الوصول إلى هذه القصة.';

  @override
  String get storyHasExpiredOrNoLonger =>
      'انتهت صلاحية هذه القصة أو لم تعد متاحة.';

  @override
  String get deletionCouldNotConfirmedRetryWill =>
      'تعذر تأكيد الحذف. عند إعادة المحاولة سنتحقق أولًا من وجود القصة.';

  @override
  String get storyHasNoAvailablePhoto => 'لا توجد صورة متاحة لهذه القصة.';

  @override
  String get storyContainsUnsupportedTextDocument =>
      'تحتوي هذه القصة على نص غير مدعوم.';

  @override
  String get unableLoadStoryRetry => 'تعذر تحميل هذه القصة. حاول مرة أخرى.';

  @override
  String get unableDisplayStoryPhotoRetry =>
      'تعذر عرض صورة هذه القصة. حاول مرة أخرى.';

  @override
  String get unableLoadViewersRetry => 'تعذر تحميل المشاهدين. حاول مرة أخرى.';

  @override
  String get weCouldntConfirmStoryPostedWell =>
      'تعذر تأكيد نشر قصتك. سنتحقق قبل المحاولة مرة أخرى.';

  @override
  String get unableReshareStoryTryAgain =>
      'تعذرت إعادة نشر هذه القصة. حاول مرة أخرى.';

  @override
  String get youveAlreadyResharedStory => 'لقد أعدت نشر هذه القصة من قبل.';

  @override
  String get cantReshareStory => 'لا يمكنك إعادة نشر هذه القصة.';

  @override
  String get thisStoryExpiredLower => 'انتهت صلاحية هذه القصة.';

  @override
  String get unableSendReplyTryAgain => 'تعذر إرسال ردك. حاول مرة أخرى.';

  @override
  String get cantReplyStory => 'لا يمكنك الرد على هذه القصة.';

  @override
  String get unableReadStoriesRetry => 'تعذرت قراءة القصص. حاول مرة أخرى.';

  @override
  String get unableReadStoryRetry => 'تعذرت قراءة هذه القصة. حاول مرة أخرى.';

  @override
  String get unableConfirmView => 'تعذر تأكيد هذه المشاهدة.';

  @override
  String get storyLikeCouldNotUpdated => 'تعذر تحديث الإعجاب بهذه القصة.';

  @override
  String get unableUpdateStoryLikeRetry =>
      'تعذر تحديث الإعجاب بهذه القصة. حاول مرة أخرى.';

  @override
  String get deletionCouldNotConfirmedRefreshStories =>
      'تعذر تأكيد الحذف. حدّث القصص قبل المحاولة مرة أخرى.';

  @override
  String get unableReadStoryViewers => 'تعذرت قراءة مشاهدي القصة.';

  @override
  String get unableConfirmWhetherStoryPosted => 'تعذر التأكد من نشر القصة.';

  @override
  String get circle => 'دائرة';

  @override
  String get rectangle => 'مستطيل';

  @override
  String get unableOpenStoryRetry => 'تعذر فتح هذه القصة. حاول مرة أخرى.';

  @override
  String get somePeopleCantMentioned => 'لا يمكن الإشارة إلى بعض الأشخاص.';

  @override
  String get storyCanContainAtMost30 =>
      'يمكن أن تحتوي القصة على 30 رمزًا تعبيريًا كحد أقصى.';

  @override
  String get storyCanContainAtMost50 =>
      'يمكن أن تحتوي القصة على 50 نصًا كحد أقصى.';

  @override
  String get publishStory => 'نشر القصة';

  @override
  String get addText => 'إضافة نص';

  @override
  String get draw => 'رسم';

  @override
  String get mentionSomeone => 'الإشارة إلى شخص';

  @override
  String mentioned(Object map) {
    return 'تمت الإشارة إلى: $map';
  }

  @override
  String get undoLastStroke => 'التراجع عن آخر خط';

  @override
  String brushSize(Object round) {
    return 'حجم الفرشاة $round';
  }

  @override
  String get brushColor => 'لون الفرشاة';

  @override
  String get storyReshared => 'تمت إعادة نشر القصة';

  @override
  String get replySent => 'تم إرسال الرد';

  @override
  String get deleteStory => 'حذف القصة';

  @override
  String get deleteStory2 => 'حذف القصة؟';

  @override
  String get storyWillRemoved => 'ستتم إزالة هذه القصة.';

  @override
  String get nextStory => 'القصة التالية';

  @override
  String get storyOptions => 'خيارات القصة';

  @override
  String get closeStory => 'إغلاق القصة';

  @override
  String resharedFrom(Object time, Object handle) {
    return '$time • أُعيد نشرها من ‎@$handle';
  }

  @override
  String resharedFromOpenProfile(Object name) {
    return 'أُعيد نشرها من $name. فتح الملف الشخصي';
  }

  @override
  String get reshare => 'إعادة النشر';

  @override
  String get discardStory => 'تجاهل القصة؟';

  @override
  String get storyWontPosted => 'لن يتم نشر قصتك.';

  @override
  String get postAStory => 'نشر قصة';

  @override
  String get takeAPhotoTitle => 'التقاط صورة';

  @override
  String get chooseFromGallery => 'اختيار من المعرض';

  @override
  String get unableDisplayPhoto => 'تعذر عرض هذه الصورة.';

  @override
  String get dropHereDelete => 'أفلت هنا للحذف';

  @override
  String editText(Object text) {
    return 'تعديل النص: $text';
  }

  @override
  String emoji(Object emoji) {
    return 'رمز تعبيري $emoji';
  }

  @override
  String get refreshLikeStatus => 'تحديث حالة الإعجاب';

  @override
  String get unlikeStory => 'إلغاء الإعجاب بالقصة';

  @override
  String get likeStory => 'الإعجاب بالقصة';

  @override
  String get viewProfile2 => 'عرض الملف الشخصي';

  @override
  String viewProfileOf(Object username) {
    return 'عرض الملف الشخصي لـ$username';
  }

  @override
  String canMentionUpPeople(Object maxMentions) {
    return 'يمكنك الإشارة إلى $maxMentions شخصًا كحد أقصى.';
  }

  @override
  String get followPeopleMentionThemOrSearch =>
      'تابع أشخاصًا للإشارة إليهم، أو ابحث بالاسم.';

  @override
  String get mention => 'إشارة';

  @override
  String get commonAdd => 'إضافة';

  @override
  String get searchPeople => 'ابحث عن أشخاص';

  @override
  String get peopleMentionCanReshareStory =>
      'يمكن للأشخاص الذين تشير إليهم إعادة نشر هذه القصة';

  @override
  String get sendMessage2 => 'أرسل رسالة';

  @override
  String get sendReply => 'إرسال الرد';

  @override
  String get writeSomething => 'اكتب شيئًا…';

  @override
  String get uploadingYourStory => 'جارٍ رفع قصتك';

  @override
  String get postAnyway => 'النشر على أي حال';

  @override
  String get somePeopleCouldntMentioned => 'تعذرت الإشارة إلى بعض الأشخاص';

  @override
  String get onlyCanSeeWhoViewedStory => 'فقط أنت تستطيع رؤية من شاهد قصتك.';

  @override
  String get noViewersYet => 'لا يوجد مشاهدون بعد.';

  @override
  String openSProfile(Object name) {
    return 'فتح الملف الشخصي لـ$name';
  }

  @override
  String get likedThisStory => 'أعجب بهذه القصة';

  @override
  String get viewerOptions => 'خيارات المشاهد';

  @override
  String get viewStory => 'عرض القصة';

  @override
  String get addToStory => 'إضافة إلى القصة';

  @override
  String get yourStory => 'قصتك';

  @override
  String viewerUnavailable(Object viewStoryLabel) {
    return '$viewStoryLabel. العرض غير متاح.';
  }

  @override
  String get viewerUnavailable2 => 'العرض غير متاح';

  @override
  String get viewProfilePicture => 'عرض صورة الملف الشخصي';

  @override
  String or(
    Object semanticsLabel,
    Object viewStoryLabel,
    Object addStoryLabel,
  ) {
    return '$semanticsLabel. $viewStoryLabel أو $addStoryLabel';
  }

  @override
  String monthName(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'يناير',
      'm2': 'فبراير',
      'm3': 'مارس',
      'm4': 'أبريل',
      'm5': 'مايو',
      'm6': 'يونيو',
      'm7': 'يوليو',
      'm8': 'أغسطس',
      'm9': 'سبتمبر',
      'm10': 'أكتوبر',
      'm11': 'نوفمبر',
      'm12': 'ديسمبر',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get tabReels => 'ريلز';

  @override
  String get reelNoun => 'ريل';

  @override
  String get newReel => 'ريل جديد';

  @override
  String get writeCaption => 'اكتب وصفًا...';

  @override
  String get shareNow => 'مشاركة الآن';

  @override
  String get noReelsYet => 'لا توجد مقاطع ريلز بعد';

  @override
  String get beFirstToShareReel => 'كن أول من يشارك مقطعًا.';

  @override
  String get reelsWillAppearHere => 'ستظهر مقاطع الريلز هنا.';

  @override
  String get unableLoadReelsTryAgain =>
      'تعذر تحميل مقاطع الريلز. حاول مرة أخرى.';

  @override
  String get reelCouldNotPlay => 'تعذر تشغيل هذا الريل.';

  @override
  String get playbackSpeed => 'السرعة';

  @override
  String get deleteReel => 'حذف الريل';

  @override
  String get deleteThisReel => 'حذف هذا الريل؟';

  @override
  String get deletedReelCantBeRestored => 'لا يمكن استعادة الريل بعد حذفه.';

  @override
  String get reelDeleted => 'تم حذف الريل';

  @override
  String get hideReel => 'إخفاء الريل';

  @override
  String get reelHidden => 'تم إخفاء الريل';

  @override
  String get reelOptions => 'خيارات الريل';

  @override
  String get openReel => 'فتح الريل';

  @override
  String get captionMore => 'المزيد...';

  @override
  String reelTooLong(int seconds) {
    return 'هذا الفيديو طويل جدًا. الحد الأقصى للريل هو $seconds ثانية.';
  }

  @override
  String reelTooLarge(String size) {
    return 'حجم هذا الفيديو كبير جدًا. الحد الأقصى للريل هو $size.';
  }

  @override
  String get reelUnsupportedVideo =>
      'لا يمكن استخدام هذا الفيديو. اختر فيديو بصيغة MP4 أو MOV أو WebM.';

  @override
  String get reelCameraUnavailable =>
      'الكاميرا غير متاحة. اختر فيديو من معرض الصور.';

  @override
  String get reelRecordingFailed => 'فشل التسجيل. حاول مرة أخرى.';

  @override
  String get startRecording => 'بدء التسجيل';

  @override
  String get switchCamera => 'تبديل الكاميرا';

  @override
  String get chooseVideoFromGallery => 'اختيار فيديو من معرض الصور';

  @override
  String get uploadingYourReel => 'جارٍ رفع الريل';

  @override
  String get reelProcessing => 'تتم معالجة الريل. سيُنشر عندما يصبح جاهزًا.';

  @override
  String get reelFailedShort => 'فشل النشر';

  @override
  String get reelProcessingShort => 'قيد المعالجة';

  @override
  String get reelPublished => 'تم نشر الريل';

  @override
  String get couldntPublishReel => 'تعذر نشر الريل';

  @override
  String get reelUploadInterrupted =>
      'توقف الرفع. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get reelVideoGone =>
      'لم يعد الفيديو موجودًا على هذا الهاتف. أنشئ الريل من جديد.';

  @override
  String reelNotEnoughSpace(String size) {
    return 'لا توجد مساحة كافية على هاتفك. وفّر $size وحاول مرة أخرى.';
  }

  @override
  String get mobileData => 'بيانات الهاتف';

  @override
  String reelUseMobileData(String size) {
    return 'حجم هذا الفيديو $size ميجابايت. هل تريد الرفع باستخدام بيانات الهاتف؟';
  }

  @override
  String get uploadAction => 'رفع';

  @override
  String get waitForWifi => 'انتظار Wi-Fi';

  @override
  String get reelWaitingForWifi => 'في انتظار Wi-Fi';

  @override
  String get reelUploadPaused => 'توقف الرفع مؤقتًا: في انتظار Wi-Fi';

  @override
  String get continueOnMobileData => 'المتابعة ببيانات الهاتف';

  @override
  String get reelUploadsChannel => 'رفع الريلز';

  @override
  String get reelUploadsChannelDescription =>
      'يخبرك عندما ينتظر الرفع شبكة Wi-Fi';

  @override
  String get couldntDeleteReel => 'تعذر حذف الريل. حاول مرة أخرى.';

  @override
  String get reelProcessingFailed => 'تعذرت معالجة الفيديو. جرّب فيديو آخر.';

  @override
  String get discardReel => 'تجاهل الريل؟';

  @override
  String get reelWontBePublished => 'لن يُنشر هذا الريل.';

  @override
  String get updateReady => 'التحديث جاهز';

  @override
  String get updateRestart => 'إعادة التشغيل';
}
