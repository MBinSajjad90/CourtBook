import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/venue.dart';
import '../../core/services/api_client.dart';
import 'active_devices_screen.dart';
import 'edit_venue_screen.dart';
import 'manage_slots_screen.dart';
import 'owner_inbox_screen.dart';
import 'owner_onboarding_screen.dart';
import 'register_venue_wizard_screen.dart';
import 'rent_banner_screen.dart';

/// Screen 16: Live Supabase Owner Dashboard (NO dummy venues)
class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  List<Map<String, dynamic>> _ownerVenues = [];
  int _selectedIndex = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOwnerVenues();
  }

  Future<void> _loadOwnerVenues() async {
    setState(() => _loading = true);
    final list = await CourtBookApi.instance.fetchOwnerVenues();
    if (!mounted) return;
    setState(() {
      _ownerVenues = list;
      _selectedIndex = 0;
      _loading = false;
    });
  }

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
            Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w900)),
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
        ? 'Owner'
        : CourtBookApi.instance.userName.split(' ').first;

    final hasVenues = _ownerVenues.isNotEmpty;
    final currentRaw = hasVenues ? _ownerVenues[_selectedIndex] : null;
    final Venue? currentVenue =
        currentRaw != null ? CourtBookApi.instance.venueFromJson(currentRaw) : null;
    final currentStatus = (currentRaw?['status']?.toString() ?? 'pending').toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Salam, $ownerName', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
            const Text(
              'Owner Mode • Live Supabase Sync',
              style: TextStyle(fontSize: 11.5, color: AppColors.lime, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          if (currentVenue != null)
            IconButton(
              tooltip: 'Edit Venue & Photos',
              icon: const Icon(Icons.edit_outlined, color: AppColors.lime),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => EditVenueScreen(venue: currentVenue)),
                );
              },
            ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadOwnerVenues,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadOwnerVenues,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (!hasVenues) ...[
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.storefront_rounded, color: AppColors.lime, size: 46),
                          const SizedBox(height: 12),
                          const Text(
                            'Upload Your First Court (100% FREE)',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Answer a few quick owner questions, verify your payout account, and submit your court. Your request will appear in the CourtBook Web Admin Portal for instant approval.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.45),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton.icon(
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const OwnerOnboardingScreen()),
                              );
                              _loadOwnerVenues();
                            },
                            icon: const Icon(Icons.add_business_rounded),
                            label: const Text('Start Owner Setup & Upload Court'),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    DropdownButtonFormField<int>(
                      initialValue: _selectedIndex,
                      dropdownColor: AppColors.surface,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.storefront_rounded, color: AppColors.primary),
                      ),
                      items: List.generate(
                        _ownerVenues.length,
                        (i) => DropdownMenuItem(
                          value: i,
                          child: Text(
                            '${_ownerVenues[i]['name']} (${_ownerVenues[i]['status']})',
                          ),
                        ),
                      ),
                      onChanged: (i) {
                        if (i != null) setState(() => _selectedIndex = i);
                      },
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: currentStatus == 'APPROVED'
                            ? AppColors.primary.withValues(alpha: 0.16)
                            : AppColors.amber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: currentStatus == 'APPROVED' ? AppColors.primary : AppColors.amber,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            currentStatus == 'APPROVED'
                                ? Icons.verified_rounded
                                : Icons.hourglass_top_rounded,
                            color: currentStatus == 'APPROVED' ? AppColors.primary : AppColors.amber,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              currentStatus == 'APPROVED'
                                  ? 'Status: APPROVED & Live to Nearby Players'
                                  : 'Status: $currentStatus — Waiting for Web Admin Approval',
                              style: TextStyle(
                                color: currentStatus == 'APPROVED' ? AppColors.lime : AppColors.amber,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _kpi('Courts Listed', '${currentVenue!.noOfCourts}', Colors.white),
                        const SizedBox(width: 10),
                        _kpi('Hourly Rate', 'Rs ${currentVenue.hourlyPkr}', AppColors.lime),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ManageSlotsScreen(venue: currentVenue),
                                ),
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
                                    venueId: currentVenue.id,
                                    venueName: currentVenue.name,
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
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _quickAction('+ Add Court', Icons.add_business_rounded, AppColors.primary, () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RegisterVenueWizardScreen()),
                        );
                        _loadOwnerVenues();
                      }),
                      const SizedBox(width: 8),
                      _quickAction('Chat Inbox', Icons.forum_rounded, AppColors.purple, () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const OwnerInboxScreen()),
                        );
                      }),
                      const SizedBox(width: 8),
                      _quickAction('Devices', Icons.devices_rounded, AppColors.lime, () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ActiveDevicesScreen()),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
