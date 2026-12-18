import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/calculator_models.dart';
import '../utils/calculator_engine.dart';
import '../utils/currency_formatter.dart';
import '../utils/share_service.dart';
import '../i18n/app_strings.dart';
import '../theme/expressive_theme.dart';
import '../widgets/expressive_components.dart';
import '../widgets/expressive_floating_nav_bar.dart';

class DsrTab extends StatefulWidget {
  final String lang;
  final AgentProfile? agentProfile;
  final TabShareBridge? shareBridge;

  const DsrTab({
    super.key,
    required this.lang,
    this.agentProfile,
    this.shareBridge,
  });

  @override
  State<DsrTab> createState() => _DsrTabState();
}

class _DsrTabState extends State<DsrTab> with AutomaticKeepAliveClientMixin {
  final _curr = NumberFormat('#,##0', 'en_US');

  final _incomeController = TextEditingController(text: '6,000');
  final _carController = TextEditingController(text: '600');
  final _housingController = TextEditingController(text: '1,200');
  final _creditCardController = TextEditingController(text: '150');
  final _personalLoanController = TextEditingController(text: '0');
  final _ptptnController = TextEditingController(text: '150');

  double _income = 6000;
  double _car = 600;
  double _housing = 1200;
  double _creditCard = 150;
  double _personal = 0;
  double _ptptn = 150;

