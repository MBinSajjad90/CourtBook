import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/venue.dart';
import '../venue_detail/venue_detail_screen.dart';

class MapExplorerScreen extends StatefulWidget {
  final List<Venue> venues;
  final double initialRadiusKm;
  final ValueChanged<double> onRadiusChanged;

  const MapExplorerScreen({
    super.key,
    required this.venues,
    required this.initialRadiusKm,
    required this.onRadiusChanged,
  });

  @override
  State<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends State<MapExplorerScreen> {
  late double _radiusKm;
  Venue? _selected;

  @override
  void initState() {
    super.initState();
    _radiusKm = widget.initialRadiusKm;
    if (widget.venues.isNotEmpty) _selected = widget.venues.first;
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.venues.where((v) => v.distanceKm <= _radiusKm).toList();
    final active = _selected != null && visible.contains(_selected)
        ? _selected
        : (visible.isNotEmpty ? visible.first : null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Map Explorer', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Stack(
        children: [
          // Interactive Floodlight Radar Map Canvas
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                colors: [Color(0xFF123128), Color(0xFF0B1220)],
                radius: 0.9,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cx = constraints.maxWidth / 2;
                final cy = constraints.maxHeight * 0.44;
                final ringRadius = constraints.maxWidth * 0.36;

                return Stack(
                  children: [
                    // 2-3 km Radius Ring
                    Positioned(
                      left: cx - ringRadius,
                      top: cy - ringRadius,
                      child: Container(
                        width: ringRadius * 2,
                        height: ringRadius * 2,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.7),
                            width: 2,
                          ),
                          color: AppColors.primary.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                    // User GPS Blue Dot
                    Positioned(
                      left: cx - 10,
                      top: cy - 10,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.blue,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                    ),
                    // Venue Pins positioned around user
                    ...List.generate(visible.length, (i) {
                      final v = visible[i];
                      final offsets = [
                        Offset(-ringRadius * 0.55, -ringRadius * 0.45),
                        Offset(ringRadius * 0.50, -ringRadius * 0.25),
                        Offset(ringRadius * 0.25, ringRadius * 0.55),
                        Offset(-ringRadius * 0.45, ringRadius * 0.40),
                      ];
                      final off = offsets[i % offsets.length];
                      final isPicked = active?.id == v.id;
                      final pinColor = v.freeSlotsCount > 0 ? AppColors.primary : AppColors.red;

                      return Positioned(
                        left: cx + off.dx - 22,
                        top: cy + off.dy - 22,
                        child: GestureDetector(
                          onTap: () => setState(() => _selected = v),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isPicked ? AppColors.lime : pinColor,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white, width: isPicked ? 2 : 1),
                                ),
                                child: Text(
                                  '${v.distanceKm} km',
                                  style: const TextStyle(
                                    color: AppColors.background,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Icon(Icons.location_on_rounded,
                                  color: isPicked ? AppColors.lime : pinColor, size: 28),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),

          // Top Radius Selector Chips
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [2.0, 3.0, 5.0, 10.0].map((r) {
                  final selected = _radiusKm == r;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${r.toInt()} km${r <= 3 ? " (Not Far)" : ""}'),
                      selected: selected,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      labelStyle: TextStyle(
                        color: selected ? AppColors.background : Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) {
                        setState(() => _radiusKm = r);
                        widget.onRadiusChanged(r);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Bottom Venue Preview Card
          if (active != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: const Color(0xFF064E3B),
                      ),
                      child: const Icon(Icons.sports_cricket_rounded, color: AppColors.lime, size: 30),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(active.name,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          Text('${active.distanceKm} km • ${active.distanceKm <= 3 ? "Not Far" : active.area}',
                              style: const TextStyle(color: AppColors.lime, fontSize: 12)),
                          Text('Rs ${active.hourlyPkr}/hr • ${active.freeSlotsCount} free slots',
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(74, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => VenueDetailScreen(venue: active)),
                        );
                      },
                      child: const Text('View'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
