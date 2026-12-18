import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/calculator_models.dart';
import 'i18n/app_strings.dart';
import 'theme/expressive_theme.dart';
import 'widgets/expressive_components.dart';
import 'widgets/expressive_floating_nav_bar.dart';
import 'screens/mortgage_tab.dart';
import 'screens/dsr_tab.dart';
import 'screens/lppsa_tab.dart';
import 'screens/settings_screen.dart';
import 'screens/updater_screen.dart';
import 'services/notification_service.dart';
import 'services/update_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const LoanCalcApp());
}

class LoanCalcApp extends StatefulWidget {
  const LoanCalcApp({super.key});

  @override
  State<LoanCalcApp> createState() => _LoanCalcAppState();
}

class _LoanCalcAppState extends State<LoanCalcApp> {
  ThemeMode _themeMode = ThemeMode.system;
  String _lang = 'bm';
  AgentProfile _agentProfile = const AgentProfile();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString('app_language');
    final savedAgent = prefs.getString('agent_profile');
    final savedTheme = prefs.getString('app_theme');

    if (!mounted) return;
    setState(() {
      if (savedLang == 'en' || savedLang == 'bm') {
        _lang = savedLang!;
      } else {
        _lang = 'bm';
      }
      if (savedAgent != null) {
        try {
          _agentProfile = AgentProfile.fromJson(jsonDecode(savedAgent));
        } catch (_) {}
      }
      if (savedTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (savedTheme == 'light') {
        _themeMode = ThemeMode.light;
      } else {
        _themeMode = ThemeMode.system;
      }
    });
  }

  Future<void> _setLanguage(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', lang);
    setState(() => _lang = lang);
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    await prefs.setString('app_theme', value);
    setState(() => _themeMode = mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LoanCalc',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ExpressiveTheme.light(),
      darkTheme: ExpressiveTheme.dark(),
      home: MainHomeScreen(
        lang: _lang,
        agentProfile: _agentProfile,
        themeMode: _themeMode,
        onLanguageChanged: _setLanguage,
        onThemeModeChanged: _setThemeMode,
        onAgentSaved: (profile) => setState(() => _agentProfile = profile),
      ),
    );
  }
}

class MainHomeScreen extends StatefulWidget {
  final String lang;
  final AgentProfile agentProfile;
  final ThemeMode themeMode;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<AgentProfile> onAgentSaved;

  const MainHomeScreen({
    super.key,
    required this.lang,
    required this.agentProfile,
    required this.themeMode,
    required this.onLanguageChanged,
    required this.onThemeModeChanged,
    required this.onAgentSaved,
  });

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;
  final List<TabShareBridge> _shareBridges = [
    TabShareBridge(),
    TabShareBridge(),
    TabShareBridge(),
  ];