  double _dsrLimitPercent = 70;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _incomeController
        .addListener(() => _updateNum(_incomeController, (v) => _income = v));
    _carController
        .addListener(() => _updateNum(_carController, (v) => _car = v));
    _housingController
        .addListener(() => _updateNum(_housingController, (v) => _housing = v));
    _creditCardController.addListener(
        () => _updateNum(_creditCardController, (v) => _creditCard = v));
    _personalLoanController.addListener(
        () => _updateNum(_personalLoanController, (v) => _personal = v));
    _ptptnController
        .addListener(() => _updateNum(_ptptnController, (v) => _ptptn = v));
  }

  void _updateNum(TextEditingController ctrl, void Function(double) setter) {
    final clean = ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final val = double.tryParse(clean) ?? 0;
    setState(() => setter(val));
  }

  @override
  void dispose() {
    _incomeController.dispose();
    _carController.dispose();
    _housingController.dispose();
    _creditCardController.dispose();
    _personalLoanController.dispose();
    _ptptnController.dispose();
    super.dispose();
  }

  DsrResult get _result => CalculatorEngine.calculateDsr(
        averageIncome: _income,
        dsrLimitPercent: _dsrLimitPercent,
        carLoan: _car,
        housingLoan: _housing,
        creditCard: _creditCard,
        personalLoan: _personal,
        ptptnOther: _ptptn,
      );

  String _fmt(double val) => 'RM ${_curr.format(val.round())}';

  void _shareWhatsApp(DsrResult res) {
    final text = ShareService.formatDsrWhatsApp(
      res: res,
      lang: widget.lang,
      agent: widget.agentProfile,
    );
    ShareService.launchWhatsApp(text);
  }

  void _copyReport(DsrResult res) {
    final text = ShareService.formatDsrWhatsApp(
      res: res,
      lang: widget.lang,
      agent: widget.agentProfile,
    );
    Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.tr('copied', widget.lang)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final res = _result;
    final isDark = theme.brightness == Brightness.dark;

    widget.shareBridge?.onShareWhatsApp = () => _shareWhatsApp(_result);
    widget.shareBridge?.onCopy = () => _copyReport(_result);
    widget.shareBridge?.copyLabel = AppStrings.tr('copyDsr', widget.lang);

    Color bgContainerColor;
    Color borderStrokeColor;
    Color statusTextColor;
    Color statusDetailColor;
    Color percentageColor;
    String statusText;
    IconData statusIcon;

    switch (res.status) {
      case DsrStatus.healthy:
        bgContainerColor = isDark
            ? const Color(0xFF064E3B).withValues(alpha: 0.42)
            : const Color(0xFFDCFCE7);
        borderStrokeColor = isDark
            ? const Color(0xFF059669).withValues(alpha: 0.55)
            : const Color(0xFF86EFAC);
        statusTextColor =
            isDark ? const Color(0xFF86EFAC) : const Color(0xFF14532D);
        statusDetailColor =
            isDark ? const Color(0xFFBBF7D0) : const Color(0xFF166534);
        percentageColor =
            isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
        statusText = AppStrings.tr('statusHealthy', widget.lang);
        statusIcon = Icons.check_circle_rounded;
        break;
      case DsrStatus.moderate:
        bgContainerColor = isDark
            ? const Color(0xFF451A03).withValues(alpha: 0.45)
            : const Color(0xFFFEF3C7);
        borderStrokeColor = isDark
            ? const Color(0xFFD97706).withValues(alpha: 0.55)
            : const Color(0xFFFDE68A);
        statusTextColor =
            isDark ? const Color(0xFFFDE047) : const Color(0xFF78350F);
        statusDetailColor =
            isDark ? const Color(0xFFFEF08A) : const Color(0xFF92400E);
        percentageColor =
            isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
        statusText = AppStrings.tr('statusModerate', widget.lang);
        statusIcon = Icons.info_rounded;
        break;
      case DsrStatus.critical:
        bgContainerColor = isDark
            ? const Color(0xFF450A0A).withValues(alpha: 0.45)
            : const Color(0xFFFEE2E2);
        borderStrokeColor = isDark
            ? const Color(0xFFDC2626).withValues(alpha: 0.55)
            : const Color(0xFFFECACA);
        statusTextColor =
            isDark ? const Color(0xFFFCA5A5) : const Color(0xFF7F1D1D);
        statusDetailColor =
            isDark ? const Color(0xFFFECDD3) : const Color(0xFF991B1B);
        percentageColor =
            isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);
        statusText = AppStrings.tr('statusCritical', widget.lang);
        statusIcon = Icons.warning_rounded;
        break;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Income Card
            ExpressiveSectionCard(
              title: AppStrings.tr('income', widget.lang),
              icon: Icons.payments_rounded,
              child: TextField(
                controller: _incomeController,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                style: ExpressiveTheme.tabular(
                  const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                decoration: InputDecoration(
                  prefixText: 'RM ',
                  prefixStyle: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: cs.primary,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 2. Commitments Card
            ExpressiveSectionCard(
              title: AppStrings.tr('commitments', widget.lang),
              icon: Icons.receipt_long_rounded,
              child: Column(
                children: [
                  _commitmentField(
                      AppStrings.tr('carLoan', widget.lang), _carController),
                  _commitmentField(AppStrings.tr('housingLoan', widget.lang),
                      _housingController),
                  _commitmentField(AppStrings.tr('creditCard', widget.lang),
                      _creditCardController),
                  _commitmentField(AppStrings.tr('personalLoan', widget.lang),
                      _personalLoanController),
                  _commitmentField(
                      AppStrings.tr('ptptn', widget.lang), _ptptnController),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.tr('totalCommitments', widget.lang),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          _fmt(res.totalCommitments),
                          style: ExpressiveTheme.tabular(
                            TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 3. Bank DSR Limit Selector
            ExpressiveSectionCard(
              title: AppStrings.tr('dsrLimit', widget.lang),
              icon: Icons.account_balance_rounded,
              trailing: ExpressiveValueBadge(
                text: '${_dsrLimitPercent.toInt()}%',
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr('bankPresets', widget.lang),
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _bankChip('Maybank', 70),
                      _bankChip('CIMB', 60),
                      _bankChip('Public Bank', 65),
                      _bankChip('RHB', 75),
                      _bankChip('Hong Leong', 70),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: _dsrLimitPercent,
                    min: 50,
                    max: 85,
                    divisions: 7,
                    label: '${_dsrLimitPercent.toInt()}%',
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _dsrLimitPercent = val);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 4. DSR Expressive Hero Gauge Card
            ExpressiveHeroCard(
              backgroundColor: bgContainerColor,
              borderColor: borderStrokeColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  statusIcon,
                                  color: percentageColor,
                                  size: 22,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    AppStrings.tr('currentDsr', widget.lang),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: statusTextColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${res.currentDsrPercent.toStringAsFixed(1)}%',
                              style: ExpressiveTheme.tabular(
                                TextStyle(
                                  fontSize: 40,
                                  height: 1.05,
                                  letterSpacing: -1.2,
                                  fontWeight: FontWeight.w900,
                                  color: percentageColor,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              statusText,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                                color: statusDetailColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Expressive curved arc gauge
                      SizedBox(
                        width: 86,
                        height: 86,
                        child: CustomPaint(
                          painter: _DsrArcGaugePainter(
                            dsrPercent: res.currentDsrPercent,
                            limitPercent: _dsrLimitPercent,
                            activeColor: percentageColor,
                            trackColor: borderStrokeColor.withValues(alpha: 0.4),
                            limitMarkerColor: statusTextColor,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'MAX',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: statusDetailColor
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                                Text(
                                  '${_dsrLimitPercent.toInt()}%',
                                  style: ExpressiveTheme.tabular(
                                    TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: statusTextColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Divider(height: 26, color: borderStrokeColor),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          AppStrings.tr('maxInstallment', widget.lang),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _fmt(res.maxEligibleMonthlyInstallment),
                        style: ExpressiveTheme.tabular(
                          TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surface.withValues(alpha: isDark ? 0.35 : 0.65),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            AppStrings.tr('maxPrice', widget.lang),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _fmt(res.maxEligiblePropertyPrice),
                          style: ExpressiveTheme.tabular(
                            TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              color: isDark
                                  ? const Color(0xFFFB7185)
                                  : cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 5. Actions
            ExpressiveShareActionGroup(
              whatsAppLabel: AppStrings.tr('shareWhatsApp', widget.lang),
              copyLabel: AppStrings.tr('copyDsr', widget.lang),
              onShareWhatsApp: () => _shareWhatsApp(res),
              onCopy: () => _copyReport(res),
            ),

            SizedBox(
              height: MediaQuery.of(context).padding.bottom +
                  kExpressiveFloatingBarClearance,
            ),
          ],
        ),
      ),
    );
  }

  Widget _commitmentField(String label, TextEditingController ctrl) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 150,
            child: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsSeparatorInputFormatter()],
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              textAlign: TextAlign.right,
              style: ExpressiveTheme.tabular(
                const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
              ),
              decoration: const InputDecoration(
                prefixText: 'RM ',
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bankChip(String name, double limit) {
    final isSelected = (_dsrLimitPercent == limit);
    final cs = Theme.of(context).colorScheme;
    return ChoiceChip(
      selected: isSelected,
      showCheckmark: false,
      label: Text(
        '$name ${limit.toInt()}%',
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
          color: isSelected ? cs.onPrimaryContainer : cs.onSurface,
        ),
      ),
      selectedColor: cs.primaryContainer,
      side: BorderSide(
        color: isSelected
            ? cs.primary
            : cs.outlineVariant.withValues(alpha: 0.65),
        width: isSelected ? 1.5 : 1.0,
      ),
      visualDensity: VisualDensity.compact,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => _dsrLimitPercent = limit);
      },
    );
  }
}

class _DsrArcGaugePainter extends CustomPainter {
  final double dsrPercent;
  final double limitPercent;
  final Color activeColor;
  final Color trackColor;
  final Color limitMarkerColor;

  _DsrArcGaugePainter({
    required this.dsrPercent,
    required this.limitPercent,
    required this.activeColor,
    required this.trackColor,
    required this.limitMarkerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (min(size.width, size.height) / 2) - 6;
    const startAngle = 0.75 * pi;
    const sweepTotal = 1.5 * pi;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, sweepTotal, false, trackPaint);

    final fraction = (dsrPercent / 100.0).clamp(0.0, 1.0);
    if (fraction > 0) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, sweepTotal * fraction, false, activePaint);
    }

    // Small ceiling marker dot on the arc for the selected bank DSR limit
    final limitFrac = (limitPercent / 100.0).clamp(0.0, 1.0);
    final markerAngle = startAngle + (sweepTotal * limitFrac);
    final markerOffset = Offset(
      center.dx + radius * cos(markerAngle),
      center.dy + radius * sin(markerAngle),
    );
    final dotPaint = Paint()..color = limitMarkerColor;
    canvas.drawCircle(markerOffset, 3.2, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _DsrArcGaugePainter oldDelegate) {
    return oldDelegate.dsrPercent != dsrPercent ||
        oldDelegate.limitPercent != limitPercent ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}
