import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'anim.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'live_class_screen.dart';
import 'free_class_screen.dart';
import 'branch_screen.dart';
import 'doubt_screen.dart';

class HomeScreen extends StatefulWidget {
  final String selectedClass;
  const HomeScreen({super.key, required this.selectedClass});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _bannerController = PageController();
  int _currentBanner = 0;

  // API + pagination state
  static const String _baseUrl = 'http://192.168.0.5:3000';
  static const int _pageSize = 2;
  int _currentPage = 1;
  bool _hasMore = false;
  bool _isLoading = false;
  String? _error;
  final List<Map<String, dynamic>> batches = [];

  // The third banner opens the offline branch map
  final List<Map<String, String>> banners = [
    {
      'title': 'নতুন ব্যাচ শুরু হচ্ছে',
      'subtitle': 'এসএসসি ২০২৭ এর জন্য সম্পূর্ণ প্রস্তুতি',
      'tag': '৫০০+ লাইভ ক্লাস | ২০+ টেস্ট',
      'date': '৩০ সেপ্টেম্বর থেকে শুরু',
    },
    {
      'title': 'বিশেষ ছাড়ে ভর্তি চলছে',
      'subtitle': 'সীমিত সময়ের জন্য অফার',
      'tag': 'সকল বিষয় কভার',
      'date': 'আজই এনরোল করুন',
    },
    {
      'title': 'অফলাইন ব্রাঞ্চ',
      'subtitle': 'সরাসরি এসে ক্লাস করার সুযোগ',
      'tag': 'ঢাকা • চট্টগ্রাম',
      'date': 'ম্যাপে লোকেশন দেখুন',
      'button': 'ম্যাপে দেখুন',
      'action': 'branches',
    },
  ];

