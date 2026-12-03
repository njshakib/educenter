import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LikeButtons extends StatelessWidget {
  final String videoId;
  const LikeButtons({super.key, required this.videoId});

  // One reaction per user per video (document id = videoId_userId).
  // Tapping the same button again sets the type to 'none' (reaction removed).
  Future<void> _react(BuildContext context, String type, String current) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final newType = current == type ? 'none' : type;
    try {
      await FirebaseFirestore.instance
          .collection('likes')
          .doc('${videoId}_$uid')
          .set({
        'videoId': videoId,
        'userId': uid,
        'type': newType,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save, please try again')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('likes')
          .where('videoId', isEqualTo: videoId)
          .snapshots(),
      builder: (context, snapshot) {
        int likes = 0;
        int dislikes = 0;
        String mine = 'none';
        for (final d in snapshot.data?.docs ?? []) {
          final data = d.data();
          final type = data['type'];
          if (type == 'like') likes++;
          if (type == 'dislike') dislikes++;
          if (data['userId'] == uid) mine = (type ?? 'none') as String;
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _react(context, 'like', mine),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      mine == 'like'
                          ? Icons.thumb_up
                          : Icons.thumb_up_outlined,
                      color: mine == 'like' ? Colors.green : Colors.white54,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text('$likes',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 18),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _react(context, 'dislike', mine),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      mine == 'dislike'
                          ? Icons.thumb_down
                          : Icons.thumb_down_outlined,
                      color:
                          mine == 'dislike' ? Colors.redAccent : Colors.white54,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text('$dislikes',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}