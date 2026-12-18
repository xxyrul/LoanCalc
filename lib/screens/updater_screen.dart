import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../i18n/app_strings.dart';
import '../services/update_service.dart';
import '../theme/expressive_theme.dart';
import '../widgets/expressive_components.dart';

enum UpdaterStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  downloading,
  downloaded,
  error,
}

class UpdaterScreen extends StatefulWidget {
  final String lang;

  const UpdaterScreen({
    super.key,
    required this.lang,
  });

  @override
  State<UpdaterScreen> createState() => _UpdaterScreenState();
}

class _UpdaterScreenState extends State<UpdaterScreen> {
  String _currentVersion = '1.0.0';
  String _currentBuildNumber = '1';

  UpdaterStatus _status = UpdaterStatus.idle;
  UpdateReleaseInfo? _updateInfo;
  double _downloadProgress = 0.0;
  double _downloadedMb = 0.0;
  double _totalMb = 0.0;
  File? _downloadedFile;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _currentVersion = info.version;
          _currentBuildNumber = info.buildNumber;
        });
      }
    } catch (_) {}
  }

  Future<void> _checkForUpdates() async {
    HapticFeedback.lightImpact();
    setState(() {
      _status = UpdaterStatus.checking;
      _errorMessage = null;
    });

    try {
      final info = await UpdateService.checkForUpdate();
      if (!mounted) return;

      if (info != null) {
        setState(() {
          _status = UpdaterStatus.updateAvailable;
          _updateInfo = info;
        });
      } else {
        setState(() {
          _status = UpdaterStatus.upToDate;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = UpdaterStatus.error;
        _errorMessage = 'Could not retrieve releases from GitHub: $e';
      });
    }
  }

  Future<void> _startDownload() async {
    if (_updateInfo == null) return;
    HapticFeedback.selectionClick();

    setState(() {
      _status = UpdaterStatus.downloading;
      _downloadProgress = 0.0;
      _downloadedMb = 0.0;
      _totalMb = _updateInfo!.fileSizeBytes > 0
          ? _updateInfo!.fileSizeBytes / (1024 * 1024)
          : 0.0;
    });

    try {
      final file = await UpdateService.downloadApk(
        downloadUrl: _updateInfo!.downloadUrl,
        fileName: _updateInfo!.fileName,
        onProgress: (progress, received, total) {
          if (mounted) {
            setState(() {
              _downloadProgress = progress;
              _downloadedMb = received / (1024 * 1024);
              if (total > 0) {
                _totalMb = total / (1024 * 1024);
              }
            });
          }
        },
      );

      if (!mounted) return;

      if (file != null) {
        setState(() {
          _status = UpdaterStatus.downloaded;
          _downloadedFile = file;
        });
        _installApk();
      } else {
        setState(() {
          _status = UpdaterStatus.error;
          _errorMessage = 'Download failed. Please check internet connection.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = UpdaterStatus.error;
        _errorMessage = 'Download error: $e';
      });
    }
  }

  Future<void> _installApk() async {
    if (_downloadedFile == null) return;
    HapticFeedback.heavyImpact();
    try {
      await UpdateService.installApk(_downloadedFile!);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Installation prompt error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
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
              AppStrings.tr('appUpdater', widget.lang),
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
                // 1. Current App Version Hero Card
                ExpressiveHeroCard(
                  backgroundColor: cs.surfaceContainerLow,
                  borderColor: cs.outlineVariant.withValues(alpha: 0.35),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/icon/app_logo.png',
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'LoanCalc for Android',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${AppStrings.tr('currentVersion', widget.lang)}: v$_currentVersion (Build $_currentBuildNumber)',
                              style: TextStyle(
                                fontSize: 13,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ExpressiveValueBadge(
                              text: 'Standalone APK Edition',
                              backgroundColor: cs.primaryContainer,
                              foregroundColor: cs.onPrimaryContainer,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 2. Official Update Channel Badge (Locked & Read-only)
                ExpressiveSectionCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: cs.primaryContainer.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.security_update_good_rounded,
                          size: 20,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.tr('githubRepo', widget.lang),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              UpdateService.defaultRepo,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF064E3B)
                              : const Color(0xFFDCFCE7),
                          borderRadius:
                              BorderRadius.circular(ExpressiveRadii.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 12,
                              color: isDark
                                  ? const Color(0xFF86EFAC)
                                  : const Color(0xFF14532D),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Official',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? const Color(0xFF86EFAC)
                                    : const Color(0xFF14532D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 3. Status & Action Section
                AnimatedSize(
                  duration: ExpressiveMotion.medium,
                  curve: ExpressiveMotion.spatialDefault,
                  child: _buildStatusCard(theme, isDark),
                ),

                const SizedBox(height: 16),

                // 4. Primary Action Pill Button
                if (_status == UpdaterStatus.idle ||
                    _status == UpdaterStatus.upToDate ||
                    _status == UpdaterStatus.error)
                  FilledButton.icon(
                    onPressed: _checkForUpdates,
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(AppStrings.tr('checkForUpdates', widget.lang)),
                  ),

                if (_status == UpdaterStatus.updateAvailable)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _startDownload,
                    icon: const Icon(Icons.download_rounded),
                    label: Text(
                      AppStrings.tr('downloadAndUpdate', widget.lang),
                    ),
                  ),

                if (_status == UpdaterStatus.downloaded)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _installApk,
                    icon: const Icon(Icons.install_mobile_rounded),
                    label: Text(AppStrings.tr('installNow', widget.lang)),
                  ),

                const SizedBox(height: 20),

                // 5. User-Facing Update Info Card
                ExpressiveSectionCard(
                  title: widget.lang == 'bm'
                      ? 'Mengenai Kemas Kini LoanCalc'
                      : 'About LoanCalc Updates',
                  icon: Icons.verified_user_rounded,
                  child: Text(
                    widget.lang == 'bm'
                        ? 'Aplikasi ini memeriksa versi terbaharu secara automatik di latar belakang. '
                            'Formula pinjaman perumahan, kadar faedah bank, dan pelepasan duti setem sentiasa dikemas kini terus ke peranti anda.'
                        : 'LoanCalc automatically checks for newer releases in the background. '
                            'Latest bank loan packages, interest rates, and stamp duty rules are delivered seamlessly Over-The-Air.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),

                SizedBox(height: max(32.0, bottomInset + 24.0)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(ThemeData theme, bool isDark) {
    final cs = theme.colorScheme;
    switch (_status) {
      case UpdaterStatus.idle:
        return const SizedBox.shrink();

      case UpdaterStatus.checking:
        return ExpressiveSectionCard(
          padding: const EdgeInsets.all(26),
          child: Column(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                AppStrings.tr('checkingUpdates', widget.lang),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );

      case UpdaterStatus.upToDate:
        final bg = isDark
            ? const Color(0xFF064E3B).withValues(alpha: 0.45)
            : const Color(0xFFDCFCE7);
        final border = isDark
            ? const Color(0xFF059669).withValues(alpha: 0.6)
            : const Color(0xFF86EFAC);
        final fg =
            isDark ? const Color(0xFF86EFAC) : const Color(0xFF14532D);
        final detail =
            isDark ? const Color(0xFFBBF7D0) : const Color(0xFF166534);

        return ExpressiveHeroCard(
          backgroundColor: bg,
          borderColor: border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: fg, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppStrings.tr('upToDate', widget.lang),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.tr('upToDateDesc', widget.lang),
                style: TextStyle(
                  fontSize: 13,
                  color: detail,
                  height: 1.45,
                ),
              ),
            ],
          ),
        );

      case UpdaterStatus.updateAvailable:
        final info = _updateInfo!;
        return ExpressiveHeroCard(
          backgroundColor: cs.primaryContainer,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.new_releases_rounded,
                        color: cs.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppStrings.tr('updateAvailable', widget.lang),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                  ExpressiveValueBadge(
                    text: info.versionTag,
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                info.title,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: cs.onPrimaryContainer,
                ),
              ),
              if (info.fileSizeBytes > 0) ...[
                const SizedBox(height: 3),
                Text(
                  'Package Size: ${(info.fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onPrimaryContainer.withValues(alpha: 0.8),
                  ),
                ),
              ],
              Divider(
                height: 22,
                color: cs.onPrimaryContainer.withValues(alpha: 0.18),
              ),
              Text(
                AppStrings.tr('changelog', widget.lang),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.surface.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  info.changelog,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
        );

      case UpdaterStatus.downloading:
        return ExpressiveHeroCard(
          backgroundColor: cs.surfaceContainerLow,
          borderColor: cs.outlineVariant.withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.tr('downloading', widget.lang),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  Text(
                    '${(_downloadProgress * 100).toStringAsFixed(0)}%',
                    style: ExpressiveTheme.tabular(
                      TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        color: cs.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: _downloadProgress > 0 ? _downloadProgress : null,
                minHeight: 10,
                borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_downloadedMb.toStringAsFixed(1)} MB / ${_totalMb > 0 ? '${_totalMb.toStringAsFixed(1)} MB' : '...'}',
                    style: ExpressiveTheme.tabular(
                      TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                  ),
                  Text(
                    'Streaming APK...',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case UpdaterStatus.downloaded:
        final bg = isDark
            ? const Color(0xFF064E3B).withValues(alpha: 0.45)
            : const Color(0xFFDCFCE7);
        final border = isDark
            ? const Color(0xFF059669).withValues(alpha: 0.6)
            : const Color(0xFF86EFAC);
        final fg =
            isDark ? const Color(0xFF86EFAC) : const Color(0xFF14532D);
        final detail =
            isDark ? const Color(0xFFBBF7D0) : const Color(0xFF166534);

        return ExpressiveHeroCard(
          backgroundColor: bg,
          borderColor: border,
          child: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: fg, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Download Complete!',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tap "Install Now" to upgrade the app.',
                      style: TextStyle(fontSize: 12.5, color: detail),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case UpdaterStatus.error:
        final bg = isDark
            ? const Color(0xFF450A0A).withValues(alpha: 0.45)
            : const Color(0xFFFEE2E2);
        final border = isDark
            ? const Color(0xFFDC2626).withValues(alpha: 0.6)
            : const Color(0xFFFECACA);
        final fg =
            isDark ? const Color(0xFFFCA5A5) : const Color(0xFF7F1D1D);
        final detail =
            isDark ? const Color(0xFFFECDD3) : const Color(0xFF991B1B);

        return ExpressiveHeroCard(
          backgroundColor: bg,
          borderColor: border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: fg, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    'Update Check Notice',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: fg,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage ?? 'No releases found on GitHub repository.',
                style: TextStyle(fontSize: 12.5, color: detail, height: 1.45),
              ),
            ],
          ),
        );
    }
  }
}
