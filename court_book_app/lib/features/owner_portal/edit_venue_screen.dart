import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/venue.dart';
import '../../shared/widgets/phone_input_field.dart';

/// Screen 19: Edit Venue & Photos (Blueprint v2.0 Page 16)
class EditVenueScreen extends StatefulWidget {
  final Venue venue;
  const EditVenueScreen({super.key, required this.venue});

  @override
  State<EditVenueScreen> createState() => _EditVenueScreenState();
}

class _EditVenueScreenState extends State<EditVenueScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _mgrNameCtrl;
  late final TextEditingController _mgrPhoneCtrl;
  late final TextEditingController _loadCtrl;
  int _photoCount = 2;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.venue.name);
    _rateCtrl = TextEditingController(text: widget.venue.hourlyPkr.toString());
    _mgrNameCtrl = TextEditingController(text: widget.venue.managerName ?? '');
    final rawMgr = (widget.venue.managerPhone ?? '').replaceAll(RegExp(r'\D'), '');
    final mgr10 = rawMgr.length > 10 ? rawMgr.substring(rawMgr.length - 10) : rawMgr;
    _mgrPhoneCtrl = TextEditingController(text: mgr10);
    _loadCtrl = TextEditingController(text: widget.venue.loadsheddingHours ?? '2 hrs (4–6 PM)');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _rateCtrl.dispose();
    _mgrNameCtrl.dispose();
    _mgrPhoneCtrl.dispose();
    _loadCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Venue & Photos')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Venue Photos',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 84,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ...List.generate(_photoCount, (i) {
                  return Container(
                    width: 96,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(colors: [Color(0xFF064E3B), Color(0xFF0F766E)]),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.photo_camera_rounded, color: AppColors.lime),
                        Text('Photo ${i + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  );
                }),
                GestureDetector(
                  onTap: () {
                    setState(() => _photoCount++);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Photo added to gallery preview!')),
                    );
                  },
                  child: Container(
                    width: 86,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary, width: 1.5),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_rounded, color: AppColors.lime, size: 28),
                        Text('Add', style: TextStyle(color: AppColors.lime, fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Venue Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _rateCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Hourly Rate (PKR)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _mgrNameCtrl,
            decoration: const InputDecoration(labelText: 'Site Manager Name'),
          ),
          const SizedBox(height: 12),
          PhoneInputField(
            controller: _mgrPhoneCtrl,
            label: 'Site Manager Phone',
            hintText: '3011234567',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _loadCtrl,
            decoration: const InputDecoration(labelText: 'Load-shedding Hours'),
          ),
          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Venue details updated across all devices!')),
              );
              Navigator.pop(context);
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }
}
