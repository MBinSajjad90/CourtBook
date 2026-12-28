import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/venue.dart';
import '../../core/services/api_client.dart';

/// Screen 18: 1-Tap Live Slot Manager (Blueprint v2.0 Page 16)
class ManageSlotsScreen extends StatefulWidget {
  final Venue venue;
  const ManageSlotsScreen({super.key, required this.venue});

  @override
  State<ManageSlotsScreen> createState() => _ManageSlotsScreenState();
}

class _ManageSlotsScreenState extends State<ManageSlotsScreen> {
  int _selectedDay = 0;
  static const _days = ['Today', 'Tue 9', 'Wed 10', 'Thu 11'];

  late List<TimeSlot> _slots;

  @override
  void initState() {
    super.initState();
    _slots = [
      TimeSlot(label: '4 PM', status: SlotStatus.free, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '5 PM', status: SlotStatus.free, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '6 PM', status: SlotStatus.booked, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '7 PM', status: SlotStatus.booked, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '8 PM', status: SlotStatus.booked, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '9 PM', status: SlotStatus.free, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '10 PM', status: SlotStatus.deal, pricePkr: (widget.venue.hourlyPkr * 0.8).round()),
      TimeSlot(label: '11 PM', status: SlotStatus.free, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '12 AM', status: SlotStatus.booked, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '1 AM', status: SlotStatus.free, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '2 AM', status: SlotStatus.blocked, pricePkr: widget.venue.hourlyPkr),
      TimeSlot(label: '3 AM', status: SlotStatus.blocked, pricePkr: widget.venue.hourlyPkr),
    ];
  }

  void _cycle(TimeSlot slot) {
    setState(() {
      switch (slot.status) {
        case SlotStatus.free:
          slot.status = SlotStatus.booked;
        case SlotStatus.booked:
          slot.status = SlotStatus.deal;
        case SlotStatus.deal:
          slot.status = SlotStatus.blocked;
        case SlotStatus.blocked:
          slot.status = SlotStatus.free;
      }
    });
    CourtBookApi.instance.toggleOwnerSlot(slotId: slot.label, status: slot.status.name);
  }

  void _applyDealToEmpty() {
    setState(() {
      for (final s in _slots) {
        if (s.status == SlotStatus.free) {
          s.status = SlotStatus.deal;
        }
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('20% Deal applied to all empty slots!')),
    );
  }

  Widget _legendDot(Color c, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Manage Slots • ${widget.venue.name}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Date Tabs
          Row(
            children: List.generate(_days.length, (i) {
              final active = _selectedDay == i;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDay = i),
                  child: Container(
                    margin: EdgeInsets.only(right: i < _days.length - 1 ? 8 : 0),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: active ? AppColors.primary : AppColors.surface2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _days[i],
                      style: TextStyle(
                        color: active ? AppColors.background : Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          // 4-Color Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _legendDot(AppColors.primary, 'Free'),
              _legendDot(AppColors.red, 'Booked'),
              _legendDot(AppColors.amber, 'Deal'),
              _legendDot(AppColors.surface2, 'Blocked'),
            ],
          ),
          const SizedBox(height: 14),
          // 3-Column Hourly Grid (4 PM .. 3 AM)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _slots.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
            ),
            itemBuilder: (_, i) {
              final slot = _slots[i];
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
                onTap: () => _cycle(slot),
                child: Container(
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(slot.label, style: TextStyle(color: fg, fontWeight: FontWeight.w900, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(
                        slot.status == SlotStatus.deal ? '20% DEAL' : slot.status.name.toUpperCase(),
                        style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.amber,
              foregroundColor: AppColors.background,
            ),
            onPressed: _applyDealToEmpty,
            icon: const Icon(Icons.local_offer_rounded),
            label: const Text('Apply 20% Deal to Empty Slots'),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Slots saved & synced to nearby players within 3 km!'),
                ),
              );
              Navigator.pop(context);
            },
            icon: const Icon(Icons.notifications_active_rounded),
            label: const Text('Save & Notify Nearby Players'),
          ),
        ],
      ),
    );
  }
}
