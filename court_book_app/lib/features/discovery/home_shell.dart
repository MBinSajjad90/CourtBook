import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/data/mock_venues.dart';
import '../../core/models/venue.dart';
import '../../core/services/api_client.dart';
import '../chat/chat_screen.dart';
import '../owner_portal/owner_dashboard_screen.dart';
import '../profile/profile_screen.dart';
import '../sports_laws/sports_laws_screen.dart';
import '../venue_detail/venue_detail_screen.dart';
import 'filter_sheet.dart';
import 'map_explorer_screen.dart';
import 'saved_venues_screen.dart';

/// Main 5-tab Shell: Home | Map | Laws | Chats | Profile (Blueprint v2.0 Pages 13–15)
class HomeShell extends StatefulWidget {
  final bool initialOwnerMode;
  const HomeShell({super.key, this.initialOwnerMode = false});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  late bool _isOwnerMode;
  String _searchQuery = '';
  VenueFilterResult _filter = const VenueFilterResult(
    radiusKm: 3.0,
    sport: 'All',
    maxPricePkr: 5000,
    floodlightsOnly: false,
    generatorOnly: false,
    freeTonightOnly: false,
  );
  List<Venue> _venues = List.of(CourtBookData.venues);
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _isOwnerMode = widget.initialOwnerMode || CourtBookApi.instance.userRole == 'owner';
    _loadNearby();
  }

  Future<void> _loadNearby() async {
    setState(() => _loading = true);
    final res = await CourtBookApi.instance.fetchNearbyVenues(
      radiusKm: _filter.radiusKm,
      sport: _filter.sport,
      freeTodayOnly: _filter.freeTonightOnly,
    );
    if (!mounted) return;
    setState(() {
      _venues = res;
      _loading = false;
    });
  }

  List<Venue> get _filteredVenues {
    final q = _searchQuery.trim().toLowerCase();
    return _venues.where((v) {
      if (v.distanceKm > _filter.radiusKm) return false;
      if (_filter.sport != 'All' &&
          !v.sport.toLowerCase().contains(_filter.sport.toLowerCase())) {
        return false;
      }
      if (v.hourlyPkr > _filter.maxPricePkr) return false;
      if (_filter.floodlightsOnly && !v.hasFloodlights) return false;
      if (_filter.generatorOnly && !v.hasGenerator) return false;
      if (_filter.freeTonightOnly && v.freeSlotsCount == 0) return false;
      if (q.isNotEmpty &&
          !v.name.toLowerCase().contains(q) &&
          !v.area.toLowerCase().contains(q) &&
          !v.sport.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openFilters() async {
    final updated = await showModalBottomSheet<VenueFilterResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => FilterBottomSheet(current: _filter),
    );
    if (updated != null) {
      setState(() => _filter = updated);
      await _loadNearby();
    }
  }

  void _openVenue(Venue v) {
    CourtBookApi.instance.logLead(v.id, 'view');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => VenueDetailScreen(venue: v)),
    ).then((_) => setState(() {}));
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'A';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Widget _buildDiscoveryTab() {
    final venues = _filteredVenues;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 18),
                const SizedBox(width: 4),
                Text(
                  'Gulshan, ${CourtBookApi.instance.userCity}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            Text(
              'GPS on • ${_filter.radiusKm.toInt()} km radius',
              style: const TextStyle(fontSize: 11, color: AppColors.lime, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Filters',
            icon: const Icon(Icons.tune_rounded, color: AppColors.lime),
            onPressed: _openFilters,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => setState(() => _tab = 4),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.purple,
                child: Text(
                  _initials(CourtBookApi.instance.userName),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadNearby,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
                hintText: 'Search indoor nets, areas, badminton...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.favorite_border_rounded, color: AppColors.textMuted, size: 20),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SavedVenuesScreen(allVenues: _venues)),
                    ).then((_) => setState(() {}));
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Screen 05 Featured Promoted Home Banner with decorative circle
            GestureDetector(
              onTap: () => _openVenue(_venues.isNotEmpty ? _venues.first : CourtBookData.venues.first),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -24,
                      top: -20,
                      child: Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FEATURED BANNER',
                            style: TextStyle(
                              color: AppColors.background,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.9,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Star Indoor Arena',
                            style: TextStyle(
                              color: AppColors.background,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            '20% OFF tonight 10–11 PM • 1.4 km (Not Far)',
                            style: TextStyle(
                              color: AppColors.background,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: ['All', 'Cricket', 'Badminton', 'Basketball'].map((sport) {
                  final selected = _filter.sport == sport;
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
                      onSelected: (_) {
                        setState(() {
                          _filter = VenueFilterResult(
                            radiusKm: _filter.radiusKm,
                            sport: sport,
                            maxPricePkr: _filter.maxPricePkr,
                            floodlightsOnly: _filter.floodlightsOnly,
                            generatorOnly: _filter.generatorOnly,
                            freeTonightOnly: _filter.freeTonightOnly,
                          );
                        });
                        _loadNearby();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Near You • 2–3 km (${venues.length})',
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _tab = 1),
                  child: const Text(
                    'See all',
                    style: TextStyle(color: AppColors.lime, fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (venues.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(
                  child: Text(
                    'No courts match your filter. Try increasing the km radius.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
              )
            else
              ...venues.map(_venueCard),
          ],
        ),
      ),
    );
  }

  Widget _venueCard(Venue v) {
    final saved = CourtBookApi.instance.isSaved(v.id);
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          v.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => CourtBookApi.instance.toggleSaved(v.id)),
                        child: Icon(
                          saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: saved ? AppColors.red : AppColors.textMuted,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${v.sport} • ${v.area} • ${v.distanceKm} km${v.distanceKm <= 3 ? " (Not Far)" : ""}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'Rs ${v.hourlyPkr}/hr',
                        style: const TextStyle(
                          color: AppColors.lime,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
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
                            fontSize: 11,
                          ),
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
      _isOwnerMode ? const OwnerDashboardScreen() : _buildDiscoveryTab(),
      MapExplorerScreen(
        venues: _venues,
        initialRadiusKm: _filter.radiusKm,
        onRadiusChanged: (r) {
          setState(() {
            _filter = VenueFilterResult(
              radiusKm: r,
              sport: _filter.sport,
              maxPricePkr: _filter.maxPricePkr,
              floodlightsOnly: _filter.floodlightsOnly,
              generatorOnly: _filter.generatorOnly,
              freeTonightOnly: _filter.freeTonightOnly,
            );
          });
          _loadNearby();
        },
      ),
      const SportsLawsScreen(),
      const ChatScreen(
        venueId: 'v-star-indoor',
        venueName: 'Star Indoor Arena',
        ownerName: 'Ahmed Khan',
      ),
      ProfileScreen(
        isOwnerMode: _isOwnerMode,
        allVenues: _venues,
        onModeChanged: (ownerMode) {
          setState(() {
            _isOwnerMode = ownerMode;
            CourtBookApi.instance.userRole = ownerMode ? 'owner' : 'player';
            _tab = 0;
          });
        },
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.22),
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.map_rounded), label: 'Map'),
          NavigationDestination(icon: Icon(Icons.gavel_rounded), label: 'Laws'),
          NavigationDestination(icon: Icon(Icons.chat_rounded), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
