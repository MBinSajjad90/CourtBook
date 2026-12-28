import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_client.dart';
import '../../shared/widgets/phone_input_field.dart';
import '../discovery/home_shell.dart';
import 'role_city_screen.dart';

/// Screen 03: Phone OTP Login (Fixed +92 + 6 OTP Boxes — Blueprint v2.0 Page 13)
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final List<TextEditingController> _otpCtrls = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpNodes = List.generate(6, (_) => FocusNode());

  bool _otpSent = false;
  bool _loading = false;
  String? _otpHint;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    for (final c in _otpCtrls) {
      c.dispose();
    }
    for (final n in _otpNodes) {
      n.dispose();
    }
    super.dispose();
  }

  String get _otpCode => _otpCtrls.map((c) => c.text.trim()).join();

  void _fillOtp(String code) {
    final digits = code.replaceAll(RegExp(r'\D'), '');
    for (var i = 0; i < 6; i++) {
      _otpCtrls[i].text = i < digits.length ? digits[i] : '';
    }
  }

  Future<void> _sendOtp() async {
    final digits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter 10 digits after +92 (e.g. 3001234567).')),
      );
      return;
    }
    setState(() => _loading = true);
    final hint = await CourtBookApi.instance.requestOtp(PhoneInputField.formatFull(digits));
    if (!mounted) return;
    setState(() {
      _loading = false;
      _otpSent = true;
      _otpHint = hint;
      if (hint != null) _fillOtp(hint);
    });
    _otpNodes.first.requestFocus();
  }

  void _goRoleSetup() {
    final digits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    final code = _otpCode;
    if (digits.length != 10 || code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your 10-digit number and 6-digit OTP.')),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RoleCityScreen(
          phone: PhoneInputField.formatFull(digits),
          otpCode: code,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 3),
                  color: AppColors.surface,
                ),
                alignment: Alignment.center,
                child: const Text(
                  'CB',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.lime),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Phone OTP Login',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Find your court, Book your game',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.lime, fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 28),
            PhoneInputField(
              controller: _phoneCtrl,
              label: 'Mobile Number',
              hintText: '3001234567',
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _loading ? null : _sendOtp,
              child: Text(_loading ? 'Sending OTP...' : (_otpSent ? 'Resend 6-Digit OTP' : 'Send OTP')),
            ),
            if (_otpSent) ...[
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Enter 6-Digit OTP',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  if (_otpHint != null)
                    Text(
                      'Dev OTP: $_otpHint',
                      style: const TextStyle(color: AppColors.lime, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (i) {
                  return SizedBox(
                    width: 46,
                    child: TextField(
                      controller: _otpCtrls[i],
                      focusNode: _otpNodes[i],
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      maxLength: 1,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      decoration: InputDecoration(
                        counterText: '',
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.surface2, width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.primary, width: 2),
                        ),
                      ),
                      onChanged: (v) {
                        if (v.isNotEmpty && i < 5) {
                          _otpNodes[i + 1].requestFocus();
                        } else if (v.isEmpty && i > 0) {
                          _otpNodes[i - 1].requestFocus();
                        }
                      },
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _loading ? null : _goRoleSetup,
                child: const Text('Verify & Continue'),
              ),
            ],
            const SizedBox(height: 24),
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const HomeShell()),
                  );
                },
                child: const Text(
                  'Continue as Guest',
                  style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
