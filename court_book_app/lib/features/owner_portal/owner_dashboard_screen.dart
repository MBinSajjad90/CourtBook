import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/data/mock_venues.dart';
import '../../core/models/venue.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  final Venue _myVenue = CourtBookData.venues.first;

  void _cycleSlot(TimeSlot slot) {
    setState(() {
      switch (slot.status) {
        case SlotStatus.free:
          slot.status = SlotStatus.booked;
        case SlotStatus.booked:
          slot.status = SlotStatus.deal;
        case SlotStatus.deal:
          slot.status = SlotStatus.free;
        case SlotStatus.blocked:
          slot.status = SlotStatus.free;
      }
    });
  }

  Widget _kpi(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Owner Dashboard', style: TextStyle(fontWeight: FontWeight.w800)),
            Text('Multi-Device Active: Owner (Home) + Manager (Site)',
                style: TextStyle(fontSize: 11, color: AppColors.lime)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
          const SizedBox(height: 18),
          Text('1-Tap Live Slot Manager (${_myVenue.name})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Tap any slot to toggle Free ↔ Booked ↔ Deal (Updates players live)',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _myVenue.slots.map((slot) {
              Color bg;
              Color fg;
              switch (slot.status) {
                case SlotStatus.free:
                  bg = AppColors.primary;
                  fg = AppColors.background;
                case SlotStatus.booked:
                  bg = AppColors.red;
                  fg = Colors.white;
                case SlotStatus.deal:
                  bg = AppColors.amber;
                  fg = AppColors.background;
                case SlotStatus.blocked:
                  bg = AppColors.surface2;
                  fg = AppColors.textMuted;
              }
              return GestureDetector(
                onTap: () => _cycleSlot(slot),
                child: Container(
                  width: 82,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                  child: Column(
                    children: [
                      Text(slot.label, style: TextStyle(color: fg, fontWeight: FontWeight.w800)),
                      Text(slot.status.name.toUpperCase(),
                          style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.amber),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Promote Your Court (Optional)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.amber)),
                const SizedBox(height: 4),
                const Text(
                  'Listing your court on CourtBook is 100% FREE forever. Rent the Home Screen Main Banner only if you want extra visibility.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.amber, foregroundColor: AppColors.background),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Home Banner Rent Plans: Weekly Rs 3,000 | Monthly Rs 10,000')),
                    );
                  },
                  child: const Text('Rent Home Screen Banner'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
