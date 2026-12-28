import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_client.dart';
import 'register_venue_wizard_screen.dart';

/// Mandatory Owner Onboarding Questions before uploading a court (asked when switching to Owner Mode)
class OwnerOnboardingScreen extends StatefulWidget {
  const OwnerOnboardingScreen({super.key});

  @override
  State<OwnerOnboardingScreen> createState() => _OwnerOnboardingScreenState();
}

class _OwnerOnboardingScreenState extends State<OwnerOnboardingScreen> {
  final _ownerNameCtrl = TextEditingController(
    text: CourtBookApi.instance.userName == 'Guest Player' ? '' : CourtBookApi.instance.userName,
  );
  final _businessNameCtrl = TextEditingController();
  final _courtsCtrl = TextEditingController(text: '2');
  final _payoutNoCtrl = TextEditingController();
  final _payoutTitleCtrl = TextEditingController();
  final _payoutOtpCtrl = TextEditingController();

  String _city = CourtBookApi.instance.userCity;
  String _sport = 'Indoor Cricket';
  bool _hasManager = true;
  String _payoutType = 'JazzCash';
  bool _otpSent = false;
  bool _payoutVerified = CourtBookApi.instance.payoutOtpVerified;
  bool _saving = false;

  @override
  void dispose() {
    _ownerNameCtrl.dispose();
    _businessNameCtrl.dispose();
    _courtsCtrl.dispose();
    _payoutNoCtrl.dispose();
    _payoutTitleCtrl.dispose();
    _payoutOtpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendPayoutOtp() async {
    if (_ownerNameCtrl.text.trim().length < 2) {
      _msg('Please enter your Owner Full Name first.');
      return;
    }
    if (_payoutNoCtrl.text.trim().length < 8 || _payoutTitleCtrl.text.trim().isEmpty) {
      _msg('Please enter your Payout Account Number & Title.');
      return;
    }
    setState(() => _saving = true);
    // Ensure user account is upgraded to 'owner' in Supabase first
    final up = await CourtBookApi.instance.upgradeToOwner(
      fullName: _ownerNameCtrl.text.trim(),
      city: _city,
    );
    if (!up.ok) {
      if (!mounted) return;
      setState(() => _saving = false);
      _msg(up.error ?? 'Could not switch account to Owner Mode.');
      return;
    }
    final res = await CourtBookApi.instance.requestPayoutOtp(
      payoutType: _payoutType,
      payoutAccountNo: _payoutNoCtrl.text.trim(),
      payoutTitle: _payoutTitleCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (res.ok) {
        _otpSent = true;
        if (res.devHint != null) _payoutOtpCtrl.text = res.devHint!;
      }
    });
    _msg(res.ok ? 'Payout OTP sent! (Dev code: ${res.devHint ?? "654321"})' : (res.error ?? 'Failed'));
  }

  Future<void> _verifyPayoutOtp() async {
    setState(() => _saving = true);
    final res = await CourtBookApi.instance.verifyPayoutOtp(_payoutOtpCtrl.text.trim());
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (res.ok) _payoutVerified = true;
    });
    _msg(res.ok ? 'Payout Account Verified! You can now upload your court.' : (res.error ?? 'Invalid OTP'));
  }

  Future<void> _continueToUpload() async {
    if (_ownerNameCtrl.text.trim().length < 2 || _businessNameCtrl.text.trim().length < 2) {
      _msg('Please enter Owner Name and Court / Arena Name.');
      return;
    }
    if (!_payoutVerified) {
      _msg('Please verify your Payout Account via OTP before uploading your court.');
      return;
    }
    setState(() => _saving = true);
    await CourtBookApi.instance.upgradeToOwner(
      fullName: _ownerNameCtrl.text.trim(),
      city: _city,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    CourtBookApi.instance.ownerOnboardingCompleted = true;

    final uploaded = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterVenueWizardScreen(
          initialOwnerName: _ownerNameCtrl.text.trim(),
          initialVenueName: _businessNameCtrl.text.trim(),
          initialCity: _city,
          initialSport: _sport,
          initialCourts: _courtsCtrl.text.trim(),
        ),
      ),
    );
    if (!mounted) return;
    Navigator.pop(context, uploaded == true);
  }

  void _msg(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Court Owner Setup')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary),
            ),
            child: const Text(
              'Before uploading your court (100% FREE forever), please answer these quick owner questions. Your request will be sent to the CourtBook Web Admin Portal for approval.',
              style: TextStyle(color: AppColors.lime, fontSize: 13, height: 1.4),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _ownerNameCtrl,
            decoration: const InputDecoration(labelText: '1. Owner Full Name *'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _businessNameCtrl,
            decoration: const InputDecoration(labelText: '2. Ground / Indoor Arena Name *'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _city,
            dropdownColor: AppColors.surface,
            decoration: const InputDecoration(labelText: '3. Your City *'),
            items: const ['Lahore', 'Karachi', 'Islamabad', 'Rawalpindi', 'Faisalabad', 'Multan', 'Peshawar']
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _city = v ?? 'Lahore'),
          ),
          const SizedBox(height: 12),
          const Text('4. Primary Sport *', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: ['Indoor Cricket', 'Badminton', 'Basketball', 'Futsal'].map((s) {
              final sel = _sport == s;
              return ChoiceChip(
                label: Text(s),
                selected: sel,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface2,
                labelStyle: TextStyle(
                  color: sel ? AppColors.background : Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _sport = s),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _courtsCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: '5. How many courts / nets do you have? *'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('6. Do you have a Site Manager at the ground?'),
            subtitle: const Text(
              'Multi-device login lets you view insights from home while your manager handles bookings at the court.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            activeThumbColor: AppColors.primary,
            value: _hasManager,
            onChanged: (v) => setState(() => _hasManager = v),
          ),
          const Divider(height: 24),
          const Text(
            '7. Verify Payout Account (Required for "Pay Fee" Button) *',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['JazzCash', 'Easypaisa', 'Raast', 'Bank'].map((m) {
              final sel = _payoutType == m;
              return ChoiceChip(
                label: Text(m),
                selected: sel,
                selectedColor: AppColors.amber,
                backgroundColor: AppColors.surface2,
                labelStyle: TextStyle(
                  color: sel ? AppColors.background : Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _payoutType = m),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _payoutNoCtrl,
            decoration: InputDecoration(labelText: '$_payoutType Account / IBAN Number *'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _payoutTitleCtrl,
            decoration: const InputDecoration(labelText: 'Account Title (Matches Owner CNIC) *'),
          ),
          const SizedBox(height: 12),
          if (!_payoutVerified) ...[
            if (!_otpSent)
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.blue, foregroundColor: Colors.white),
                onPressed: _saving ? null : _sendPayoutOtp,
                child: Text(_saving ? 'Sending...' : 'Send Payout Verification OTP'),
              )
            else ...[
              TextField(
                controller: _payoutOtpCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(labelText: 'Enter 6-Digit Payout OTP'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.blue, foregroundColor: Colors.white),
                onPressed: _saving ? null : _verifyPayoutOtp,
                child: Text(_saving ? 'Verifying...' : 'Verify Payout Account OTP'),
              ),
            ],
          ] else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified_rounded, color: AppColors.primary),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payout Account OTP Verified!',
                      style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: _saving ? null : _continueToUpload,
            icon: const Icon(Icons.upload_rounded),
            label: const Text('Continue to Upload My Court (FREE)'),
          ),
        ],
      ),
    );
  }
}
