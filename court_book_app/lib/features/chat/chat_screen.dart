import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_client.dart';

class ChatScreen extends StatefulWidget {
  final String venueId;
  final String venueName;
  final String ownerName;

  const ChatScreen({
    super.key,
    required this.venueId,
    required this.venueName,
    required this.ownerName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final List<Map<String, dynamic>> _messages = [
    {'me': true, 'text': 'Salam! 9 PM slot free hai aaj?'},
    {'me': false, 'text': 'Walaikum Salam, ji 9 PM aur 10 PM dono free hain.'},
    {'me': true, 'text': 'Load-shedding mein generator available hai?'},
    {'me': false, 'text': 'Ji bilkul, generator pe Rs 500/hr extra hota hai.'},
  ];

  void _send() {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty) return;
    setState(() {
      _messages.add({'me': true, 'text': txt});
      _ctrl.clear();
    });
    CourtBookApi.instance.sendChatMessage(venueId: widget.venueId, body: txt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.venueName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text(
              '${widget.ownerName} • Synced with Owner & Site Manager',
              style: const TextStyle(fontSize: 11, color: AppColors.primary),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[i];
                final isMe = m['me'] as bool;
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    constraints: const BoxConstraints(maxWidth: 280),
                    decoration: BoxDecoration(
                      color: isMe ? AppColors.primary : AppColors.surface2,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      m['text'] as String,
                      style: TextStyle(
                        color: isMe ? AppColors.background : Colors.white,
                        fontWeight: isMe ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              color: AppColors.surface,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Type a message...'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: AppColors.background),
                      onPressed: _send,
                    ),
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
