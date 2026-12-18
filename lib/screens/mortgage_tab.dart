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

class MortgageTab extends StatefulWidget {
  final String lang;
  final AgentProfile? agentProfile;
  final TabShareBridge? shareBridge;

  const MortgageTab({
    super.key,
    required this.lang,
    this.agentProfile,
    this.shareBridge,
  });

  @override
  State<MortgageTab> createState() => _MortgageTabState();
}

class _MortgageTabState extends State<MortgageTab>
    with AutomaticKeepAliveClientMixin {
  final _curr = NumberFormat('#,##0', 'en_US');

  // Mode: Pre/New Launch vs Subsale
  PropertyCategory _category = PropertyCategory.newLaunch;

  // Property Inputs
  final _priceController = TextEditingController(text: '500,000');
  double _price = 500000;
  double _downPaymentPercent = 10;
  int _tenureYears = 35;
  double _interestRate = 4.00;
  bool _isFirstHome = true;

  // New Launch Developer Package Controls
  double _developerDiscountPercent = 0.0;
  bool _freeSpaLegal = true;
  bool _freeSpaMot = true;
  bool _freeLoanLegal = true;
  bool _freeLoanStampDuty = true;
  bool _financeLoanDoc = false;

  // Subsale Controls
  bool _financeValuation = false;

  // Insurance & Takaful Controls (MRTT / MLTT / LTHT)
  bool _includeInsurance = false;
  bool _financeMrtt = true;
  bool _isCustomMrtt = false;
  final _customMrttController = TextEditingController();
  final _coverageRemarkController = TextEditingController();
  String _insuranceType = 'MRTT';
  int _borrowerAge = 30;

  // LTHT Fire Insurance
  bool _financeLtht = false;
  final _customLthtController = TextEditingController();

  // Investment & Rental Metrics ("Other")
  final _areaSqftController = TextEditingController();
  final _rentalController = TextEditingController();
  final _utilitiesController = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _priceController.addListener(_onPriceChanged);
  }

  @override
  void dispose() {
    _priceController.dispose();
    _customMrttController.dispose();
    _coverageRemarkController.dispose();
    _customLthtController.dispose();
    _areaSqftController.dispose();
    _rentalController.dispose();
    _utilitiesController.dispose();
    super.dispose();
  }

  void _onPriceChanged() {
    final clean = _priceController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final val = double.tryParse(clean) ?? 0;
    if (val != _price) {
      setState(() {
        _price = val;
      });
    }
  }

  void _addPrice(double delta) {
    HapticFeedback.lightImpact();
    final newPrice = (_price + delta).clamp(10000, 20000000).toDouble();
    _priceController.text = _curr.format(newPrice.round());
  }

  MortgageResult get _result {
    final customMrtt = _isCustomMrtt
        ? double.tryParse(
            _customMrttController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
          )
        : null;
    final customLtht = double.tryParse(
      _customLthtController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    final areaSqft = double.tryParse(
      _areaSqftController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    final monthlyRental = double.tryParse(
      _rentalController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    final monthlyUtilities = double.tryParse(
      _utilitiesController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
    );

    return CalculatorEngine.calculateMortgage(
      propertyPrice: _price,
      category: _category,
      downPaymentPercent: _downPaymentPercent,
      interestRateAnnual: _interestRate,
      tenureYears: _tenureYears,
      isFirstHomeBuyer: _isFirstHome,
      borrowerAge: _borrowerAge,
      developerDiscountPercent: _developerDiscountPercent,
      freeSpaLegal: _category == PropertyCategory.newLaunch && _freeSpaLegal,
      freeSpaMot: _category == PropertyCategory.newLaunch && _freeSpaMot,
      freeLoanLegal: _category == PropertyCategory.newLaunch && _freeLoanLegal,
      freeLoanStampDuty:
          _category == PropertyCategory.newLaunch && _freeLoanStampDuty,
      financeLoanDoc: _financeLoanDoc,
      financeValuation:
          _category == PropertyCategory.subsale && _financeValuation,
      includeInsurance: _includeInsurance,
      includeMrtt: _includeInsurance,
      includeFireInsurance: customLtht != null && customLtht > 0,
      financeMrtt: _financeMrtt,
      customMrttAmount: customMrtt,
      customLthtAmount: customLtht,
      financeLtht: _financeLtht,
      insuranceType: _insuranceType,
      insuranceCoverageRemark: _coverageRemarkController.text.trim(),
      areaSqft: areaSqft,
      monthlyRental: monthlyRental,
      monthlyUtilities: monthlyUtilities,
    );
  }

  String _fmt(double val) => 'RM ${_curr.format(val.round())}';

  void _shareWhatsApp(MortgageResult res) {
    final text = ShareService.formatMortgageWhatsApp(
      res: res,
      lang: widget.lang,
      agent: widget.agentProfile,
    );
    ShareService.launchWhatsApp(text);
  }

  void _copyQuotation(MortgageResult res) {
    final text = ShareService.formatMortgageWhatsApp(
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
    final res = _result;

    widget.shareBridge?.onShareWhatsApp = () => _shareWhatsApp(_result);
    widget.shareBridge?.onCopy = () => _copyQuotation(_result);
    widget.shareBridge?.copyLabel = AppStrings.tr('copyQuotation', widget.lang);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Expressive Pill Switch: Pre/New Launch vs Subsale
            _buildCategorySelector(),

            const SizedBox(height: 12),

            // 2. Property Price Card
            _buildPriceCard(theme),

            const SizedBox(height: 12),

            // 3. Financing Terms Card (Tenure, Rate & Presets)
            _buildFinancingTermsCard(theme),

            const SizedBox(height: 12),

            // 4. Down Payment & Loan Margin Card
            _buildDownpaymentCard(theme, res),

            const SizedBox(height: 12),

            // 5. Developer Freebies or Subsale Package Card
            _buildPackageTogglesCard(theme),

            const SizedBox(height: 12),

            // 6. Insurance & Takaful (CLTT / MRTT / LTHT) Card
            _buildInsuranceCard(theme, res),

            const SizedBox(height: 12),

            // 7. Property & Investment Metrics ("Other" section)
            _buildInvestmentMetricsCard(theme, res),

            const SizedBox(height: 16),

            // 8. Results Hero Card (Real-World Bank LO Presentation)
            _buildResultsCard(theme, res),

            const SizedBox(height: 16),

            // 9. Actions (Share Approval & Copy Quotation)
            ExpressiveShareActionGroup(
              whatsAppLabel: AppStrings.tr('shareWhatsApp', widget.lang),
              copyLabel: AppStrings.tr('copyQuotation', widget.lang),
              onShareWhatsApp: () => _shareWhatsApp(res),
              onCopy: () => _copyQuotation(res),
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

  // --- WIDGET BUILDERS ---

  Widget _buildCategorySelector() {
    return ExpressiveSegmentedPill<PropertyCategory>(
      options: [
        ExpressivePillOption(
          value: PropertyCategory.newLaunch,
          label: AppStrings.tr('preNewLaunch', widget.lang),
          icon: Icons.apartment_rounded,
        ),
        ExpressivePillOption(
          value: PropertyCategory.subsale,
          label: AppStrings.tr('subsale', widget.lang),
          icon: Icons.home_work_rounded,
        ),
      ],
      selected: _category,
      onChanged: (cat) {
        setState(() {
          _category = cat;
          final isNew = cat == PropertyCategory.newLaunch;
          _freeSpaLegal = isNew;
          _freeSpaMot = isNew;
          _freeLoanLegal = isNew;
          _freeLoanStampDuty = isNew;
        });
      },
    );
  }

  Widget _buildPriceCard(ThemeData theme) {
    final cs = theme.colorScheme;
    return ExpressiveSectionCard(
      title: AppStrings.tr('propertyPrice', widget.lang),
      icon: Icons.sell_rounded,
      trailing: ExpressiveValueBadge(
        text: _category == PropertyCategory.newLaunch
            ? 'SPA Price'
            : 'Subsale Price',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsSeparatorInputFormatter()],
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            style: ExpressiveTheme.tabular(
              const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.6,
              ),
            ),
            decoration: InputDecoration(
              prefixText: 'RM ',
              prefixStyle: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: cs.primary,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _stepperButton('+RM 10k', () => _addPrice(10000)),
              _stepperButton('+RM 50k', () => _addPrice(50000)),
              _stepperButton('+RM 100k', () => _addPrice(100000)),
              _stepperButton('+RM 500k', () => _addPrice(500000)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFinancingTermsCard(ThemeData theme) {
    return ExpressiveSectionCard(
      title: widget.lang == 'bm' ? 'Terma Pembiayaan' : 'Financing Terms',
      icon: Icons.tune_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tenure Slider
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  AppStrings.tr('tenure', widget.lang),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ExpressiveValueBadge(
                text:
                    '$_tenureYears ${AppStrings.tr('perYear', widget.lang)} (${_tenureYears * 12} ${AppStrings.tr('perMonth', widget.lang)})',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Slider(
            value: _tenureYears.toDouble(),
            min: 5,
            max: 35,
            divisions: 30,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              setState(() => _tenureYears = val.round());
            },
          ),

          const SizedBox(height: 10),

          // Interest / Profit Rate
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  AppStrings.tr('interestRate', widget.lang),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ExpressiveValueBadge(
                text: '${_interestRate.toStringAsFixed(2)}% p.a.',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Slider(
            value: _interestRate,
            min: 2.5,
            max: 7.0,
            divisions: 90,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              setState(
                () => _interestRate = double.parse(val.toStringAsFixed(2)),
              );
            },
          ),

          // Bank Presets
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _rateChip('Maybank 4.55%', 4.55),
                _rateChip('CIMB 4.20%', 4.20),
                _rateChip('Public 4.15%', 4.15),
                _rateChip('RHB 4.25%', 4.25),
                _rateChip('HLB 4.10%', 4.10),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rateChip(String label, double rate) {
    final isSelected = (_interestRate - rate).abs() < 0.01;
    final cs = Theme.of(context).colorScheme;
    return ChoiceChip(
      showCheckmark: false,
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
          color: isSelected ? cs.onPrimaryContainer : cs.onSurface,
        ),
      ),
      selected: isSelected,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => _interestRate = rate);
      },
      selectedColor: cs.primaryContainer,
      side: BorderSide(
        color: isSelected
            ? cs.primary
            : cs.outlineVariant.withValues(alpha: 0.65),
        width: isSelected ? 1.5 : 1.0,
      ),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildDownpaymentCard(ThemeData theme, MortgageResult res) {
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return ExpressiveSectionCard(
      title: AppStrings.tr('downPayment', widget.lang),
      icon: Icons.pie_chart_rounded,
      trailing: ExpressiveValueBadge(
        text: '${_downPaymentPercent.toInt()}% (${_fmt(res.downPaymentAmount)})',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick Loan Margin Chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _marginChip('100% Loan (0% Dep)', 0.0),
              _marginChip('90% Loan (10% Dep)', 10.0),
              _marginChip('85% Loan (15% Dep)', 15.0),
              _marginChip('80% Loan (20% Dep)', 20.0),
            ],
          ),

          const SizedBox(height: 6),

          Slider(
            value: _downPaymentPercent,
            min: 0,
            max: 30,
            divisions: 30,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              setState(() => _downPaymentPercent = val.roundToDouble());
            },
          ),

          // Developer Discount / Rebate (In Pre/New Launch Mode)
          AnimatedSize(
            duration: ExpressiveMotion.medium,
            curve: ExpressiveMotion.spatialDefault,
            child: _category == PropertyCategory.newLaunch
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              AppStrings.tr('developerDiscount', widget.lang),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ExpressiveValueBadge(
                            text:
                                '${_developerDiscountPercent.toInt()}% (-${_fmt(res.developerDiscountAmount)})',
                            backgroundColor: isDark
                                ? const Color(0xFF064E3B)
                                : const Color(0xFFDCFCE7),
                            foregroundColor: isDark
                                ? const Color(0xFF86EFAC)
                                : const Color(0xFF14532D),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Slider(
                        value: _developerDiscountPercent,
                        min: 0,
                        max: 15,
                        divisions: 15,
                        activeColor: isDark
                            ? const Color(0xFF34D399)
                            : const Color(0xFF15803D),
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          setState(
                            () =>
                                _developerDiscountPercent = val.roundToDouble(),
                          );
                        },
                      ),
                      if (_developerDiscountPercent > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            'Nett Purchase Price: ${_fmt(res.netPurchasePrice)}',
                            style: ExpressiveTheme.tabular(
                              TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _marginChip(String label, double dpPercent) {
    final isSelected = (_downPaymentPercent - dpPercent).abs() < 0.1;
    final cs = Theme.of(context).colorScheme;
    return ChoiceChip(
      showCheckmark: false,
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
          color: isSelected ? cs.onPrimaryContainer : cs.onSurface,
        ),
      ),
      selected: isSelected,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => _downPaymentPercent = dpPercent);
      },
      selectedColor: cs.primaryContainer,
      side: BorderSide(
        color: isSelected
            ? cs.primary
            : cs.outlineVariant.withValues(alpha: 0.65),
        width: isSelected ? 1.5 : 1.0,
      ),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildPackageTogglesCard(ThemeData theme) {
    final isNewLaunch = _category == PropertyCategory.newLaunch;
    return ExpressiveSectionCard(
      title: isNewLaunch
          ? 'Developer Package & Freebies'
          : 'Subsale Package & Waivers',
      icon: isNewLaunch
          ? Icons.card_giftcard_rounded
          : Icons.real_estate_agent_rounded,
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 12),
      child: AnimatedSwitcher(
        duration: ExpressiveMotion.fast,
        child: isNewLaunch
            ? Column(
                key: const ValueKey('newLaunchPkg'),
                children: [
                  _switchRow(
                    AppStrings.tr('freeSpaLegal', widget.lang),
                    _freeSpaLegal,
                    (v) => setState(() => _freeSpaLegal = v),
                  ),
                  _switchRow(
                    AppStrings.tr('freeSpaMot', widget.lang),
                    _freeSpaMot,
                    (v) => setState(() => _freeSpaMot = v),
                  ),
                  _switchRow(
                    AppStrings.tr('freeLoanLegal', widget.lang),
                    _freeLoanLegal,
                    (v) => setState(() => _freeLoanLegal = v),
                  ),
                  _switchRow(
                    AppStrings.tr('freeLoanStampDuty', widget.lang),
                    _freeLoanStampDuty,
                    (v) => setState(() => _freeLoanStampDuty = v),
                  ),
                  _switchRow(
                    AppStrings.tr('financeLoanDoc', widget.lang),
                    _financeLoanDoc,
                    (v) => setState(() => _financeLoanDoc = v),
                  ),
                ],
              )
            : Column(
                key: const ValueKey('subsalePkg'),
                children: [
                  _switchRow(
                    AppStrings.tr('financeLoanDocValuation', widget.lang),
                    _financeValuation,
                    (v) => setState(() => _financeValuation = v),
                  ),
                  _switchRow(
                    AppStrings.tr('firstHome', widget.lang),
                    _isFirstHome,
                    (v) => setState(() => _isFirstHome = v),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _switchRow(String title, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInsuranceCard(ThemeData theme, MortgageResult res) {
    final cs = theme.colorScheme;
    return ExpressiveSectionCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.shield_rounded,
                  size: 18,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppStrings.tr('insuranceOptions', widget.lang),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Switch(
                value: _includeInsurance,
                onChanged: (v) {
                  HapticFeedback.lightImpact();
                  setState(() => _includeInsurance = v);
                },
              ),
            ],
          ),
          AnimatedSize(
            duration: ExpressiveMotion.medium,
            curve: ExpressiveMotion.spatialDefault,
            child: _includeInsurance
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Divider(height: 22),

                      // 1. Takaful Type Pill Toggle
                      ExpressiveSegmentedPill<String>(
                        height: 42,
                        options: const [
                          ExpressivePillOption(value: 'CLTT', label: 'CLTT'),
                          ExpressivePillOption(value: 'MRTT', label: 'MRTT'),
                          ExpressivePillOption(value: 'MRTA', label: 'MRTA'),
                        ],
                        selected: _insuranceType,
                        onChanged: (v) => setState(() => _insuranceType = v),
                      ),

                      const SizedBox(height: 10),

                      // 2. Calculation Mode Pill Toggle
                      ExpressiveSegmentedPill<bool>(
                        height: 42,
                        options: const [
                          ExpressivePillOption(
                            value: true,
                            label: 'Exact Quote (RM)',
                          ),
                          ExpressivePillOption(
                            value: false,
                            label: 'Auto-Estimate',
                          ),
                        ],
                        selected: _isCustomMrtt,
                        onChanged: (v) => setState(() => _isCustomMrtt = v),
                      ),

                      const SizedBox(height: 14),

                      if (_isCustomMrtt) ...[
                        TextField(
                          controller: _customMrttController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandsSeparatorInputFormatter()],
                          decoration: InputDecoration(
                            labelText: '$_insuranceType Contribution (RM)',
                            prefixText: 'RM ',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _coverageRemarkController,
                          decoration: InputDecoration(
                            labelText:
                                AppStrings.tr('coverageRemark', widget.lang),
                            hintText: 'e.g. Cover 50% seorang up to 35 years',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ] else ...[
                        ExpressiveStepperPill(
                          label: AppStrings.tr('applicantAge', widget.lang),
                          valueText: '$_borrowerAge yrs',
                          onDecrement: _borrowerAge > 20
                              ? () => setState(() => _borrowerAge--)
                              : null,
                          onIncrement: _borrowerAge < 65
                              ? () => setState(() => _borrowerAge++)
                              : null,
                        ),
                      ],

                      const SizedBox(height: 14),

                      // 3. Clean Financed Switch Tile
                      Container(
                        decoration: BoxDecoration(
                          color: cs.primaryContainer.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          title: Text(
                            'Finance $_insuranceType into Loan',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            _financeMrtt
                                ? 'Included in loan installment (RM0 upfront cash at SPA)'
                                : 'Paid as cash at SPA signing',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          value: _financeMrtt,
                          onChanged: (v) {
                            HapticFeedback.selectionClick();
                            setState(() => _financeMrtt = v);
                          },
                        ),
                      ),

                      const SizedBox(height: 8),

                      // 4. Clean Expandable LTHT Fire Takaful (Lump-Sum)
                      Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding:
                              const EdgeInsets.symmetric(horizontal: 4),
                          childrenPadding:
                              const EdgeInsets.symmetric(vertical: 8),
                          leading: Icon(
                            Icons.local_fire_department_rounded,
                            size: 20,
                            color: cs.primary,
                          ),
                          title: const Text(
                            'LTHT Fire Takaful (Optional)',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            _customLthtController.text.isNotEmpty &&
                                    _customLthtController.text != '0'
                                ? 'RM ${_customLthtController.text} (${_financeLtht ? 'Financed' : 'Cash'})'
                                : 'Add lump-sum fire takaful (e.g. Bank Islam)',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          children: [
                            TextField(
                              controller: _customLthtController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                ThousandsSeparatorInputFormatter()
                              ],
                              decoration: const InputDecoration(
                                labelText: 'LTHT Fire Takaful Amount (RM)',
                                hintText: 'e.g. 7,015',
                                prefixText: 'RM ',
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 6),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Finance LTHT into Loan',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: const Text(
                                'Adds into Total Loan amount',
                                style: TextStyle(fontSize: 11.5),
                              ),
                              value: _financeLtht,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                setState(() => _financeLtht = v);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildInvestmentMetricsCard(ThemeData theme, MortgageResult res) {
    final cs = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(ExpressiveRadii.card),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ExpressiveRadii.card),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          shape: const Border(),
          collapsedShape: const Border(),
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: cs.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.analytics_rounded,
              size: 18,
              color: cs.onSecondaryContainer,
            ),
          ),
          title: Text(
            AppStrings.tr('otherSection', widget.lang),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              letterSpacing: -0.2,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _areaSqftController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: AppStrings.tr('areaSqft', widget.lang),
                      hintText: 'e.g. 850',
                      suffixText: 'sqft',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _rentalController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText:
                          AppStrings.tr('monthlyRentalIncome', widget.lang),
                      hintText: 'e.g. 1,600',
                      prefixText: 'RM ',
                      suffixText: '/ mo',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _utilitiesController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText:
                          AppStrings.tr('monthlyUtilitiesFees', widget.lang),
                      hintText: 'e.g. 200',
                      prefixText: 'RM ',
                      suffixText: '/ mo',
                    ),
                  ),
                  if (res.pricePsf != null ||
                      res.rentalYield != null ||
                      res.netCashflow != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          if (res.pricePsf != null)
                            _metricRow(
                              AppStrings.tr('pricePsf', widget.lang),
                              'RM ${res.pricePsf!.toStringAsFixed(1)} / sqft',
                            ),
                          if (res.rentalYield != null)
                            _metricRow(
                              AppStrings.tr('rentalYield', widget.lang),
                              '${res.rentalYield!.toStringAsFixed(2)}%',
                            ),
                          if (res.netCashflow != null)
                            _metricRow(
                              AppStrings.tr('netCashflow', widget.lang),
                              _fmt(res.netCashflow!),
                              res.netCashflow! >= 0 ? '+ Positive' : '- Deficit',
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsCard(ThemeData theme, MortgageResult res) {
    final cs = theme.colorScheme;
    return ExpressiveHeroCard(
      backgroundColor: cs.primaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.tr('monthlyInstallment', widget.lang),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: cs.onPrimaryContainer.withValues(alpha: 0.85),
                ),
              ),
              ExpressiveValueBadge(
                text:
                    '${_interestRate.toStringAsFixed(2)}% • $_tenureYears ${widget.lang == 'bm' ? 'thn' : 'yrs'}',
                backgroundColor: cs.primary.withValues(alpha: 0.14),
                foregroundColor: cs.onPrimaryContainer,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  _fmt(res.monthlyInstallmentWithInsurance),
                  style: ExpressiveTheme.tabular(
                    TextStyle(
                      fontSize: 38,
                      height: 1.05,
                      letterSpacing: -1.1,
                      fontWeight: FontWeight.w900,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
              Text(
                ' / ${AppStrings.tr('perMonth', widget.lang)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: cs.onPrimaryContainer.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),

          Divider(
            height: 26,
            color: cs.onPrimaryContainer.withValues(alpha: 0.18),
          ),

          // FORMULA SUMMARY BREAKDOWN
          _breakdownRow(
            widget.lang == 'bm' ? 'Harga Hartanah (SPA)' : 'SPA Property Price',
            _fmt(res.propertyPrice),
          ),
          if (res.developerDiscountAmount > 0)
            _breakdownRow(
              widget.lang == 'bm'
                  ? 'Rebat Pemaju (${res.developerDiscountPercent.toInt()}%)'
                  : 'Developer Rebate (${res.developerDiscountPercent.toInt()}%)',
              '-${_fmt(res.developerDiscountAmount)}',
            ),
          _breakdownRow(
            widget.lang == 'bm'
                ? 'Margin Pinjaman ${res.downPaymentPercent == 0 ? "100%" : "${(100 - res.downPaymentPercent).toInt()}%"}'
                : '${res.downPaymentPercent == 0 ? "100%" : "${(100 - res.downPaymentPercent).toInt()}%"} Loan Margin',
            _fmt(res.loanAmount),
          ),
          if (res.clttMrttAmount > 0 && res.clttMrttFinanced)
            _breakdownRow(
              '${res.insuranceType} Contribution',
              '+${_fmt(res.clttMrttAmount)}',
              widget.lang == 'bm' ? 'Dimasukkan' : 'Financed',
            ),
          if (res.lthtFireAmount > 0 && res.lthtFireFinanced)
            _breakdownRow(
              widget.lang == 'bm' ? 'LTHT Kebakaran' : 'LTHT Fire Takaful',
              '+${_fmt(res.lthtFireAmount)}',
              widget.lang == 'bm' ? 'Dimasukkan' : 'Financed',
            ),

          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: cs.onPrimaryContainer.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    AppStrings.tr('totalFinancedLoan', widget.lang),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _fmt(res.totalFinancedLoan),
                  style: ExpressiveTheme.tabular(
                    TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(
            height: 22,
            color: cs.onPrimaryContainer.withValues(alpha: 0.18),
          ),

          // Entry Cost Cash Breakdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  AppStrings.tr('entryCost', widget.lang),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _fmt(res.totalUpfrontWithInsurance),
                style: ExpressiveTheme.tabular(
                  TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _breakdownRow(
            widget.lang == 'bm' ? 'Deposit Tunai Bersih' : 'Cash Downpayment',
            _fmt(max(0.0, res.downPaymentAmount - res.developerDiscountAmount)),
          ),
          _breakdownRow(
            widget.lang == 'bm' ? 'Yuran Guaman SPA' : 'SPA Legal Fee',
            res.freeSpaLegal ? 'RM 0' : _fmt(res.legalFees),
            res.freeSpaLegal ? (widget.lang == 'bm' ? 'Percuma' : 'Free') : null,
          ),
          _breakdownRow(
            widget.lang == 'bm' ? 'Duti Setem MOT' : 'SPA Stamp Duty (MOT)',
            res.freeSpaMot ? 'RM 0' : _fmt(res.stampDuty),
            res.freeSpaMot ? (widget.lang == 'bm' ? 'Percuma' : 'Free') : null,
          ),
          _breakdownRow(
            widget.lang == 'bm'
                ? 'Guaman & Duti Pinjaman'
                : 'Loan Legal & Stamp Duty',
            (res.freeLoanLegal || res.financeLoanDoc)
                ? 'RM 0'
                : _fmt(res.loanLegalFees + res.loanStampDuty),
            res.financeLoanDoc
                ? (widget.lang == 'bm' ? 'Dimasukkan' : 'Financed')
                : (res.freeLoanLegal
                    ? (widget.lang == 'bm' ? 'Percuma' : 'Free')
                    : null),
          ),
          _breakdownRow(
            widget.lang == 'bm' ? 'Yuran Penilaian' : 'Valuation Fee',
            (res.financeValuation || res.category == PropertyCategory.newLaunch)
                ? 'RM 0'
                : _fmt(res.valuationFee),
            res.financeValuation
                ? (widget.lang == 'bm' ? 'Dimasukkan' : 'Financed')
                : (res.category == PropertyCategory.newLaunch
                    ? (widget.lang == 'bm' ? 'Percuma' : 'Free')
                    : null),
          ),
          if (res.clttMrttAmount > 0 && !res.clttMrttFinanced)
            _breakdownRow(
              '${res.insuranceType} Contribution',
              _fmt(res.clttMrttAmount),
            ),
          if (res.lthtFireAmount > 0 && !res.lthtFireFinanced)
            _breakdownRow(
              widget.lang == 'bm' ? 'LTHT Kebakaran' : 'LTHT Fire Takaful',
              _fmt(res.lthtFireAmount),
            ),

          Divider(
            height: 22,
            color: cs.onPrimaryContainer.withValues(alpha: 0.18),
          ),

          // Min Recommended Income
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  AppStrings.tr('recommendedIncome', widget.lang),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: cs.onPrimaryContainer.withValues(alpha: 0.86),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _fmt(res.recommendedIncome),
                style: ExpressiveTheme.tabular(
                  TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepperButton(String label, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: cs.onSecondaryContainer,
        ),
      ),
      backgroundColor: cs.secondaryContainer.withValues(alpha: 0.72),
      side: BorderSide.none,
      shape: const StadiumBorder(),
      onPressed: onTap,
    );
  }

  Widget _breakdownRow(String label, String value, [String? sub]) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: cs.onPrimaryContainer.withValues(alpha: 0.88),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              if (sub != null) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF064E3B)
                        : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF059669)
                          : const Color(0xFF86EFAC),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    sub,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark
                          ? const Color(0xFF86EFAC)
                          : const Color(0xFF14532D),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                value,
                style: ExpressiveTheme.tabular(
                  TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricRow(String label, String value, [String? sub]) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              if (sub != null) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF064E3B)
                        : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
                  ),
                  child: Text(
                    sub,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark
                          ? const Color(0xFF86EFAC)
                          : const Color(0xFF14532D),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                value,
                style: ExpressiveTheme.tabular(
                  TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
