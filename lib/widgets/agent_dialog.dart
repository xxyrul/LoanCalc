import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/calculator_models.dart';
import '../i18n/app_strings.dart';
import '../theme/expressive_theme.dart';

class AgentDialog extends StatefulWidget {
  final String lang;
  final AgentProfile currentProfile;
  final ValueChanged<AgentProfile> onSaved;

  const AgentDialog({
    super.key,
    required this.lang,
    required this.currentProfile,
    required this.onSaved,
  });

  @override
  State<AgentDialog> createState() => _AgentDialogState();
}

class _AgentDialogState extends State<AgentDialog> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _agencyController;
  late TextEditingController _renController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentProfile.name);
    _phoneController = TextEditingController(text: widget.currentProfile.phone);
    _agencyController =
        TextEditingController(text: widget.currentProfile.agency);
    _renController =
        TextEditingController(text: widget.currentProfile.renNumber);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _agencyController.dispose();
    _renController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    HapticFeedback.mediumImpact();
    final updated = AgentProfile(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      agency: _agencyController.text.trim(),
      renNumber: _renController.text.trim(),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('agent_profile', jsonEncode(updated.toJson()));

    widget.onSaved(updated);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ExpressiveRadii.hero),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      title: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.badge_rounded,
              color: cs.onPrimaryContainer,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.tr('agentSettings', widget.lang),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: AppStrings.tr('agentName', widget.lang),
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: AppStrings.tr('agentPhone', widget.lang),
                prefixIcon: const Icon(Icons.phone_outlined),
                hintText: '012-345 6789',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _agencyController,
              decoration: InputDecoration(
                labelText: AppStrings.tr('agentAgency', widget.lang),
                prefixIcon: const Icon(Icons.business_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _renController,
              decoration: InputDecoration(
                labelText: AppStrings.tr('agentRen', widget.lang),
                prefixIcon: const Icon(Icons.confirmation_number_outlined),
                hintText: 'REN 12345',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppStrings.tr('close', widget.lang)),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          onPressed: _save,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(AppStrings.tr('save', widget.lang)),
        ),
      ],
    );
  }
}
