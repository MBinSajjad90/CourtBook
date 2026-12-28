import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/venue.dart';
import '../../core/services/api_client.dart';
import '../auth/login_screen.dart';
import '../discovery/saved_venues_screen.dart';
import '../owner_portal/active_devices_screen.dart';
import '../owner_portal/register_venue_wizard_screen.dart';
import 'notifications_support_screen.dart';

/// Screen 21: Profile & Mode Switch (Player Mode | Owner Mode — Blueprint v2.0 Page 16)
class ProfileScreen extends StatelessWidget {
  final bool isOwnerMode;
  final List<Venue> allVenues;
  final ValueChanged<bool> onModeChanged;

  const ProfileScreen({
    super.key,
    required this.isOwnerMode,
    required this.allVenues,
    required this.onModeChanged,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'AK';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final name = CourtBookApi.instance.userName.isEmpty
        ? 'Ahmed Khan'
        : CourtBookApi.instance.userName;
    final phone = CourtBookApi.instance.userPhone.isEmpty
        ? '+92 300 1234567'
        : CourtBookApi.instance.userPhone;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.amber,
                  child: Text(
                    _initials(name),
                    style: const TextStyle(
                      color: AppColors.background,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  '$phone • OTP Verified',
                  style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Segmented Pill Toggle: Player Mode | Owner Mode
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.surface2),
            ),
            child: Row(
              children: [
                _modeBtn('Player Mode', !isOwnerMode, () => onModeChanged(false)),
                _modeBtn('Owner Mode', isOwnerMode, () => onModeChanged(true)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _menuTile(
            icon: Icons.storefront_rounded,
            color: AppColors.amber,
            title: 'My Venues / List a Court FREE',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterVenueWizardScreen()),
              );
            },
          ),
          _menuTile(
            icon: Icons.favorite_rounded,
            color: AppColors.red,
            title: 'Saved Courts',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SavedVenuesScreen(allVenues: allVenues)),
              );
            },
          ),
          _menuTile(
            icon: Icons.verified_user_rounded,
            color: AppColors.primary,
            title: 'Payout Account Verified',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'OTP OK',
                style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w800),
              ),
            ),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Owner Payout Account is OTP-verified for Pay Fee.')),
              );
            },
          ),
          _menuTile(
            icon: Icons.devices_rounded,
            color: AppColors.lime,
            title: 'Logged-in Devices',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ActiveDevicesScreen()),
              );
            },
          ),
          _menuTile(
            icon: Icons.notifications_rounded,
            color: AppColors.blue,
            title: 'Notifications & Help Support',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsSupportScreen()),
              );
            },
          ),
          _menuTile(
            icon: Icons.dns_rounded,
            color: AppColors.purple,
            title: 'Backend Server URL',
            onTap: () {
              final ctrl = TextEditingController(text: CourtBookApi.instance.baseUrl);
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AppColors.surface,
                  title: const Text('Backend Server URL'),
                  content: TextField(
                    controller: ctrl,
                    decoration: const InputDecoration(hintText: 'http://192.168.100.3:4000/api/v1'),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                    ElevatedButton(
                      onPressed: () {
                        CourtBookApi.instance.baseUrl = ctrl.text.trim().replaceAll(RegExp(r'/$'), '');
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Updated Server URL: ${CourtBookApi.instance.baseUrl}')),
                        );
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red.withValues(alpha: 0.16),
              foregroundColor: AppColors.red,
            ),
            onPressed: () {
              CourtBookApi.instance.token = null;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }

  Widget _modeBtn(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: active ? AppColors.background : AppColors.textMuted,
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required Color color,
    required String title,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surface2),
      ),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
        trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        onTap: onTap,
      ),
    );
  }
}
