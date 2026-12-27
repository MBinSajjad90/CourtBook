import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/data/mock_venues.dart';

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sports Laws (Offline)', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              backgroundColor: _romanUrdu ? AppColors.primary : AppColors.surface2,
              label: Text(
                _romanUrdu ? 'Roman Urdu' : 'English',
                style: TextStyle(
                  color: _romanUrdu ? AppColors.background : Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => setState(() => _romanUrdu = !_romanUrdu),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, color: AppColors.textMuted),
                hintText: 'Search LBW, wall catch, double dribble...',
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['All', 'Cricket', 'Badminton', 'Basketball'].map((s) {
                final selected = _selectedSport == s;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface2,
                    labelStyle: TextStyle(
                      color: selected ? AppColors.background : Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _selectedSport = s),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final law = filtered[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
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
                      Text(
                        law.title,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _romanUrdu ? law.summaryUr : law.summaryEn,
                        style: const TextStyle(color: AppColors.textMuted, height: 1.45),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
