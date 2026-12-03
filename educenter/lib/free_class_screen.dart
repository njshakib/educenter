import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'comment_sheet.dart';
import 'free_classes.dart';
import 'like_buttons.dart';
import 'star_rating.dart';

class FreeClassScreen extends StatefulWidget {
  const FreeClassScreen({super.key});

  @override
  State<FreeClassScreen> createState() => _FreeClassScreenState();
}

class _FreeClassScreenState extends State<FreeClassScreen> {
  YoutubePlayerController? _controller;
  String? _playingId;

  // Convert a number to Bangla digits
  String _bn(int n) {
    const digits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    return n.toString().split('').map((c) => digits[int.parse(c)]).join();
  }

  void _play(FreeClass c) {
    final id = YoutubePlayerController.convertUrlToId(c.url);
    if (id == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Invalid video link')));
      return;
    }
    if (_controller == null) {
      _controller = YoutubePlayerController.fromVideoId(
        videoId: id,
        autoPlay: true,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: true,
        ),
      );
    } else {
      _controller!.loadVideoById(videoId: id);
    }
    setState(() => _playingId = id);

    // Increase the watch count for this video
    FirebaseFirestore.instance
        .collection('video_views')
        .doc(id)
        .set({'count': FieldValue.increment(1)}, SetOptions(merge: true))
        .catchError((_) {});
  }

  @override
  void dispose() {
    _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('ফ্রী ক্লাস', style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          // Video player stays pinned on top
          if (_controller != null)
            YoutubePlayer(
              controller: _controller!,
              aspectRatio: 16 / 9,
            )
          else
            Container(
              height: 210,
              width: double.infinity,
              color: const Color(0xFF1E293B),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_circle_outline,
                      color: Colors.white38, size: 56),
                  SizedBox(height: 8),
                  Text('ক্লাস বেছে নিন',
                      style: TextStyle(color: Colors.white54)),
                ],
              ),
            ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('video_views')
                  .snapshots(),
              builder: (context, snapshot) {
                final counts = <String, int>{};
                for (final d in snapshot.data?.docs ?? []) {
                  counts[d.id] = (d.data()['count'] ?? 0) as int;
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: freeClasses.length,
                  itemBuilder: (context, i) {
                    final c = freeClasses[i];
                    final id = YoutubePlayerController.convertUrlToId(c.url);
                    final count = counts[id] ?? 0;
                    final selected = id != null && id == _playingId;
                    return GestureDetector(
                      onTap: () => _play(c),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? Colors.blueAccent
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 110,
                              height: 70,
                              decoration: BoxDecoration(
                                color: c.color.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.play_arrow,
                                      color: Colors.black),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.subject,
                                    style: TextStyle(
                                      color: c.color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    c.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${c.date} • ${_bn(count)} বার দেখা হয়েছে',
                                    style: const TextStyle(
                                        color: Colors.white54, fontSize: 12),
                                  ),
                                  if (id != null) ...[
                                    const SizedBox(height: 6),
                                    // FittedBox shrinks the rows if the card is narrow
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          StarRating(videoId: id),
                                          const SizedBox(height: 4),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              LikeButtons(videoId: id),
                                              const SizedBox(width: 18),
                                              CommentButton(videoId: id),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                        // Card slides up and fades in, one after another
                        .animate(delay: (120 * i).ms)
                        .fadeIn(duration: 500.ms)
                        .slideY(begin: 0.2, end: 0, duration: 500.ms);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}