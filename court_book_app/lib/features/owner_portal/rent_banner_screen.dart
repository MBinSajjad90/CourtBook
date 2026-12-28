import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_client.dart';

class RentBannerScreen extends StatefulWidget {
  final String venueId;
  final String venueName;

  const RentBannerScreen({super.key, required this.venueId, required this.venueName});

  @override
  State<RentBannerScreen> createState() => _RentBannerScreenState();
}

class _RentBannerScreenState extends State<RentBannerScreen> {
  String _plan = 'monthly';
  String _method = 'JazzCash';
  final _proofCtrl = TextEditingController();
  bool _submitting = false;

  int get _amount => _plan == 'monthly' ? 10000 : 3000;

  Future<void> _submit() async {
    if (_proofCtrl.text.trim().length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your Transaction ID / Payment Proof reference.')),
      );
      return;
    }
    setState(() => _submitting = true);
    final ok = await CourtBookApi.instance.submitBannerRent(
      venueId: widget.venueId,
      planType: _plan,
      amountPkr: _amount,
      paymentMethod: _method,
      paymentProof: _proofCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Home Banner request submitted! Web Admin will approve & schedule it.')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rent Home Screen Banner')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('Live Home Banner Preview',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)]),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('FEATURED COURT BANNER',
                    style: TextStyle(color: AppColors.background, fontSize: 11, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(widget.venueName,
                    style: const TextStyle(
                        color: AppColors.background, fontSize: 22, fontWeight: FontWeight.w900)),
                const Text('Top of Home Screen • Reach 5,000+ nearby players',
                    style: TextStyle(color: AppColors.background, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('Choose Optional Promotion Plan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _planCard('weekly', 'Weekly', 'Rs 3,000', '7 days top banner')),
              const SizedBox(width: 10),
              Expanded(child: _planCard('monthly', 'Monthly', 'Rs 10,000', '30 days • Best Value')),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['JazzCash', 'Easypaisa', 'Raast', 'Bank'].map((m) {
              final sel = _method == m;
              return ChoiceChip(
                label: Text(m),
                selected: sel,
                selectedColor: AppColors.amber,
                backgroundColor: AppColors.surface2,
                labelStyle: TextStyle(
                  color: sel ? AppColors.background : Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _method = m),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _proofCtrl,
            decoration: const InputDecoration(labelText: 'Transaction ID / Payment Proof Reference *'),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
            child: const Text(
              'Reminder: Listing your court on CourtBook is 100% FREE forever. '
              'Banner rent is completely optional.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.amber, foregroundColor: AppColors.background),
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Submitting...' : 'Rent Banner — Rs $_amount'),
          ),
        ],
      ),
    );
  }

  Widget _planCard(String id, String title, String price, String sub) {
    final sel = _plan == id;
    return GestureDetector(
      onTap: () => setState(() => _plan = id),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? AppColors.primary : AppColors.surface2, width: sel ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(price, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(color: AppColors.lime, fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}