  final List<Map<String, String>> feedbacks = [
    {
      'quote':
          'এই প্ল্যাটফর্মটা সত্যিই অসাধারণ, পড়াশোনায় অনেক সাহায্য করেছে। ধন্যবাদ সকল শিক্ষককে।',
      'name': 'রাফসান আহমেদ',
      'batch': 'Class 10',
    },
    {
      'quote':
          'লেকচারগুলো খুব সহজভাবে বোঝানো হয়, আর ডাউট সলভ করাও অনেক সহজ হয়ে গেছে।',
      'name': 'নুসরাত জাহান',
      'batch': 'Class 9',
    },
    {
      'quote':
          'পরীক্ষার আগে রিভিশনের জন্য এই অ্যাপটা খুবই কাজে লেগেছে, সময়মতো সব টপিক শেষ করতে পেরেছি।',
      'name': 'তানভীর হাসান',
      'batch': 'Class 10',
    },
    {
      'quote':
          'শিক্ষকরা এত সুন্দরভাবে বুঝিয়ে দেন যে কঠিন বিষয়ও সহজ মনে হয়। আমার রেজাল্ট অনেক ভালো হয়েছে।',
      'name': 'ফারিয়া ইসলাম',
      'batch': 'Class 8',
    },
    {
      'quote':
          'ফ্রি নোট আর প্র্যাকটিস টেস্টগুলো সত্যিই অনেক উপকারী, প্রতিদিন পড়ার অভ্যাস তৈরি হয়ে গেছে।',
      'name': 'সাকিব আল হাসান',
      'batch': 'Class 9',
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchBatches();
  }

  @override
  void dispose() {
    _bannerController.dispose();
    super.dispose();
  }

  // Fetch one page of batches from the GraphQL endpoint
  Future<void> _fetchBatches() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      // The app asks for exactly the fields it needs
      const query = r'''
        query ($page: Int!, $limit: Int!) {
          batches(page: $page, limit: $limit) {
            hasMore
            data {
              name
              tag
              lang
              desc
              oldPrice
              newPrice
              color
            }
          }
        }
      ''';
      final response = await http
          .post(
            Uri.parse('$_baseUrl/graphql'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'query': query,
              'variables': {'page': _currentPage, 'limit': _pageSize},
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final json = jsonDecode(utf8.decode(response.bodyBytes));
        final result = json['data']['batches'];
        final List data = result['data'];
        setState(() {
          for (final item in data) {
            final map = Map<String, dynamic>.from(item);
            map['color'] = Color(
                int.parse(map['color'].toString().replaceFirst('#', '0xFF')));
            batches.add(map);
          }
          _hasMore = result['hasMore'] == true;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Server error: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'ডাটা আনা যায়নি। ইন্টারনেট/সার্ভার চেক করুন।';
        _isLoading = false;
      });
    }
  }

  void _loadMore() {
    _currentPage++;
    _fetchBatches();
  }

  Widget _buildQuickButton(IconData icon, String label, Color color,
      {VoidCallback? onTap, int index = 0}) {
    return Pressable(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 55,
            height: 55,
            decoration: const BoxDecoration(
              color: Color(0xFF1E293B),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    ).enter(index: index);
  }

  Widget _buildBatchCard(Map<String, dynamic> batch) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            decoration: BoxDecoration(
              color: batch['color'] as Color,
              borderRadius: BorderRadius.circular(10),
            ),
            width: double.infinity,
            child: Text(
              batch['name'] as String,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  batch['lang'] as String,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  batch['tag'] as String,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            batch['desc'] as String,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '৳${batch['newPrice']}/মাস',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '৳${batch['oldPrice']}',
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 13,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('কিনুন', style: TextStyle(fontSize: 14)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: Colors.white38),
                  ),
                  child: const Text('বিস্তারিত',
                      style: TextStyle(fontSize: 14, color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'বর্তমান লক্ষ্য',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          widget.selectedClass,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down,
                            color: Colors.white),
                        const Spacer(),
                        const Icon(Icons.local_fire_department,
                            color: Colors.orange, size: 22),
                        const SizedBox(width: 4),
                        const Text('০', style: TextStyle(color: Colors.white)),
                        const SizedBox(width: 16),
                        IconButton(
                          icon: const Icon(Icons.logout,
                              color: Colors.white70),
                          tooltip: 'Logout',
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                            if (!context.mounted) return;
                            Navigator.pushAndRemoveUntil(
                              context,
                              fadeSlideRoute(const LoginScreen()),
                              (route) => false,
                            );
                          },
                        ),
                        const SizedBox(width: 16),
                        Pressable(
                          onTap: () {
                            Navigator.push(
                              context,
                              fadeSlideRoute(const ProfileScreen()),
                            );
                          },
                          // Shows the profile photo saved in Firestore
                          child: StreamBuilder<
                              DocumentSnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(FirebaseAuth.instance.currentUser?.uid ??
                                    'none')
                                .snapshots(),
                            builder: (context, snapshot) {
                              final photoUrl =
                                  snapshot.data?.data()?['photoUrl']
                                      as String?;
                              return CircleAvatar(
                                radius: 16,
                                backgroundColor: Colors.blueGrey,
                                backgroundImage: photoUrl != null
                                    ? NetworkImage(photoUrl)
                                    : null,
                                child: photoUrl == null
                                    ? const Icon(Icons.person,
                                        color: Colors.white, size: 18)
                                    : null,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ).enter(index: 0),
              const SizedBox(height: 16),

              // Search bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.search, color: Colors.grey),
                      SizedBox(width: 10),
                      Text(
                        'Search for batches',
                        style: TextStyle(color: Colors.grey, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ).enter(index: 1),
              const SizedBox(height: 20),

              // Banner carousel
              SizedBox(
                height: 180,
                child: PageView.builder(
                  controller: _bannerController,
                  itemCount: banners.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentBanner = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    final banner = banners[index];
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF7C2D12), Color(0xFF1E1B4B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            banner['title']!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            banner['subtitle']!,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 13),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.white54),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              banner['tag']!,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Pressable(
                                onTap: () {
                                  if (banner['action'] == 'branches') {
                                    Navigator.push(
                                      context,
                                      fadeSlideRoute(const BranchScreen()),
                                    );
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.amber,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    banner['button'] ?? 'এনরোল করুন',
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                              Text(
                                banner['date']!,
                                style: const TextStyle(
                                    color: Colors.amber, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ).enter(index: 2),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(banners.length, (index) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _currentBanner == index ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: _currentBanner == index
                          ? Colors.blueAccent
                          : Colors.white24,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),

              // Quick access buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                      _buildQuickButton(
                      Icons.smart_toy,
                      'ডাউট সলভার',
                      Colors.greenAccent,
                      index: 3,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DoubtScreen(
                              selectedClass: widget.selectedClass,
                              baseUrl: _baseUrl,
                            ),
                          ),
                        );
                      },
                    ),
                    _buildQuickButton(
                      Icons.menu_book_rounded,
                      'Question Bank',
                      Colors.orangeAccent,
                      index: 4,
                    ),
                    _buildQuickButton(
                      Icons.live_tv,
                      'লাইভ ক্লাস',
                      Colors.pinkAccent,
                      index: 5,
                      onTap: () {
                        Navigator.push(
                          context,
                          fadeSlideRoute(const LiveClassScreen()),
                        );
                      },
                    ),
                    _buildQuickButton(
                      Icons.ondemand_video,
                      'ফ্রী ক্লাস',
                      Colors.lightBlueAccent,
                      index: 6,
                      onTap: () {
                        Navigator.push(
                          context,
                          fadeSlideRoute(const FreeClassScreen()),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Popular batches (loaded through GraphQL with pagination)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'জনপ্রিয় ব্যাচসমূহ',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    // Cards of each loaded page animate in one after another
                    ...batches.asMap().entries.map(
                          (e) => _buildBatchCard(e.value)
                              .enter(index: e.key % _pageSize),
                        ),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    if (_hasMore && !_isLoading)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _loadMore,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(color: Colors.blueAccent),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'আরো দেখুন',
                            style: TextStyle(
                                color: Colors.blueAccent, fontSize: 14),
                          ),
                        ),
                      ),
                    if (!_hasMore && !_isLoading && batches.isNotEmpty)
                      const Text(
                        'সব ব্যাচ দেখানো হয়েছে',
                        style: TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Feedback section
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'শিক্ষার্থীদের মতামত',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 190,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: feedbacks.length,
                  itemBuilder: (context, index) {
                    final fb = feedbacks[index];
                    final card = Container(
                      width: 260,
                      margin: const EdgeInsets.only(right: 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.format_quote,
                              color: Colors.white24, size: 28),
                          const SizedBox(height: 6),
                          Expanded(
                            child: Text(
                              fb['quote']!,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13),
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            children: [
                              const CircleAvatar(
                                radius: 14,
                                backgroundColor: Colors.blueGrey,
                                child: Icon(Icons.person,
                                    color: Colors.white, size: 16),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    fb['name']!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    fb['batch']!,
                                    style: const TextStyle(
                                        color: Colors.white38, fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                    // Animate only the first three cards to keep scrolling smooth
                    return index < 3 ? card.enter(index: index) : card;
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}