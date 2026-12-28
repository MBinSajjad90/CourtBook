import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_client.dart';
import '../discovery/home_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController(text: '3001234567');
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String _role = 'player';
  String _city = 'Lahore';
  String? _otpHint;

  Future<void> _sendOtp() async {
    final raw = _phoneCtrl.text.trim();
    if (raw.length < 10) return;
    setState(() => _loading = true);
    final hint = await CourtBookApi.instance.requestOtp('+92$raw');
    if (!mounted) return;
    setState(() {
      _loading = false;
      _otpSent = true;
      _otpHint = hint;
      _otpCtrl.text = hint ?? '123456';
    });
  }

  Future<void> _verifyAndContinue() async {
    setState(() => _loading = true);
    final ok = await CourtBookApi.instance.verifyOtp(
      phone: '+92${_phoneCtrl.text.trim()}',
      code: _otpCtrl.text.trim(),
      role: _role,
      city: _city,
      deviceLabel: _role == 'owner' ? 'Owner Phone' : 'Player Phone',
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid OTP. Use 123456 in dev mode.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign In with Mobile OTP')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('How will you use CourtBook?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _roleCard('player', 'Player', 'Find & book courts', Icons.sports_cricket_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _roleCard('owner', 'Court Owner', 'List court FREE', Icons.storefront_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text('City', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _city,
            dropdownColor: AppColors.surface,
            items: const ['Lahore', 'Karachi', 'Islamabad', 'Rawalpindi', 'Faisalabad', 'Multan', 'Peshawar']
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _city = v ?? 'Lahore'),
          ),
          const SizedBox(height: 18),
          const Text('Mobile Number (+92)', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('+92', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(hintText: '3001234567'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!_otpSent)
            ElevatedButton(
              onPressed: _loading ? null : _sendOtp,
              child: Text(_loading ? 'Sending OTP...' : 'Send 6-Digit OTP'),
            )
          else ...[
            if (_otpHint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('Dev OTP Code: $_otpHint',
                    style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700)),
              ),
            TextField(
              controller: _otpCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(hintText: 'Enter 6-digit OTP'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loading ? null : _verifyAndContinue,
              child: Text(_loading ? 'Verifying...' : 'Verify & Continue'),
            ),
          ],
          const SizedBox(height: 18),
          TextButton(
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const HomeShell()),
              );
            },
            child: const Text('Continue as Guest Player', style: TextStyle(color: AppColors.lime)),
          ),
        ],
      ),
    );
  }

  Widget _roleCard(String value, String title, String sub, IconData icon) {
    final selected = _role == value;
    return GestureDetector(
      onTap: () => setState(() => _role = value),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.surface2,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: selected ? AppColors.primary : AppColors.textMuted),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(sub, style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}
