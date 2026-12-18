import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../i18n/app_strings.dart';
import '../models/calculator_models.dart';
import '../services/notification_service.dart';
import '../services/update_service.dart';
import '../widgets/agent_dialog.dart';
import '../widgets/expressive_components.dart';
import 'updater_screen.dart';

class SettingsScreen extends StatefulWidget {
  final String lang;
  final ThemeMode themeMode;
  final AgentProfile? agentProfile;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<AgentProfile> onAgentSaved;
  final UpdateReleaseInfo? availableUpdate;

  const SettingsScreen({
    super.key,
    required this.lang,
    required this.themeMode,
    required this.agentProfile,
    required this.onLanguageChanged,
    required this.onThemeModeChanged,
    required this.onAgentSaved,
    this.availableUpdate,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  String _currentVersion = '1.0.7';
  bool _updateNotificationsEnabled = true;
  bool _notificationsAllowed = true;
  late String _lang;
  late ThemeMode _themeMode;
  late AgentProfile? _agent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lang = widget.lang;
    _themeMode = widget.themeMode;
    _agent = widget.agentProfile;
    _loadPackageInfo();
    _loadPreferences();
    _checkNotificationStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkNotificationStatus();
    }
  }

  Future<void> _checkNotificationStatus() async {
    final allowed = await NotificationService.areNotificationsEnabled();
    if (mounted) {
      setState(() {
        _notificationsAllowed = allowed;
      });
    }
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _currentVersion = info.version;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _updateNotificationsEnabled =
            prefs.getBool('update_notifications_enabled') ?? true;
      });
    }
  }

  Future<void> _setUpdateNotificationsEnabled(bool value) async {
    HapticFeedback.selectionClick();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('update_notifications_enabled', value);
    setState(() => _updateNotificationsEnabled = value);
    if (value) {
      await NotificationService.scheduleBackgroundWorker();
    } else {
      await NotificationService.cancelBackgroundWorker();
    }
  }

  Future<void> _openSystemNotificationSettings() async {
    HapticFeedback.selectionClick();
    await NotificationService.openNotificationSettings();
  }

  void _openAgentDialog() {
    HapticFeedback.selectionClick();
    showDialog(
      context: context,
      builder: (ctx) => AgentDialog(
        lang: _lang,
        currentProfile: _agent ?? const AgentProfile(),
        onSaved: (updated) {
          setState(() => _agent = updated);
          widget.onAgentSaved(updated);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            leading: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: IconButton.filledTonal(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            title: Text(
              AppStrings.tr('settings', _lang),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 1. Appearance & Language (Android 17 Expressive Grouped List)
                ExpressiveGroupedList(
                  sectionTitle: AppStrings.tr('appearance', _lang),
                  sectionIcon: Icons.palette_rounded,
                  items: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _leadingBadge(
                                cs,
                                Icons.translate_rounded,
                                cs.primaryContainer,
                                cs.onPrimaryContainer,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                AppStrings.tr('language', _lang),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ExpressiveSegmentedPill<String>(
                            height: 44,
                            options: const [
                              ExpressivePillOption(
                                value: 'bm',
                                label: '🇲🇾 Bahasa Melayu',
                              ),
                              ExpressivePillOption(
                                value: 'en',
                                label: '🇬🇧 English',
                              ),
                            ],
                            selected: _lang,
                            onChanged: (lang) {
                              setState(() => _lang = lang);
                              widget.onLanguageChanged(lang);
                            },
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _leadingBadge(
                                cs,
                                _themeMode == ThemeMode.dark
                                    ? Icons.dark_mode_rounded
                                    : _themeMode == ThemeMode.light
                                        ? Icons.light_mode_rounded
                                        : Icons.brightness_auto_rounded,
                                cs.secondaryContainer,
                                cs.onSecondaryContainer,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                AppStrings.tr('themeMode', _lang),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ExpressiveSegmentedPill<ThemeMode>(
                            height: 44,
                            options: [
                              ExpressivePillOption(
                                value: ThemeMode.system,
                                label: AppStrings.tr('systemMode', _lang),
                                icon: Icons.brightness_auto_rounded,
                              ),
                              ExpressivePillOption(
                                value: ThemeMode.light,
                                label: AppStrings.tr('lightMode', _lang),
                                icon: Icons.light_mode_rounded,
                              ),
                              ExpressivePillOption(
                                value: ThemeMode.dark,
                                label: AppStrings.tr('darkMode', _lang),
                                icon: Icons.dark_mode_rounded,
                              ),
                            ],
                            selected: _themeMode,
                            onChanged: (mode) {
                              setState(() => _themeMode = mode);
                              widget.onThemeModeChanged(mode);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // 2. REN Real Estate Agent Profile
                ExpressiveGroupedList(
                  sectionTitle: AppStrings.tr('agentProfileSection', _lang),
                  sectionIcon: Icons.badge_rounded,
                  items: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_agent != null && _agent!.name.isNotEmpty) ...[
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: cs.primaryContainer,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    Icons.person_rounded,
                                    color: cs.onPrimaryContainer,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _agent!.name,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (_agent!.renNumber.isNotEmpty)
                                        Text(
                                          _agent!.renNumber,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: cs.primary,
                                          ),
                                        ),
                                      if (_agent!.agency.isNotEmpty)
                                        Text(
                                          _agent!.agency,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                          ] else ...[
                            Text(
                              _lang == 'bm'
                                  ? 'Tiada profil ejen ditetapkan. Maklumat ejen akan dimasukkan secara automatik ke dalam sebutharga WhatsApp.'
                                  : 'No agent profile set. Agent details will automatically appear on shared quotations.',
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          FilledButton.tonalIcon(
                            onPressed: _openAgentDialog,
                            icon: const Icon(Icons.edit_rounded, size: 18),
                            label: Text(AppStrings.tr('editProfile', _lang)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // 3. System & Updates
                ExpressiveGroupedList(
                  sectionTitle: AppStrings.tr('systemAndUpdates', _lang),
                  sectionIcon: Icons.system_update_alt_rounded,
                  items: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: Badge(
                        isLabelVisible: widget.availableUpdate != null,
                        backgroundColor: cs.primary,
                        smallSize: 8,
                        child: _leadingBadge(
                          cs,
                          Icons.cloud_download_rounded,
                          cs.primaryContainer,
                          cs.onPrimaryContainer,
                        ),
                      ),
                      title: Text(
                        AppStrings.tr('appUpdater', _lang),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        widget.availableUpdate != null
                            ? '${widget.availableUpdate!.versionTag} • ${AppStrings.tr('updateAvailable', _lang)}'
                            : '${AppStrings.tr('currentVersion', _lang)}: v$_currentVersion',
                        style: TextStyle(
                          fontSize: 12,
                          color: widget.availableUpdate != null
                              ? cs.primary
                              : cs.onSurfaceVariant,
                          fontWeight: widget.availableUpdate != null
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: cs.onSurfaceVariant,
                      ),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (ctx) => UpdaterScreen(lang: _lang),
                          ),
                        );
                      },
                    ),
                    Column(
                      children: [
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          secondary: _leadingBadge(
                            cs,
                            Icons.notifications_active_rounded,
                            cs.secondaryContainer,
                            cs.onSecondaryContainer,
                          ),
                          title: Text(
                            AppStrings.tr('notifyNewUpdates', _lang),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            AppStrings.tr('notifyNewUpdatesDesc', _lang),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          value: _updateNotificationsEnabled,
                          onChanged: _setUpdateNotificationsEnabled,
                        ),
                        if (!_notificationsAllowed &&
                            _updateNotificationsEnabled)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade900
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.amber.shade700
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.amber.shade800,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      AppStrings.tr(
                                        'enableNotificationsPrompt',
                                        _lang,
                                      ),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        height: 1.35,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    onPressed: _openSystemNotificationSettings,
                                    child: Text(
                                      AppStrings.tr('openSettings', _lang),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.amber.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // 4. About LoanCalc
                ExpressiveGroupedList(
                  sectionTitle: AppStrings.tr('aboutLoanCalc', _lang),
                  sectionIcon: Icons.info_rounded,
                  items: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.asset(
                                  'assets/icon/app_logo.png',
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'LoanCalc for Android',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'v$_currentVersion • Modern 64-bit Edition (arm64)',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _lang == 'bm'
                                ? 'Kalkulator pinjaman perumahan pintar untuk pasaran hartanah Malaysia. Mengira pinjaman bank, DSR, dan skim LPPSA.'
                                : 'Smart Malaysian property mortgage calculator engineered for real estate agents and home buyers.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      leading: _leadingBadge(
                        cs,
                        Icons.code_rounded,
                        cs.tertiaryContainer,
                        cs.onTertiaryContainer,
                      ),
                      title: const Text(
                        'GitHub Repository',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        'github.com/${UpdateService.defaultRepo}',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: Icon(
                        Icons.open_in_new_rounded,
                        size: 18,
                        color: cs.onSurfaceVariant,
                      ),
                      onTap: () => launchUrl(
                        Uri.parse(
                          'https://github.com/${UpdateService.defaultRepo}',
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: max(36.0, bottomInset + 28.0)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _leadingBadge(
    ColorScheme cs,
    IconData icon,
    Color bg,
    Color fg,
  ) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, size: 20, color: fg),
    );
  }
}