  UpdateReleaseInfo? _availableUpdate;
  bool _bannerDismissed = false;
  Timer? _pollTimer;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index != _activeIndex && mounted) {
        setState(() => _activeIndex = _tabController.index);
      }
    });
    _initNotifications();

    // Check every 30 seconds while app is active or in background
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkUpdateSilently();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkUpdateSilently();
    }
  }

  Future<void> _checkUpdateSilently() async {
    final prefs = await SharedPreferences.getInstance();
    final notifEnabled = prefs.getBool('update_notifications_enabled') ?? true;
    if (!notifEnabled) return;

    final update = await NotificationService.checkForUpdateAndNotify(
      lang: widget.lang,
    );
    if (update != null && mounted) {
      setState(() {
        _availableUpdate = update;
      });
    }
  }

  void _initNotifications() {
    NotificationService.requestPermission();
    NotificationService.init(onRouteSelected: (route) {
      if (route == 'updater' && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (ctx) => UpdaterScreen(lang: widget.lang)),
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkUpdateSilently();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  List<ExpressiveFabMenuAction> _buildActiveFabActions(ThemeData theme) {
    final cs = theme.colorScheme;
    final bridge = _shareBridges[_activeIndex];
    final fallbackCopyLabel = switch (_activeIndex) {
      0 => AppStrings.tr('copyQuotation', widget.lang),
      1 => AppStrings.tr('copyDsr', widget.lang),
      _ => AppStrings.tr('copyLppsa', widget.lang),
    };

    return [
      ExpressiveFabMenuAction(
        label: AppStrings.tr('shareWhatsApp', widget.lang),
        icon: Icons.send_rounded,
        backgroundColor: ExpressiveTheme.whatsAppGreen,
        foregroundColor: Colors.white,
        onTap: () => bridge.onShareWhatsApp?.call(),
      ),
      ExpressiveFabMenuAction(
        label: bridge.copyLabel ?? fallbackCopyLabel,
        icon: Icons.copy_rounded,
        backgroundColor: cs.secondaryContainer,
        foregroundColor: cs.onSecondaryContainer,
        onTap: () => bridge.onCopy?.call(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    );

    final destinations = [
      ExpressiveNavDestination(
        label: AppStrings.tr('tabMortgage', widget.lang),
        icon: Icons.home_work_outlined,
        selectedIcon: Icons.home_work_rounded,
      ),
      ExpressiveNavDestination(
        label: AppStrings.tr('tabDsr', widget.lang),
        icon: Icons.speed_outlined,
        selectedIcon: Icons.speed_rounded,
      ),
      ExpressiveNavDestination(
        label: AppStrings.tr('tabLppsa', widget.lang),
        icon: Icons.account_balance_outlined,
        selectedIcon: Icons.account_balance_rounded,
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Scaffold(
          extendBody: true,
          body: Stack(
            children: [
              // Main vertical layout: Expressive top header + update banner + tabs
              Column(
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: cs.outlineVariant.withValues(alpha: 0.45),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.asset(
                                'assets/icon/app_logo.png',
                                width: 32,
                                height: 32,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Loan',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 22,
                                  letterSpacing: -0.7,
                                  color: cs.onSurface,
                                ),
                              ),
                              Text(
                                'Calc',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 22,
                                  letterSpacing: -0.7,
                                  color: cs.primary,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          // Tonal circular Expressive Settings button
                          Tooltip(
                            message: AppStrings.tr('settings', widget.lang),
                            child: Material(
                              color: cs.surfaceContainerHigh,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  FocusManager.instance.primaryFocus?.unfocus();
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (ctx) => SettingsScreen(
                                        lang: widget.lang,
                                        themeMode: widget.themeMode,
                                        agentProfile: widget.agentProfile,
                                        onLanguageChanged:
                                            widget.onLanguageChanged,
                                        onThemeModeChanged:
                                            widget.onThemeModeChanged,
                                        onAgentSaved: widget.onAgentSaved,
                                        availableUpdate: _availableUpdate,
                                      ),
                                    ),
                                  );
                                },
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: Badge(
                                      isLabelVisible: _availableUpdate != null,
                                      backgroundColor: cs.primary,
                                      smallSize: 8,
                                      child: Icon(
                                        Icons.tune_rounded,
                                        size: 21,
                                        color: cs.onSurface,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Expressive Update Banner
                  if (_availableUpdate != null && !_bannerDismissed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer,
                          borderRadius: BorderRadius.circular(
                            ExpressiveRadii.squircle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.rocket_launch_rounded,
                                size: 17,
                                color: cs.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${AppStrings.tr('updateNotificationTitle', widget.lang)} (${_availableUpdate!.versionTag})',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: cs.onPrimaryContainer,
                                ),
                              ),
                            ),
                            FilledButton.tonal(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (ctx) =>
                                        UpdaterScreen(lang: widget.lang),
                                  ),
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: cs.primary,
                                foregroundColor: cs.onPrimary,
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                              ),
                              child: Text(
                                AppStrings.tr('updateBannerAction', widget.lang),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: cs.onPrimaryContainer,
                              ),
                              onPressed: () =>
                                  setState(() => _bannerDismissed = true),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Swipeable Calculator Tabs
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        MortgageTab(
                          lang: widget.lang,
                          agentProfile: widget.agentProfile,
                          shareBridge: _shareBridges[0],
                        ),
                        DsrTab(
                          lang: widget.lang,
                          agentProfile: widget.agentProfile,
                          shareBridge: _shareBridges[1],
                        ),
                        LppsaTab(
                          lang: widget.lang,
                          agentProfile: widget.agentProfile,
                          shareBridge: _shareBridges[2],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Android 17 Google App-style Floating Frosted Pill Bar + Detached Action FAB
              Positioned.fill(
                child: ExpressiveFloatingNavBar(
                  tabController: _tabController,
                  destinations: destinations,
                  fabActions: _buildActiveFabActions(theme),
                  fabTooltip: AppStrings.tr('quickShare', widget.lang),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
