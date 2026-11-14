import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class Branch {
  final String city;
  final String area;
  final LatLng point;
  Branch({required this.city, required this.area, required this.point});
}

// Sample branches. Add more by copying one Branch(...) block.
// Coordinates are approximate: check the pin position on the map.
final List<Branch> branches = [
  Branch(
    city: 'ঢাকা',
    area: 'ফার্মগেট',
    point: LatLng(23.7576, 90.3891),
  ),
  Branch(
    city: 'চট্টগ্রাম',
    area: 'চকবাজার',
    point: LatLng(22.3550, 91.8400),
  ),
];

class BranchScreen extends StatefulWidget {
  const BranchScreen({super.key});

  @override
  State<BranchScreen> createState() => _BranchScreenState();
}

class _BranchScreenState extends State<BranchScreen> {
  final MapController _mapController = MapController();
  int _selected = 0;

  // Highlight the tapped branch and move the map to it
  void _select(int i) {
    setState(() => _selected = i);
    _mapController.move(branches[i].point, 15);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('অফলাইন ব্রাঞ্চ',
            style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 320,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: branches[0].point,
                    initialZoom: 15,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.educenter',
                    ),
                    MarkerLayer(
                      markers: List.generate(branches.length, (i) {
                        final selected = i == _selected;
                        return Marker(
                          point: branches[i].point,
                          width: 50,
                          height: 50,
                          alignment: Alignment.topCenter,
                          child: GestureDetector(
                            onTap: () => _select(i),
                            child: Icon(
                              Icons.location_on,
                              color: selected ? Colors.red : Colors.orange,
                              size: selected ? 46 : 36,
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
                // Map data credit required by OpenStreetMap
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    color: Colors.white70,
                    child: const Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 10, color: Colors.black87),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: branches.length,
              itemBuilder: (context, i) {
                final b = branches[i];
                final selected = i == _selected;
                return GestureDetector(
                  onTap: () => _select(i),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            selected ? Colors.blueAccent : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: selected ? Colors.red : Colors.orange,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b.city,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${b.area} ব্রাঞ্চ',
                                style: const TextStyle(
                                    color: Colors.white54, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: Colors.white38),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}