import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_client.dart';
import '../discovery/home_shell.dart';

/// Screen 04: Role & City Setup ("Get Started" — Blueprint v2.0 Page 13)
class RoleCityScreen extends StatefulWidget {
  final String phone;
  final String otpCode;

  const RoleCityScreen({
    super.key,
    required this.phone,
    required this.otpCode,
  });

  @override
  State<RoleCityScreen> createState() => _RoleCityScreenState();
}

class _RoleCityScreenState extends State<RoleCityScreen> {
  String _role = 'player';
  String _city = 'Lahore';
  bool _loading = false;

  static const _cities = [
    'Lahore',
    'Karachi',
    'Islamabad',
    'Rawalpindi',
    'Faisalabad',
    'Multan',
    'Peshawar',
    'Quetta',
  ];

  Future<void> _completeSetup() async {
    setState(() => _loading = true);
    final ok = await CourtBookApi.instance.verifyOtp(
      phone: widget.phone,
      code: widget.otpCode,
      role: _role,
      city: _city,
      deviceLabel: _role == 'owner' ? 'Owner Phone' : 'Player Phone',
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeShell(initialOwnerMode: _role == 'owner')),
        (_) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP verification failed. Try 123456 in dev mode.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Get Started')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose your role',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'You can switch between Player Mode and Owner Mode anytime from your Profile.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13.5),
              ),
              const SizedBox(height: 20),
              _roleOption(
                value: 'player',
                letter: 'P',
                badgeColor: AppColors.primary,
                title: "I'm a Player",
                subtitle: 'Find nearby indoor nets, check live empty slots, chat & play.',
              ),
              const SizedBox(height: 12),
              _roleOption(
                value: 'owner',
                letter: 'O',
                badgeColor: AppColors.amber,
                title: "I'm a Court Owner",
                subtitle: 'List your indoor/ground FREE forever, update slots & receive fees.',
              ),
              const SizedBox(height: 24),
              const Text(
                'Your City',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _city,
                dropdownColor: AppColors.surface,
                items: _cities.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _city = v ?? 'Lahore'),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: _loading ? null : _completeSetup,
                child: Text(_loading ? 'Setting up...' : 'Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleOption({
    required String value,
    required String letter,
    required Color badgeColor,
    required String title,
    required String subtitle,
  }) {
    final selected = _role == value;
    return GestureDetector(
      onTap: () => setState(() => _role = value),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? badgeColor : AppColors.surface2,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badgeColor.withValues(alpha: 0.18),
                border: Border.all(color: badgeColor, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                letter,
                style: TextStyle(color: badgeColor, fontWeight: FontWeight.w900, fontSize: 20),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? badgeColor : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
