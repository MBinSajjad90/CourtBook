import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Screen 23: Notifications & WhatsApp Support (Blueprint v2.0 Page 16)
class NotificationsSupportScreen extends StatefulWidget {
  const NotificationsSupportScreen({super.key});

  @override
  State<NotificationsSupportScreen> createState() => _NotificationsSupportScreenState();
}

class _NotificationsSupportScreenState extends State<NotificationsSupportScreen> {
  bool _allRead = false;

  static const _items = [
    (
      title: 'Payment Received',
      body: 'Rs 2,500 submitted via JazzCash for 9 PM slot at Star Indoor Arena.',
      time: '5m ago',
      color: AppColors.primary,
      icon: Icons.payments_rounded,
    ),
    (
      title: 'New Chat Message',
      body: 'Bilal asked: "Is tape-ball allowed on Court 2 tonight?"',
      time: '18m ago',
      color: AppColors.purple,
      icon: Icons.chat_bubble_rounded,
    ),
    (
      title: 'Banner Approved',
      body: 'Your Home Screen Main Banner is scheduled live for Gulshan, Lahore.',
      time: '2h ago',
      color: AppColors.amber,
      icon: Icons.campaign_rounded,
    ),
    (
      title: 'Slot Update Synced',
      body: 'Site Manager marked 8 PM slot Booked — synced to your Home phone.',
      time: '4h ago',
      color: AppColors.blue,
      icon: Icons.sync_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications & Support'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _allRead = true),
            child: const Text('Mark all read', style: TextStyle(color: AppColors.lime)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ..._items.map(
            (n) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _allRead ? AppColors.surface2 : n.color.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: n.color.withValues(alpha: 0.16),
                    child: Icon(n.icon, color: n.color, size: 19),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(n.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                            const Spacer(),
                            Text(n.time, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(n.body, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5, height: 1.35)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.whatsapp),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Need Help?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text(
                  'Contact CourtBook Pakistan support directly on WhatsApp for venue verification, GPS pin help, or payout issues.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.whatsapp,
                    foregroundColor: AppColors.background,
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Opening CourtBook WhatsApp Support...')),
                    );
                  },
                  icon: const Icon(Icons.chat_rounded),
                  label: const Text('WhatsApp Support'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
