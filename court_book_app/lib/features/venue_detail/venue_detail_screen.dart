import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/venue.dart';
import '../../core/services/api_client.dart';
import '../chat/chat_screen.dart';

/// Screens 08, 09 (Get Number), 10 (Get Location), 11 (Pay Fee) — Blueprint v2.0 Page 14
class VenueDetailScreen extends StatefulWidget {
  final Venue venue;
  const VenueDetailScreen({super.key, required this.venue});

  @override
  State<VenueDetailScreen> createState() => _VenueDetailScreenState();
}

class _VenueDetailScreenState extends State<VenueDetailScreen> {
  TimeSlot? _selectedSlot;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'AK';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  /// Screen 09: Get Number Modal
  void _showGetNumberSheet() {
    final v = widget.venue;
    CourtBookApi.instance.logLead(v.id, 'get_number');
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.purple,
              child: Text(
                _initials(v.ownerName),
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(height: 10),
            Text(v.ownerName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            const Text(
              'Owner • OTP Verified',
              style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    v.contactPhone,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                  if (v.managerName != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Manager: ${v.managerName} • ${v.managerPhone ?? ""}',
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
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.whatsapp,
                foregroundColor: AppColors.background,
              ),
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

  /// Screen 10: Get Location Modal
  void _showGetLocationSheet() {
    final v = widget.venue;
    CourtBookApi.instance.logLead(v.id, 'location');
    final driveMin = (v.distanceKm * 3.5).ceil().clamp(2, 45);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Styled Map Preview with Lime Route Line
            Container(
              height: 128,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.surface2),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Container(
                      width: 170,
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppColors.lime,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 36,
                    top: 52,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: AppColors.blue,
                      child: Icon(Icons.my_location, size: 12, color: Colors.white),
                    ),
                  ),
                  const Positioned(
                    right: 34,
                    top: 44,
                    child: Icon(Icons.location_on_rounded, color: AppColors.primary, size: 32),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 12,
                    child: Text(
                      'Pin: ${v.lat.toStringAsFixed(4)}, ${v.lng.toStringAsFixed(4)}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _specChip('${v.distanceKm} km', color: AppColors.surface2, textColor: AppColors.lime),
                const SizedBox(width: 8),
                _specChip('~$driveMin min drive', color: AppColors.surface2),
                const SizedBox(width: 8),
                if (v.distanceKm <= 3.0)
                  _specChip('Not Far', color: AppColors.primary, textColor: AppColors.background),
              ],
            ),
            const SizedBox(height: 12),
            Text(v.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(v.address, style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Opening Google Maps directions to ${v.name}...')),
                      );
                    },
                    icon: const Icon(Icons.directions_rounded),
                    label: const Text('Open in Google Maps'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.surface2,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Copied Google Maps pin for ${v.name}')),
                      );
                    },
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('Share'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Screen 11: Pay Fee Modal
  void _showPayFeeSheet() {
    final v = widget.venue;
    final tidCtrl = TextEditingController();
    final amount = _selectedSlot?.pricePkr ?? v.hourlyPkr;
    String method = v.payoutMethod;
    bool screenshotAttached = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pay Court Fee', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  '${v.name} • ${_selectedSlot?.label ?? "Next Free Slot"} • Rs $amount',
                  style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pay to (Verified Account)',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'JC',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${v.payoutMethod} • ${v.payoutAccount}',
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${v.payoutTitle} • OTP & Admin Verified',
                              style: const TextStyle(color: AppColors.primary, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: ['JazzCash', 'EasyPaisa', 'SadaPay', 'Bank'].map((m) {
                    final sel = method == m;
                    return ChoiceChip(
                      label: Text(m),
                      selected: sel,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface2,
                      labelStyle: TextStyle(
                        color: sel ? AppColors.background : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setSheet(() => method = m),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tidCtrl,
                  decoration: const InputDecoration(hintText: 'Enter Transaction ID (TID)'),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => setSheet(() => screenshotAttached = !screenshotAttached),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: screenshotAttached
                          ? AppColors.primary.withValues(alpha: 0.14)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: screenshotAttached ? AppColors.primary : AppColors.textMuted,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          screenshotAttached ? Icons.check_circle_rounded : Icons.upload_file_rounded,
                          color: screenshotAttached ? AppColors.primary : AppColors.textMuted,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          screenshotAttached
                              ? 'Payment Screenshot Attached'
                              : 'Upload Payment Screenshot',
                          style: TextStyle(
                            color: screenshotAttached ? AppColors.primary : AppColors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final tid = tidCtrl.text.trim().isEmpty ? 'TID-DEMO' : tidCtrl.text.trim();
                    await CourtBookApi.instance.submitPayFee(
                      venueId: v.id,
                      amountPkr: amount,
                      method: method,
                      txnRef: tid,
                    );
                    await CourtBookApi.instance.logLead(v.id, 'pay_fee');
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Fee submitted! Both Owner (Home) & Manager (Site) notified.'),
                      ),
                    );
                  },
                  child: Text('Submit Payment (Rs $amount)'),
                ),
              ],
            ),
          ),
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
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 128),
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
                    _specChip(
                      '${v.distanceKm} km • Not Far',
                      color: AppColors.primary,
                      textColor: AppColors.background,
                    ),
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
              Text(
                'Rs ${v.hourlyPkr}/hr',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.lime),
              ),
              const Spacer(),
              Text(
                '${v.noOfCourts} Court(s) • ${v.pitchType}',
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Court Specifications & Utilities',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (v.lengthFt != null && v.widthFt != null)
                _specChip(
                  'Size: ${v.lengthFt!.toInt()}×${v.widthFt!.toInt()} ft'
                  '${v.heightFt != null ? " (H: ${v.heightFt!.toInt()}ft)" : ""}',
                ),
              if (v.hasFloodlights) _specChip('Floodlights'),
              if (v.hasUps) _specChip('UPS Backup'),
              if (v.loadsheddingHours != null) _specChip('Load-shedding: ${v.loadsheddingHours}'),
              if (v.hasGenerator)
                _specChip(
                  'Generator +Rs ${v.generatorHourlyPkr ?? 0}/hr',
                  color: AppColors.amber.withValues(alpha: 0.2),
                  textColor: AppColors.amber,
                ),
              if (v.hasCamera) _specChip('CCTV / Match Camera'),
              ...v.gearSpecs.entries.map((e) => _specChip('${e.key}: ${e.value}')),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            "Today's Live Slots (Tap a Free Slot)",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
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
                            builder: (_) => ChatScreen(
                              venueId: v.id,
                              venueName: v.name,
                              ownerName: v.ownerName,
                            ),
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
