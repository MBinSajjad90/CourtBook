import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/venue.dart';
import '../../core/services/api_client.dart';
import '../venue_detail/venue_detail_screen.dart';

class SavedVenuesScreen extends StatefulWidget {
  final List<Venue> allVenues;
  const SavedVenuesScreen({super.key, required this.allVenues});

  @override
  State<SavedVenuesScreen> createState() => _SavedVenuesScreenState();
}

class _SavedVenuesScreenState extends State<SavedVenuesScreen> {
  @override
  Widget build(BuildContext context) {
    final saved = widget.allVenues
        .where((v) => CourtBookApi.instance.isSaved(v.id))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Courts', style: TextStyle(fontWeight: FontWeight.w800))),
      body: saved.isEmpty
          ? const Center(
              child: Text(
                'No saved courts yet.\nTap the heart icon on any court to bookmark it.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: saved.length,
              itemBuilder: (_, i) {
                final v = saved[i];
                return ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  tileColor: AppColors.surface,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  title: Text(v.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${v.sport} • ${v.distanceKm} km • Rs ${v.hourlyPkr}/hr',
                      style: const TextStyle(color: AppColors.textMuted)),
                  trailing: IconButton(
                    icon: const Icon(Icons.favorite_rounded, color: AppColors.red),
                    onPressed: () {
                      setState(() => CourtBookApi.instance.toggleSaved(v.id));
                    },
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => VenueDetailScreen(venue: v)),
                  ),
                );
              },
            ),
    );
  }
}
