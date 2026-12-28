import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/data/mock_venues.dart';
import '../../core/models/venue.dart';
import '../../core/services/api_client.dart';
import 'active_devices_screen.dart';
import 'edit_venue_screen.dart';
import 'manage_slots_screen.dart';
import 'owner_inbox_screen.dart';
import 'register_venue_wizard_screen.dart';
import 'rent_banner_screen.dart';

/// Screen 16: Owner Dashboard (Blueprint v2.0 Page 15)
class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  Venue _selectedVenue = CourtBookData.venues.first;

  static const _weekBars = [
    ('M', 0.45),
    ('T', 0.60),
    ('W', 0.52),
    ('T', 0.72),
    ('F', 0.90),
    ('S', 1.00),
    ('S', 0.82),
  ];

  Widget _kpi(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.surface2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(String label, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.surface2),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 5),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ownerName = CourtBookApi.instance.userName.isEmpty
        ? 'Ahmed'
        : CourtBookApi.instance.userName.split(' ').first;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Salam, $ownerName', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
            const Text(
              'Owner Mode • Viewing from Home',
              style: TextStyle(fontSize: 11.5, color: AppColors.lime, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Edit Venue & Photos',
            icon: const Icon(Icons.edit_outlined, color: AppColors.lime),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => EditVenueScreen(venue: _selectedVenue)),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Venue selector dropdown
          DropdownButtonFormField<Venue>(
            initialValue: _selectedVenue,
            dropdownColor: AppColors.surface,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.storefront_rounded, color: AppColors.primary),
            ),
            items: CourtBookData.venues
                .map((v) => DropdownMenuItem(value: v, child: Text('${v.name} (${v.area})')))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedVenue = v);
            },
          ),
          const SizedBox(height: 14),
          // 2x2 KPI Grid
          Row(
            children: [
              _kpi('Profile Views', '1,240', Colors.white),
              const SizedBox(width: 10),
              _kpi('Get Number', '86', AppColors.blue),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _kpi('Player Chats', '42', AppColors.purple),
              const SizedBox(width: 10),
              _kpi('Fees Received', 'Rs 38k', AppColors.lime),
            ],
          ),
          const SizedBox(height: 16),
          // This Week Bar Chart (M T W T F S S)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.surface2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Text('This Week', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                    Spacer(),
                    Text(
                      '+18% bookings',
                      style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 108,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: _weekBars.map((entry) {
                      final isPeak = entry.$2 >= 0.9;
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            width: 26,
                            height: 76 * entry.$2,
                            decoration: BoxDecoration(
                              color: isPeak ? AppColors.lime : AppColors.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            entry.$1,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Two Primary Side-by-Side CTAs: Manage Slots (Emerald) + Promote (Amber)
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ManageSlotsScreen(venue: _selectedVenue)),
                    );
                  },
                  icon: const Icon(Icons.grid_view_rounded, size: 18),
                  label: const Text('Manage Slots'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.amber,
                    foregroundColor: AppColors.background,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RentBannerScreen(
                          venueId: _selectedVenue.id,
                          venueName: _selectedVenue.name,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.campaign_rounded, size: 18),
                  label: const Text('Promote'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Quick Links
          Row(
            children: [
              _quickAction('+ Add Court', Icons.add_business_rounded, AppColors.primary, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RegisterVenueWizardScreen()),
                );
              }),
              const SizedBox(width: 8),
              _quickAction('Chat Inbox', Icons.forum_rounded, AppColors.purple, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OwnerInboxScreen()),
                );
              }),
              const SizedBox(width: 8),
              _quickAction('Devices (2)', Icons.devices_rounded, AppColors.lime, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ActiveDevicesScreen()),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}
