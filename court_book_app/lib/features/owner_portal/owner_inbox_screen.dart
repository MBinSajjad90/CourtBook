import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../chat/chat_screen.dart';

class OwnerInboxScreen extends StatelessWidget {
  const OwnerInboxScreen({super.key});

  static const _threads = [
    (name: 'Ali Raza', msg: 'Bhai 9 PM slot free hai?', time: '2m', unread: 2, color: AppColors.purple),
    (name: 'Usman FC', msg: 'Payment sent Rs 2,500, check TID', time: '10m', unread: 1, color: AppColors.blue),
    (name: 'Hamza Sports', msg: 'Kal 6 PM book kar dein please', time: '1h', unread: 0, color: AppColors.amber),
    (name: 'Bilal Team', msg: 'Load-shedding pe generator rate kya hai?', time: '3h', unread: 0, color: AppColors.primary),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Owner Chat Inbox', style: TextStyle(fontWeight: FontWeight.w800)),
            Text('Synced live on Owner (Home) & Manager (Site) phones',
                style: TextStyle(fontSize: 11, color: AppColors.lime)),
          ],
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _threads.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final t = _threads[i];
          return ListTile(
            tileColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: CircleAvatar(
              backgroundColor: t.color,
              child: Text(t.name.substring(0, 2).toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
            title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(t.msg, style: const TextStyle(color: AppColors.textMuted)),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(t.time, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                if (t.unread > 0) ...[
                  const SizedBox(height: 4),
                  CircleAvatar(
                    radius: 10,
                    backgroundColor: AppColors.primary,
                    child: Text('${t.unread}',
                        style: const TextStyle(
                            color: AppColors.background, fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                ],
              ],
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    venueId: 'v-star-indoor',
                    venueName: 'Star Indoor Arena (${t.name})',
                    ownerName: 'Owner/Manager',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
