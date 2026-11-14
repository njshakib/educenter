import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class StarRating extends StatelessWidget {
  final String videoId;
  const StarRating({super.key, required this.videoId});

  // One rating per user per video (document id = videoId_userId)
  Future<void> _rate(int value) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirebaseFirestore.instance
        .collection('ratings')
        .doc('${videoId}_$uid')
        .set({
      'videoId': videoId,
      'userId': uid,
      'value': value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('ratings')
          .where('videoId', isEqualTo: videoId)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        double sum = 0;
        int myRating = 0;
        for (final d in docs) {
          final v = (d.data()['value'] as num?)?.toInt() ?? 0;
          sum += v;
          if (d.data()['userId'] == uid) myRating = v;
        }
        final avg = docs.isEmpty ? 0.0 : sum / docs.length;

        return Row(
          children: [
            ...List.generate(5, (i) {
              final star = i + 1;
              return GestureDetector(
                onTap: () => _rate(star),
                child: Icon(
                  star <= myRating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 22,
                ),
              );
            }),
            const SizedBox(width: 8),
            Text(
              docs.isEmpty
                  ? 'No ratings yet'
                  : '${avg.toStringAsFixed(1)} (${docs.length})',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        );
      },
    );
  }
}