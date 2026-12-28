import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/venue.dart';
import '../../core/services/api_client.dart';
import '../chat/chat_screen.dart';

class VenueDetailScreen extends StatefulWidget {
  final Venue venue;
  const VenueDetailScreen({super.key, required this.venue});

  @override
  State<VenueDetailScreen> createState() => _VenueDetailScreenState();
}

class _VenueDetailScreenState extends State<VenueDetailScreen> {
  TimeSlot? _selectedSlot;

  void _showGetNumberSheet() {
    final v = widget.venue;
    CourtBookApi.instance.logLead(v.id, 'get_number');
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(v.ownerName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Owner • OTP Verified', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(v.contactPhone, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  if (v.managerName != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Site Manager: ${v.managerName} • ${v.managerPhone ?? ""}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.blue, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Calling ${v.contactPhone}... (Lead logged)')),
                );
              },
              icon: const Icon(Icons.call_rounded),
              label: const Text('Call Now'),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.whatsapp, foregroundColor: AppColors.background),
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Opening WhatsApp for ${v.name} (Lead logged)')),
                );
              },
              icon: const Icon(Icons.chat_rounded),
              label: const Text('WhatsApp Owner'),
            ),
          ],
        ),
      ),
    );
  }

  void _showGetLocationSheet() {
    final v = widget.venue;
    CourtBookApi.instance.logLead(v.id, 'location');
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(v.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(12)),
                  child: Text(
                    '${v.distanceKm} km • Not Far',
                    style: const TextStyle(color: AppColors.background, fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(v.address, style: const TextStyle(color: AppColors.textMuted, fontSize: 14)),
            const SizedBox(height: 6),
            Text(
              'GPS Pin: ${v.lat.toStringAsFixed(4)}, ${v.lng.toStringAsFixed(4)}',
              style: const TextStyle(color: AppColors.lime, fontSize: 12),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Opening Google Maps directions to ${v.name}...')),
                );
              },
              icon: const Icon(Icons.directions_rounded),
              label: const Text('Navigate in Google Maps'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPayFeeSheet() {
    final v = widget.venue;
    final tidCtrl = TextEditingController();
    final amount = _selectedSlot?.pricePkr ?? v.hourlyPkr;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pay Court Fee', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              'Slot: ${_selectedSlot?.label ?? "Next Available"} • Rs $amount',
              style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${v.payoutMethod} • ${v.payoutAccount}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('Title: ${v.payoutTitle} (OTP & Admin Verified)',
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tidCtrl,
              decoration: const InputDecoration(hintText: 'Enter Transaction ID (TID)'),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                final tid = tidCtrl.text.trim().isEmpty ? 'TID-DEMO' : tidCtrl.text.trim();
                await CourtBookApi.instance.submitPayFee(
                  venueId: v.id,
                  amountPkr: amount,
                  method: v.payoutMethod,
                  txnRef: tid,
                );
                await CourtBookApi.instance.logLead(v.id, 'pay_fee');
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Fee payment submitted! Both Owner (Home) & Manager (Site) notified.'),
                  ),
                );
              },
              child: Text('Submit Payment (Rs $amount)'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _specChip(String text, {Color color = AppColors.surface2, Color textColor = Colors.white}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.venue;
    return Scaffold(
      appBar: AppBar(title: Text(v.name, style: const TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Container(
            height: 170,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFF064E3B), Color(0xFF0F766E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _specChip(v.sport, color: AppColors.background, textColor: AppColors.lime),
                    const Spacer(),
                    _specChip('${v.distanceKm} km • Not Far',
                        color: AppColors.primary, textColor: AppColors.background),
                  ],
                ),
                const Spacer(),
                Text(v.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                Text('${v.area}, ${v.city}', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text('Rs ${v.hourlyPkr}/hr',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.lime)),
              const Spacer(),
              Text('${v.noOfCourts} Court(s) • ${v.pitchType}',
                  style: const TextStyle(color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Court Specifications & Utilities',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (v.lengthFt != null && v.widthFt != null)
                _specChip('Size: ${v.lengthFt!.toInt()}×${v.widthFt!.toInt()} ft'
                    '${v.heightFt != null ? " (H: ${v.heightFt!.toInt()}ft)" : ""}'),
              if (v.hasFloodlights) _specChip('Floodlights'),
              if (v.hasUps) _specChip('UPS Backup'),
              if (v.loadsheddingHours != null) _specChip('Load-shedding: ${v.loadsheddingHours}'),
              if (v.hasGenerator)
                _specChip('Generator +Rs ${v.generatorHourlyPkr ?? 0}/hr',
                    color: AppColors.amber.withValues(alpha: 0.2), textColor: AppColors.amber),
              if (v.hasCamera) _specChip('CCTV / Match Camera'),
              ...v.gearSpecs.entries.map((e) => _specChip('${e.key}: ${e.value}')),
            ],
          ),
          const SizedBox(height: 18),
          const Text("Today's Live Slots (Tap a Free Slot)",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: v.slots.map((slot) {
              final isSelected = _selectedSlot == slot;
              Color bg;
              Color fg;
              switch (slot.status) {
                case SlotStatus.free:
                  bg = AppColors.primary;
                  fg = AppColors.background;
                case SlotStatus.deal:
                  bg = AppColors.amber;
                  fg = AppColors.background;
                case SlotStatus.booked:
                  bg = AppColors.red;
                  fg = Colors.white;
                case SlotStatus.blocked:
                  bg = AppColors.surface2;
                  fg = AppColors.textMuted;
              }
              return GestureDetector(
                onTap: (slot.status == SlotStatus.free || slot.status == SlotStatus.deal)
                    ? () => setState(() => _selectedSlot = slot)
                    : null,
                child: Container(
                  width: 82,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected ? Border.all(color: Colors.white, width: 2.5) : null,
                  ),
                  child: Column(
                    children: [
                      Text(slot.label, style: TextStyle(color: fg, fontWeight: FontWeight.w800)),
                      Text(
                        slot.status == SlotStatus.deal ? 'Deal' : slot.status.name.toUpperCase(),
                        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
      bottomSheet: Container(
        color: AppColors.surface,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.purple,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 42),
                      ),
                      onPressed: () {
                        CourtBookApi.instance.logLead(v.id, 'chat');
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(venueId: v.id, venueName: v.name, ownerName: v.ownerName),
                          ),
                        );
                      },
                      icon: const Icon(Icons.chat_bubble_rounded, size: 16),
                      label: const Text('Chat', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 42),
                      ),
                      onPressed: _showGetNumberSheet,
                      icon: const Icon(Icons.call_rounded, size: 16),
                      label: const Text('Number', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.surface2,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 42),
                      ),
                      onPressed: _showGetLocationSheet,
                      icon: const Icon(Icons.location_on_rounded, size: 16),
                      label: const Text('Location', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _showPayFeeSheet,
                icon: const Icon(Icons.payments_rounded),
                label: Text('Pay Fee (Rs ${_selectedSlot?.pricePkr ?? v.hourlyPkr})'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
