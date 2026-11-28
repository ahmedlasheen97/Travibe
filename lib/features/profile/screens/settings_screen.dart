import 'package:travibe/features/profile/screens/email_address_screen.dart';
import 'dart:async';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/constants/feature_flags.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/features/follow_requests/cubit/incoming_requests_cubit.dart';
import 'package:travibe/features/follow_requests/screens/follow_requests_screen.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/features/auth/data/auth_repo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:travibe/core/links/link_opener.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/notifications/push_notification_service.dart';
import 'package:travibe/core/notifications/push_notifications_host.dart';
import 'package:travibe/features/notifications/widgets/push_permission_hint.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/features/profile/screens/blocked_account_screen.dart';
import 'package:travibe/features/profile/screens/change_password_screen.dart';
import 'package:travibe/features/profile/screens/currency_screen.dart';
import 'package:travibe/features/profile/screens/delete_account_screen.dart';
import 'package:travibe/features/legal/data/legal_pages_repo.dart';
import 'package:travibe/features/profile/screens/privacy_policy_screen.dart';
import 'package:travibe/features/profile/screens/report_problem_screen.dart';
import 'package:travibe/features/profile/screens/terms_of_service_screen.dart';
import 'package:travibe/features/profile/widgets/language_bottom_sheet.dart';
import 'package:travibe/features/profile/widgets/story_style_bottom_sheet.dart';
import 'package:travibe/core/constants/app_languages.dart';
import 'package:travibe/features/profile/widgets/logout_dialog_widget.dart';
import '../cubit/current_user_cubit.dart';
import 'package:travibe/features/buddies/widgets/show_in_buddies_sheet.dart';
import '../data/account_repo.dart';
import '../data/settings_update.dart';
import 'session_exit.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.currentUser,
    this.accountRepo,
    this.authRepo,
    this.push,
    this.legalPagesRepo,
    this.linkOpener = const LinkOpener(),
  });
  final CurrentUserCubit? currentUser;

  /// Opens the mail app for Contact Us; tests pass a fake.
  final LinkOpener linkOpener;

  /// Terms/Privacy content source; defaults to [LegalPagesRepo.shared].
  final LegalPagesRepo? legalPagesRepo;

  /// Device push transport for the permission hint; defaults to the app's.
  final PushNotificationService? push;
  final AccountRepo? accountRepo;
  final AuthRepo? authRepo;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late CurrentUserCubit _user;
  bool _accountActionOpen = false;
  bool _initialized = false;
  bool _ownsUser = false;
  bool get _busy => _user.state.loading || _user.state.saving != null;

  /// Cached settings stay usable while `GET /profile` revalidates them; a
  /// write supersedes that read, so only an in-flight write locks controls.
  bool get _saving => _user.state.saving != null;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final provided = widget.currentUser ?? context.read<CurrentUserCubit?>();
    _ownsUser = provided == null;
    _user = provided ?? CurrentUserCubit();
    _user.load();
    unawaited(context.read<IncomingRequestsCubit?>()?.sync());
  }

  @override
  void dispose() {
    if (_ownsUser) _user.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CurrentUserCubit, CurrentUserState>(
      bloc: _user,
      listenWhen: (previous, current) =>
          current.error != null && !identical(previous.error, current.error),
      listener: (context, state) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.error!.message))),
      builder: (context, state) {
        final profile = state.profile;
        final ready = profile?.hasSettings == true;
        return Scaffold(
          backgroundColor: DarkColors.backgroundColor,
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: AppSizes.pw20),
              children: [
                SizedBox(height: AppSizes.h8),
                _buildTopBar(),
                // Only without cached settings: the app-wide current user is
                // normally already loaded, so revalidation stays silent.
                if (state.loading && !ready)
                  Padding(
                    padding: EdgeInsets.only(top: AppSizes.h8),
                    child: Semantics(
                      label: 'Loading settings',
                      child: AppActivityIndicator(
                        radius: AppSizes.adaptiveRadius(10),
                      ),
                    ),
                  ),
                if (state.error != null || !state.loading && !ready) ...[
                  Text(
                    state.error?.message ?? 'Server settings are unavailable.',
                  ),
                  TextButton(
                    onPressed: _busy ? null : _user.load,
                    child: const Text('Retry settings'),
                  ),
                ],
                SizedBox(height: AppSizes.h24),
                _sectionTitle('Account'),
                _card([
                  _settingsTile(
                    key: const ValueKey('settings-email'),
                    icon: _svgIcon('sms.svg'),
                    title: 'Email',
                    detail: switch (profile?.email) {
                      final String email when email.isNotEmpty => maskEmail(
                        email,
                      ),
                      _ => null,
                    },
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EmailAddressScreen(
                          currentUser: _user,
                          authRepo: widget.authRepo,
                        ),
                      ),
                    ),
                  ),
                  _divider(),
                  _settingsTile(
                    icon: _svgIcon('lock.svg'),
                    title: 'Change Password',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChangePasswordScreen(),
                        ),
                      );
                    },
                  ),
                ]),
                SizedBox(height: AppSizes.h24),
                _sectionTitle('Privacy'),
                _card([
                  _settingsToggleTile(
                    icon: _materialIcon(Icons.person_outline_rounded),
                    title: 'Active Status',
                    value: profile?.showActiveStatus,
                    saving: state.saving == 'show_active_status',
                    onChanged: !ready || _saving
                        ? null
                        : (v) => _user.update(
                            SettingsUpdate({'show_active_status': v}),
                          ),
                  ),
                  _divider(),
                  _settingsToggleTile(
                    icon: _svgIcon('profile-2user.svg'),
                    title: 'Show Me in Buddies',
                    subtitle: 'Show your current city.',
                    value: profile?.showInTravelBuddy,
                    saving: state.saving == 'show_in_travel_buddy',
                    // Turning on goes through the Show me in Buddies sheet so a
                    // current city is saved first; turning off is direct.
                    onChanged: !ready || _saving
                        ? null
                        : (v) => v
                              ? showShowInBuddiesSheet(
                                  context,
                                  currentUser: _user,
                                )
                              : _user.update(
                                  SettingsUpdate({
                                    'show_in_travel_buddy': false,
                                  }),
                                ),
                  ),
                  _divider(),
                  _settingsToggleTile(
                    icon: _svgIcon('security-user.svg'),
                    title: 'Private Account',
                    value: profile?.isPrivate,
                    saving: state.saving == 'is_private',
                    onChanged: !ready || _saving ? null : _setPrivate,
                  ),
                  ..._followRequestsRow(profile?.isPrivate == true),
                  _divider(),
                  _settingsTile(
                    icon: _svgIcon('user_remove_3.svg'),
                    title: 'Blocked Accounts',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BlocProvider.value(
                            value: context.read<BlockCubit>(),
                            child: const BlockedAccountsScreen(),
                          ),
                        ),
                      );
                    },
                  ),
                ]),
                SizedBox(height: AppSizes.h24),
                _sectionTitle('App Preferences'),
                _card([
                  // Hidden while Arabic is off; the sheet and code stay.
                  if (kArabicEnabled) ...[
                    _settingsTile(
                      icon: _svgIcon('global.svg'),
                      title: 'Language',
                      detail: state.saving == 'locale'
                          ? 'Saving…'
                          : profile?.locale == null
                          ? null
                          : effectiveAppLanguage(profile!.locale) == 'ar'
                          ? 'العربية'
                          : 'English',
                      onTap: !ready || _saving
                          ? null
                          : () async {
                              final session =
                                  PreferencesManager().sessionRevision;
                              final result = await LanguageBottomSheet.show(
                                context,
                                profile!.locale!,
                              );
                              if (mounted &&
                                  result != null &&
                                  session ==
                                      PreferencesManager().sessionRevision) {
                                _user.update(
                                  SettingsUpdate({'locale': result}),
                                );
                              }
                            },
                    ),
                    _divider(),
                  ],
                  _storyStyleTile(),
                  if (kShowCurrencySetting) ...[
                    _divider(),
                    _settingsTile(
                      icon: _svgIcon('moneys.svg'),
                      title: 'Currency',
                      detail: state.saving == 'currency_code'
                          ? 'Saving…'
                          : profile?.currencyCode ?? (ready ? 'None' : null),
                      onTap: !ready || _saving
                          ? null
                          : () async {
                              final session =
                                  PreferencesManager().sessionRevision;
                              final result =
                                  await Navigator.push<CurrencySelection>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CurrencyScreen(
                                        selectedCurrencyCode:
                                            profile?.currencyCode,
                                        allowedCodes: _user.supportedCurrencies,
                                      ),
                                    ),
                                  );
                              if (mounted &&
                                  result != null &&
                                  session ==
                                      PreferencesManager().sessionRevision) {
                                _user.update(
                                  SettingsUpdate({
                                    'currency_code': result.code,
                                  }),
                                );
                              }
                            },
                    ),
                  ],
                ]),
                SizedBox(height: AppSizes.h24),
                _sectionTitle('Notifications'),
                _card([
                  _settingsToggleTile(
                    icon: _svgIcon('notification.svg'),
                    title: 'Push Notifications',
                    subtitle: 'Receive notifications on your phone',
                    value: profile?.pushNotificationsEnabled,
                    saving: state.saving == 'push_notifications_enabled',
                    hint: switch (widget.push ??
                        PushNotificationsScope.maybeOf(context)?.service) {
                      final push? => PushPermissionHint(push: push),
                      null => null,
                    },
                    onChanged: !ready || _saving
                        ? null
                        : (v) => _user.update(
                            SettingsUpdate({'push_notifications_enabled': v}),
                          ),
                  ),
                ]),
                SizedBox(height: AppSizes.h24),
                _sectionTitle('Help & Legal'),
                _card([
                  if (kShowReportProblem) ...[
                    _settingsTile(
                      icon: _svgIcon('flag.svg'),
                      title: 'Report a Problem',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ReportProblemScreen(),
                          ),
                        );
                      },
                    ),
                    _divider(),
                  ],
                  _settingsTile(
                    icon: _svgIcon('document-text.svg'),
                    title: 'Terms of Service',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              TermsOfServiceScreen(repo: widget.legalPagesRepo),
                        ),
                      );
                    },
                  ),
                  _divider(),
                  _settingsTile(
                    icon: _svgIcon('lock-circle.svg'),
                    title: 'Privacy Policy',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              PrivacyPolicyScreen(repo: widget.legalPagesRepo),
                        ),
                      );
                    },
                  ),
                  _divider(),
                  _contactUsTile(),
                ]),
                SizedBox(height: AppSizes.h24),
                _card([
                  _settingsTile(
                    icon: _svgIcon('logout.svg'),
                    title: 'Log Out',
                    onTap: _accountActionOpen
                        ? null
                        : () async {
                            if (_accountActionOpen) return;
                            _accountActionOpen = true;
                            try {
                              final signedOut = await showLogOutDialogWidget(
                                context,
                                authRepo: widget.authRepo,
                              );
                              if (signedOut && context.mounted) {
                                openSignedOutScreen(context);
                              }
                            } finally {
                              if (mounted) _accountActionOpen = false;
                            }
                          },
                  ),
                ]),
                SizedBox(height: AppSizes.h16),
                _buildDeleteAccount(() async {
                  if (_accountActionOpen) return;
                  _accountActionOpen = true;
                  try {
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            DeleteAccountScreen(repo: widget.accountRepo),
                      ),
                    );
                  } finally {
                    if (mounted) _accountActionOpen = false;
                  }
                }),
                SizedBox(height: AppSizes.h32),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Going public auto-accepts every pending request, so confirm first.
  Future<void> _setPrivate(bool value) async {
    final incoming = context.read<IncomingRequestsCubit?>();
    if (!value) {
      final confirmed = await showGlassConfirmDialog(
        context,
        title: 'Switch to public?',
        message: 'All pending follow requests will be accepted.',
        confirmLabel: 'Switch to public',
        destructive: false,
      );
      if (!confirmed || !mounted) return;
    }
    await _user.update(SettingsUpdate({'is_private': value}));
    if (!mounted || value || _user.state.profile?.isPrivate != false) return;
    // Accepted requesters are now followers: refresh requests and counts.
    unawaited(incoming?.sync());
    unawaited(_user.load());
  }

  /// Shown only while private, or while requests are still waiting.
  List<Widget> _followRequestsRow(bool isPrivate) {
    final incoming = context.watch<IncomingRequestsCubit?>();
    final total = incoming?.state.total ?? 0;
    if (incoming == null || (!isPrivate && total == 0)) return const [];
    return [
      _divider(),
      _settingsTile(
        icon: _svgIcon('people.svg'),
        title: 'Follow Requests',
        detail: total > 0 ? '$total' : null,
        onTap: () => FollowRequestsScreen.open(context),
      ),
    ];
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        BackButtonWidget(onTap: () => Navigator.of(context).maybePop()),
        SizedBox(width: AppSizes.w16),
        Expanded(
          child: Text(
            'Settings and Privacy',
            style: TextStyle(
              color: Colors.white,
              fontSize: AppSizes.sp17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.ph10),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.white,
          fontSize: AppSizes.sp15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(AppSizes.r16),
      ),
      child: Column(children: children),
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      thickness: 1,
      color: Color(0xFF232323),
      indent: AppSizes.w52,
    );
  }

  /// Figma row-icon grey; matches the exported SVGs' native fill.
  static const _iconGrey = Color(0xFF989693);

  Widget _svgIcon(String name, {Color color = _iconGrey}) => SvgPicture.asset(
    'assets/images/icons/$name',
    width: AppSizes.w20,
    height: AppSizes.h20,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );

  /// Rows still waiting for their Figma SVG keep the previous Material icon.
  Widget _materialIcon(IconData icon) =>
      Icon(icon, color: _iconGrey, size: AppSizes.w20);

  Widget _settingsTile({
    Key? key,
    required Widget icon,
    required String title,
    required VoidCallback? onTap,
    String? detail,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.pw16,
          vertical: AppSizes.ph14,
        ),
        child: Row(
          children: [
            icon,
            SizedBox(width: AppSizes.w14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(color: Colors.white, fontSize: AppSizes.sp16),
              ),
            ),
            // Value sits right-aligned beside the chevron, never mid-row.
            if (detail != null) ...[
              SizedBox(width: AppSizes.w8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: AppSizes.w140),
                child: Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(color: _iconGrey, fontSize: AppSizes.sp14),
                ),
              ),
              SizedBox(width: AppSizes.w4),
            ],
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white38,
              size: AppSizes.w20,
            ),
          ],
        ),
      ),
    );
  }

  static const supportEmail = 'support@travibeapp.com';

  /// Tap copies the address; the trailing button opens the mail app.
  Widget _contactUsTile() => InkWell(
    key: const ValueKey('settings-contact-us'),
    onTap: _copySupportEmail,
    child: Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppSizes.pw16,
        end: AppSizes.w4,
        top: AppSizes.ph4,
        bottom: AppSizes.ph4,
      ),
      child: Row(
        children: [
          _svgIcon('sms.svg'),
          SizedBox(width: AppSizes.w14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Contact Us',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: AppSizes.sp16,
                  ),
                ),
                Text(
                  supportEmail,
                  style: TextStyle(color: _iconGrey, fontSize: AppSizes.sp14),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('settings-contact-us-mail'),
            tooltip: 'Open in Mail',
            onPressed: _mailSupport,
            icon: Icon(
              Icons.open_in_new_rounded,
              color: Colors.white38,
              size: AppSizes.w20,
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _copySupportEmail() async {
    final toast = TravibeToast.of(context);
    await Clipboard.setData(const ClipboardData(text: supportEmail));
    toast.present(const TravibeToastData.success('Copied'));
  }

  Future<void> _mailSupport() async {
    final toast = TravibeToast.of(context);
    final opened = await widget.linkOpener.openExternal(
      Uri(scheme: 'mailto', path: supportEmail),
    );
    if (opened) return;
    await Clipboard.setData(const ClipboardData(text: supportEmail));
    toast.present(
      const TravibeToastData.info(
        "Couldn't open a mail app. The address is copied.",
      ),
    );
  }

  /// Home stories row shape; a device preference, not a server setting.
  Widget _storyStyleTile() => ValueListenableBuilder(
    valueListenable: PreferencesManager().storyStyle,
    builder: (context, style, _) => _settingsTile(
      key: const ValueKey('settings-story-style'),
      icon: SvgPicture.asset(
        'assets/images/interactions/story.svg',
        width: AppSizes.w20,
        height: AppSizes.h20,
        colorFilter: const ColorFilter.mode(_iconGrey, BlendMode.srcIn),
      ),
      title: 'Story Style',
      detail: style.label,
      onTap: () async {
        final result = await StoryStyleBottomSheet.show(context, style);
        if (result != null) await PreferencesManager().saveStoryStyle(result);
      },
    ),
  );

  Widget _settingsToggleTile({
    required Widget icon,
    required String title,
    String? subtitle,
    required bool? value,
    required ValueChanged<bool>? onChanged,
    bool saving = false,
    Widget? hint,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.pw16,
        vertical: AppSizes.ph12,
      ),
      child: Row(
        children: [
          icon,
          SizedBox(width: AppSizes.w14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: AppSizes.sp16,
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: AppSizes.h2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: AppSizes.sp12,
                    ),
                  ),
                ],
                ?hint,
              ],
            ),
          ),
          if (saving)
            SizedBox(
              width: AppSizes.w24,
              height: AppSizes.h24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Saving setting',
              ),
            ),
          if (value == null)
            Flexible(
              child: Text(
                'Unavailable',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: AppSizes.sp12,
                ),
              ),
            )
          else
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: Colors.white,
              activeTrackColor: DarkColors.primaryColor,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: const Color(0xFF3B3B3B),
            ),
        ],
      ),
    );
  }

  Widget _buildDeleteAccount(VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.r24),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.pw16,
          vertical: AppSizes.ph14,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFDD312A),
          borderRadius: BorderRadius.circular(AppSizes.r24),
        ),
        child: Row(
          children: [
            Icon(
              Icons.person_off_outlined,
              color: Colors.white,
              size: AppSizes.w20,
            ),
            SizedBox(width: AppSizes.w14),
            Expanded(
              child: Text(
                'Delete Account',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppSizes.sp16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white,
              size: AppSizes.w20,
            ),
          ],
        ),
      ),
    );
  }
}
