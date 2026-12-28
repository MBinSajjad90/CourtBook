import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';

/// Reusable Pakistan (+92) phone input where "+92" is fixed and non-editable.
/// The user only enters the 10 digits after +92 (e.g. 3001234567).
class PhoneInputField extends StatelessWidget {
  final TextEditingController controller;
  final String? label;
  final String hintText;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  const PhoneInputField({
    super.key,
    required this.controller,
    this.label,
    this.hintText = '3001234567',
    this.enabled = true,
    this.onChanged,
  });

  /// Returns full E.164 phone number (+92XXXXXXXXXX) from raw controller text.
  static String formatFull(String rawDigits) {
    final digits = rawDigits.replaceAll(RegExp(r'\D'), '');
    final trimmed = digits.startsWith('92') && digits.length > 10
        ? digits.substring(2)
        : (digits.startsWith('0') && digits.length > 10 ? digits.substring(1) : digits);
    return '+92$trimmed';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.surface2),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(11),
                    bottomLeft: Radius.circular(11),
                  ),
                ),
                child: const Text(
                  '+92',
                  style: TextStyle(
                    color: AppColors.lime,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Container(width: 1, height: 28, color: AppColors.background),
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: enabled,
                  keyboardType: TextInputType.number,
                  onChanged: onChanged,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    letterSpacing: 0.6,
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: const TextStyle(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                    filled: false,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
