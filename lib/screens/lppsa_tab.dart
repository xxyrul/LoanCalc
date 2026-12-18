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

class LppsaTab extends StatefulWidget {
  final String lang;
  final AgentProfile? agentProfile;
  final TabShareBridge? shareBridge;

  const LppsaTab({
    super.key,
    required this.lang,
    this.agentProfile,
    this.shareBridge,
  });

  @override
  State<LppsaTab> createState() => _LppsaTabState();
}

class _LppsaTabState extends State<LppsaTab>
    with AutomaticKeepAliveClientMixin {
  final _curr = NumberFormat('#,##0', 'en_US');

  final _basicSalaryCtrl = TextEditingController(text: '4,500');
  final _allowancesCtrl = TextEditingController(text: '1,150');
  final _deductionsCtrl = TextEditingController(text: '800');
  final _priceCtrl = TextEditingController(text: '400,000');

  double _basicSalary = 4500;
  double _allowances = 1150;
  double _deductions = 800;
  double _price = 400000;
  int _borrowerAge = 32;
  String _scheme = 'skim1';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _basicSalaryCtrl.addListener(
        () => _updateNum(_basicSalaryCtrl, (v) => _basicSalary = v));
    _allowancesCtrl.addListener(
        () => _updateNum(_allowancesCtrl, (v) => _allowances = v));
    _deductionsCtrl.addListener(
        () => _updateNum(_deductionsCtrl, (v) => _deductions = v));
    _priceCtrl.addListener(() => _updateNum(_priceCtrl, (v) => _price = v));
  }

  void _updateNum(TextEditingController ctrl, void Function(double) setter) {
    final clean = ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final val = double.tryParse(clean) ?? 0;
    setState(() => setter(val));
  }

  @override
  void dispose() {
    _basicSalaryCtrl.dispose();
    _allowancesCtrl.dispose();
    _deductionsCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  LppsaResult get _result => CalculatorEngine.calculateLppsa(
        basicSalary: _basicSalary,
        fixedAllowances: _allowances,
        currentPayslipDeductions: _deductions,
        propertyPrice: _price,
        borrowerAge: _borrowerAge,
        scheme: _scheme,
      );

  String _fmt(double val) => 'RM ${_curr.format(val.round())}';

  void _shareWhatsApp(LppsaResult res) {
    final text = ShareService.formatLppsaWhatsApp(
      res: res,
      lang: widget.lang,
      agent: widget.agentProfile,
    );
    ShareService.launchWhatsApp(text);
  }

  void _copyReport(LppsaResult res) {
    final text = ShareService.formatLppsaWhatsApp(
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
    final isEligible = res.isEligible;

    widget.shareBridge?.onShareWhatsApp = () => _shareWhatsApp(_result);
    widget.shareBridge?.onCopy = () => _copyReport(_result);
    widget.shareBridge?.copyLabel = AppStrings.tr('copyLppsa', widget.lang);

    final bgContainerColor = isEligible
        ? (isDark
            ? const Color(0xFF064E3B).withValues(alpha: 0.42)
            : const Color(0xFFDCFCE7))
        : (isDark
            ? const Color(0xFF450A0A).withValues(alpha: 0.45)
            : const Color(0xFFFEE2E2));

    final borderStrokeColor = isEligible
        ? (isDark
            ? const Color(0xFF059669).withValues(alpha: 0.55)
            : const Color(0xFF86EFAC))
        : (isDark
            ? const Color(0xFFDC2626).withValues(alpha: 0.55)
            : const Color(0xFFFECACA));

    final statusTextColor = isEligible
        ? (isDark ? const Color(0xFF86EFAC) : const Color(0xFF14532D))
        : (isDark ? const Color(0xFFFCA5A5) : const Color(0xFF7F1D1D));

    final statusDetailColor = isEligible
        ? (isDark ? const Color(0xFFBBF7D0) : const Color(0xFF166534))
        : (isDark ? const Color(0xFFFECDD3) : const Color(0xFF991B1B));

    final statusIconColor = isEligible
        ? (isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D))
        : (isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C));

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Expressive Pill Scheme Switcher
            ExpressiveSegmentedPill<String>(
              options: [
                ExpressivePillOption(
                  value: 'skim1',
                  label: widget.lang == 'bm'
                      ? 'Skim 1 (Had 60%)'
                      : 'Scheme 1 (60%)',
                  icon: Icons.looks_one_rounded,
                ),
                ExpressivePillOption(
                  value: 'skim2',
                  label: widget.lang == 'bm'
                      ? 'Skim 2 (Had 50%)'
                      : 'Scheme 2 (50%)',
                  icon: Icons.looks_two_rounded,
                ),
              ],
              selected: _scheme,
              onChanged: (val) => setState(() => _scheme = val),
            ),

            const SizedBox(height: 12),

            // 2. Payslip & Property Inputs Card
            ExpressiveSectionCard(
              title: AppStrings.tr('lppsaScheme', widget.lang),
              icon: Icons.account_balance_rounded,
              trailing: ExpressiveValueBadge(
                text: _scheme == 'skim1' ? '60% Max' : '50% Max',
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _salaryField(
                    AppStrings.tr('basicSalary', widget.lang),
                    _basicSalaryCtrl,
                  ),
                  _salaryField(
                    AppStrings.tr('fixedAllowances', widget.lang),
                    _allowancesCtrl,
                  ),
                  _salaryField(
                    AppStrings.tr('payslipDeductions', widget.lang),
                    _deductionsCtrl,
                  ),
                  const Divider(height: 24),
                  _salaryField(
                    AppStrings.tr('propertyPrice', widget.lang),
                    _priceCtrl,
                  ),
                  const SizedBox(height: 6),
                  ExpressiveStepperPill(
                    label: AppStrings.tr('applicantAge', widget.lang),
                    valueText: '$_borrowerAge yrs',
                    onDecrement: _borrowerAge > 20
                        ? () => setState(() => _borrowerAge--)
                        : null,
                    onIncrement: _borrowerAge < 65
                        ? () => setState(() => _borrowerAge++)
                        : null,
                    onValueTap: () => _pickAgeDirectly(context),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 3. LPPSA Expressive Eligibility Hero Card
            ExpressiveHeroCard(
              backgroundColor: bgContainerColor,
              borderColor: borderStrokeColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        res.isEligible
                            ? Icons.verified_rounded
                            : Icons.warning_amber_rounded,
                        color: statusIconColor,
                        size: 26,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          res.isEligible
                              ? AppStrings.tr('eligible', widget.lang)
                              : AppStrings.tr('ineligible', widget.lang),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: statusTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (res.rejectionReason != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      res.rejectionReason!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: statusDetailColor,
                      ),
                    ),
                  ],

                  Divider(height: 24, color: borderStrokeColor),

                  // Prominent Monthly Installment Display
                  Text(
                    AppStrings.tr('monthlyInstallment', widget.lang),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: statusTextColor.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        _fmt(res.monthlyInstallment),
                        style: ExpressiveTheme.tabular(
                          TextStyle(
                            fontSize: 34,
                            letterSpacing: -1.0,
                            fontWeight: FontWeight.w900,
                            color: statusIconColor,
                          ),
                        ),
                      ),
                      Text(
                        ' / ${AppStrings.tr('perMonth', widget.lang)}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: statusDetailColor.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  _infoRow(
                    AppStrings.tr('qualifyingIncome', widget.lang),
                    _fmt(res.qualifyingIncome),
                  ),
                  _infoRow(
                    '${AppStrings.tr('maxDeduction', widget.lang)} (${_scheme == 'skim1' ? '60%' : '50%'})',
                    _fmt(res.maxAllowableMonthlyDeduction),
                  ),
                  _infoRow(
                    AppStrings.tr('maxEligibleLoan', widget.lang),
                    _fmt(res.maxEligibleLoanAmount),
                  ),
                  _infoRow(
                    AppStrings.tr('maxTenure', widget.lang),
                    '${res.maxTenureYears} Years (4.0% Fixed)',
                  ),

                  const SizedBox(height: 12),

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
                            AppStrings.tr('netTakeHome', widget.lang),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _fmt(res.netTakeHomeAfterLoan),
                          style: ExpressiveTheme.tabular(
                            TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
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

            // 4. Actions
            ExpressiveShareActionGroup(
              whatsAppLabel: AppStrings.tr('shareWhatsApp', widget.lang),
              copyLabel: AppStrings.tr('copyLppsa', widget.lang),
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

  Widget _salaryField(String label, TextEditingController ctrl) {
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

  void _pickAgeDirectly(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  AppStrings.tr('applicantAge', widget.lang),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Divider(height: 1),
              SizedBox(
                height: 260,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: 46,
                  itemBuilder: (context, i) {
                    final age = 20 + i;
                    final isSelected = age == _borrowerAge;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: ListTile(
                        dense: true,
                        shape: const StadiumBorder(),
                        tileColor: isSelected ? cs.primaryContainer : null,
                        title: Text(
                          '$age yrs',
                          textAlign: TextAlign.center,
                          style: ExpressiveTheme.tabular(
                            TextStyle(
                              fontSize: 15,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: isSelected
                                  ? cs.onPrimaryContainer
                                  : cs.onSurface,
                            ),
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check_rounded,
                                color: cs.onPrimaryContainer)
                            : null,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _borrowerAge = age);
                          Navigator.pop(ctx);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: ExpressiveTheme.tabular(
              TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
