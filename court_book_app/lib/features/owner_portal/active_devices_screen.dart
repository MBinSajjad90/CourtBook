import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_client.dart';

class ActiveDevicesScreen extends StatefulWidget {
  const ActiveDevicesScreen({super.key});

  @override
  State<ActiveDevicesScreen> createState() => _ActiveDevicesScreenState();
}

class _ActiveDevicesScreenState extends State<ActiveDevicesScreen> {
  List<Map<String, dynamic>> _sessions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await CourtBookApi.instance.fetchActiveSessions();
    if (!mounted) return;
    setState(() {
      _sessions = list;
      _loading = false;
    });
  }

  Future<void> _revoke(String id, String label) async {
    await CourtBookApi.instance.revokeSession(id);
    if (!mounted) return;
    setState(() => _sessions.removeWhere((s) => s['id'] == id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Revoked access for "$label"')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Logged-in Devices')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: const Text(
                    '1 Owner ID → Multiple Phones:\n'
                    'View insights & fees at home while your site manager manages live slots and player chats at the court.',
                    style: TextStyle(color: AppColors.lime, fontSize: 13, height: 1.45),
                  ),
                ),
                const SizedBox(height: 16),
                ..._sessions.map((s) {
                  final isCurrent = s['isCurrent'] == true || s['id'] == CourtBookApi.instance.sessionId;
                  final label = s['deviceLabel']?.toString() ?? 'Mobile Device';
                  final model = s['deviceModel']?.toString() ?? 'Android Phone';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.smartphone_rounded, color: AppColors.primary, size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                              Text(model, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                              const Text('Synced • Chat, Fees & Slot Alerts ON',
                                  style: TextStyle(color: AppColors.primary, fontSize: 11.5)),
                            ],
                          ),
                        ),
                        if (isCurrent)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text('This Phone',
                                style: TextStyle(
                                    color: AppColors.background, fontWeight: FontWeight.w800, fontSize: 11)),
                          )
                        else
                          TextButton(
                            onPressed: () => _revoke(s['id'].toString(), label),
                            child: const Text('Revoke',
                                style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w800)),
                          ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Manager can log in with your +92 number & OTP to link their site phone!'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_to_home_screen_rounded),
                  label: const Text('+ Add Manager Device (OTP)'),
                ),
              ],
            ),
    );
  }
}
