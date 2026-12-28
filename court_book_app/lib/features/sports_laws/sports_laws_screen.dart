import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/data/mock_venues.dart';

/// Screen 15: Sports Laws Hub (Offline English / Roman Urdu — Blueprint v2.0 Page 15)
class SportsLawsScreen extends StatefulWidget {
  const SportsLawsScreen({super.key});

  @override
  State<SportsLawsScreen> createState() => _SportsLawsScreenState();
}

class _SportsLawsScreenState extends State<SportsLawsScreen> {
  String _selectedSport = 'All';
  String _query = '';
  bool _romanUrdu = false;

  @override
  Widget build(BuildContext context) {
    final filtered = CourtBookData.laws.where((law) {
      final matchesSport = _selectedSport == 'All' || law.sport == _selectedSport;
      final q = _query.toLowerCase();
      final matchesQuery = q.isEmpty ||
          law.title.toLowerCase().contains(q) ||
          law.summaryEn.toLowerCase().contains(q) ||
          law.summaryUr.toLowerCase().contains(q);
      return matchesSport && matchesQuery;
    }).toList();

    int countFor(String sport) => CourtBookData.laws.where((l) => l.sport == sport).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sports Laws', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Row(
              children: [
                Icon(Icons.offline_pin_rounded, color: AppColors.primary, size: 15),
                SizedBox(width: 4),
                Text(
                  'Works Offline',
                  style: TextStyle(color: AppColors.primary, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Segmented Pill Toggle: English | Roman Urdu
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.surface2),
            ),
            child: Row(
              children: [
                _langTab('English', !_romanUrdu, () => setState(() => _romanUrdu = false)),
                _langTab('Roman Urdu', _romanUrdu, () => setState(() => _romanUrdu = true)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search, color: AppColors.textMuted),
              hintText: 'Search LBW, wall catch, double dribble...',
            ),
          ),
          const SizedBox(height: 14),
          // 3 Colorful Sport Category Cards (Blueprint Page 15)
          _sportCategoryCard(
            sport: 'Cricket',
            letter: 'C',
            color: AppColors.primary,
            subtitle: '${countFor('Cricket')} rules • Indoor & Tape-Ball Laws',
          ),
          const SizedBox(height: 10),
          _sportCategoryCard(
            sport: 'Badminton',
            letter: 'B',
            color: AppColors.lime,
            subtitle: '${countFor('Badminton')} rules • BWF Singles & Doubles',
          ),
          const SizedBox(height: 10),
          _sportCategoryCard(
            sport: 'Basketball',
            letter: 'B',
            color: AppColors.amber,
            subtitle: '${countFor('Basketball')} rules • FIBA Fouls & Violations',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                _selectedSport == 'All' ? 'All Rules (${filtered.length})' : '$_selectedSport Rules (${filtered.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              if (_selectedSport != 'All')
                TextButton(
                  onPressed: () => setState(() => _selectedSport = 'All'),
                  child: const Text('Show All', style: TextStyle(color: AppColors.lime)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ...filtered.map(
            (law) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.surface2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.surface2,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          law.sport,
                          style: const TextStyle(
                            color: AppColors.lime,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.offline_pin_rounded, size: 16, color: AppColors.primary),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(law.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                    _romanUrdu ? law.summaryUr : law.summaryEn,
                    style: const TextStyle(color: AppColors.textMuted, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _langTab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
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

  Widget _sportCategoryCard({
    required String sport,
    required String letter,
    required Color color,
    required String subtitle,
  }) {
    final selected = _selectedSport == sport;
    return GestureDetector(
      onTap: () => setState(() => _selectedSport = selected ? 'All' : sport),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? color : AppColors.surface2, width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 21,
              backgroundColor: color.withValues(alpha: 0.18),
              child: Text(
                letter,
                style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 18),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sport, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                  Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
              color: selected ? color : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
