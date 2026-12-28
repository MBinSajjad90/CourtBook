import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class VenueFilterResult {
  final double radiusKm;
  final String sport;
  final int maxPricePkr;
  final bool floodlightsOnly;
  final bool generatorOnly;
  final bool freeTonightOnly;

  const VenueFilterResult({
    required this.radiusKm,
    required this.sport,
    required this.maxPricePkr,
    required this.floodlightsOnly,
    required this.generatorOnly,
    required this.freeTonightOnly,
  });
}

class FilterBottomSheet extends StatefulWidget {
  final VenueFilterResult current;
  const FilterBottomSheet({super.key, required this.current});

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late double _radiusKm;
  late String _sport;
  late double _maxPrice;
  late bool _floodlights;
  late bool _generator;
  late bool _freeTonight;

  @override
  void initState() {
    super.initState();
    _radiusKm = widget.current.radiusKm;
    _sport = widget.current.sport;
    _maxPrice = widget.current.maxPricePkr.toDouble();
    _floodlights = widget.current.floodlightsOnly;
    _generator = widget.current.generatorOnly;
    _freeTonight = widget.current.freeTonightOnly;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Filter Courts', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const Spacer(),
              TextButton(
                onPressed: () {
                  setState(() {
                    _radiusKm = 3.0;
                    _sport = 'All';
                    _maxPrice = 5000;
                    _floodlights = false;
                    _generator = false;
                    _freeTonight = false;
                  });
                },
                child: const Text('Reset', style: TextStyle(color: AppColors.lime)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text('Distance Radius', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [2.0, 3.0, 5.0, 10.0].map((r) {
              final selected = _radiusKm == r;
              return ChoiceChip(
                label: Text('${r.toInt()} km'),
                selected: selected,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface2,
                labelStyle: TextStyle(
                  color: selected ? AppColors.background : Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _radiusKm = r),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text('Max Hourly Price', style: TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('Rs ${_maxPrice.toInt()}/hr',
                  style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700)),
            ],
          ),
          Slider(
            value: _maxPrice,
            min: 1000,
            max: 6000,
            divisions: 10,
            activeColor: AppColors.primary,
            onChanged: (v) => setState(() => _maxPrice = v),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Free Slots Tonight Only'),
            activeColor: AppColors.primary,
            value: _freeTonight,
            onChanged: (v) => setState(() => _freeTonight = v ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Generator Available (Load-shedding)'),
            activeColor: AppColors.primary,
            value: _generator,
            onChanged: (v) => setState(() => _generator = v ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Floodlights Available'),
            activeColor: AppColors.primary,
            value: _floodlights,
            onChanged: (v) => setState(() => _floodlights = v ?? false),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(
                context,
                VenueFilterResult(
                  radiusKm: _radiusKm,
                  sport: _sport,
                  maxPricePkr: _maxPrice.toInt(),
                  floodlightsOnly: _floodlights,
                  generatorOnly: _generator,
                  freeTonightOnly: _freeTonight,
                ),
              );
            },
            child: const Text('Apply Filters'),
          ),
        ],
      ),
    );
  }
}
