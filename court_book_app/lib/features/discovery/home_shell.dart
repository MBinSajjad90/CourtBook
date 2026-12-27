import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/data/mock_venues.dart';
import '../../core/models/venue.dart';
import '../chat/chat_screen.dart';
import '../owner_portal/owner_dashboard_screen.dart';
import '../sports_laws/sports_laws_screen.dart';
import '../venue_detail/venue_detail_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  String _selectedSport = 'All';
  double _maxKm = 3.0;

  Widget _buildDiscoveryTab() {
    final venues = CourtBookData.venues.where((v) {
      final sportOk = _selectedSport == 'All' || v.sport.contains(_selectedSport);
      final distOk = v.distanceKm <= _maxKm;
      return sportOk && distOk;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.location_on_rounded, color: AppColors.primary, size: 18),
                SizedBox(width: 4),
                Text('Gulshan, Lahore', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ],
            ),
            Text('GPS Active • Showing nearby courts (2–3 km)',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              backgroundColor: AppColors.surface2,
              label: Text('≤ ${_maxKm.toInt()} km',
                  style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700)),
              onPressed: () {
                setState(() => _maxKm = _maxKm == 3.0 ? 10.0 : 3.0);
              },
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Featured Promoted Home Banner
          GestureDetector(
            onTap: () => _openVenue(CourtBookData.venues.first),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('FEATURED COURT BANNER',
                      style: TextStyle(
                          color: AppColors.background,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8)),
                  SizedBox(height: 4),
                  Text('Star Indoor Arena',
                      style: TextStyle(
                          color: AppColors.background, fontSize: 22, fontWeight: FontWeight.w900)),
                  SizedBox(height: 2),
                  Text('20% OFF tonight 10–11 PM • 1.4 km away (Not Far)',
                      style: TextStyle(color: AppColors.background, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Sport Filter Chips
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['All', 'Cricket', 'Badminton', 'Basketball'].map((sport) {
                final selected = _selectedSport == sport;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(sport),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface2,
                    labelStyle: TextStyle(
                      color: selected ? AppColors.background : Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _selectedSport = sport),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Near You (${venues.length} Courts)',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const Spacer(),
              const Text('Find your court, Book your game',
                  style: TextStyle(color: AppColors.lime, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          ...venues.map(_venueCard),
        ],
      ),
    );
  }

  void _openVenue(Venue v) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => VenueDetailScreen(venue: v)),
    ).then((_) => setState(() {}));
  }

  Widget _venueCard(Venue v) {
    return GestureDetector(
      onTap: () => _openVenue(v),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surface2),
        ),
        child: Row(
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(colors: [Color(0xFF064E3B), Color(0xFF0F766E)]),
              ),
              child: const Icon(Icons.sports_cricket_rounded, color: AppColors.lime, size: 36),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text('${v.sport} • ${v.area} • ${v.distanceKm} km',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text('Rs ${v.hourlyPkr}/hr',
                          style: const TextStyle(
                              color: AppColors.lime, fontWeight: FontWeight.w800, fontSize: 14)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${v.freeSlotsCount} Free Slots',
                          style: const TextStyle(
                              color: AppColors.background,
                              fontWeight: FontWeight.w800,
                              fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDiscoveryTab(),
      const SportsLawsScreen(),
      const ChatScreen(venueName: 'Star Indoor Arena', ownerName: 'Ahmed Khan'),
      const OwnerDashboardScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.22),
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Courts'),
          NavigationDestination(icon: Icon(Icons.gavel_rounded), label: 'Laws'),
          NavigationDestination(icon: Icon(Icons.chat_rounded), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.storefront_rounded), label: 'Owner'),
        ],
      ),
    );
  }
}
