import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/bus_provider.dart';

class BusScreen extends StatefulWidget {
  const BusScreen({super.key});
  @override
  State<BusScreen> createState() => _BusScreenState();
}

class _BusScreenState extends State<BusScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<BusProvider>().startLiveTracking());
  }

  @override
  void dispose() {
    context.read<BusProvider>().stopLiveTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final buses = context.watch<BusProvider>().buses;

    return PopScope(
      canPop: false,
      onPopInvoked: (_) => context.go('/dashboard'),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bus Tracking'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/dashboard'),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => context.read<BusProvider>().fetch()),
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 6, height: 6,
                  decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                const SizedBox(width: 4),
                const Text('Live', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
          ],
        ),
        body: buses.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                Container(
                  height: 200, margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12)),
                  child: Stack(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        'https://api.mapbox.com/styles/v1/mapbox/streets-v11/static/77.5946,12.9716,12,0/600x200?access_token=pk.placeholder',
                        fit: BoxFit.cover, width: double.infinity,
                        errorBuilder: (_, __, ___) => Center(child: Column(
                          mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.map, size: 40, color: Colors.grey),
                          const SizedBox(height: 8),
                          const Text('Map View', style: TextStyle(color: Colors.grey)),
                          const Text('Add Google Maps API key for live map',
                            style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ])),
                      ),
                    ),
                    ...buses.asMap().entries.map((entry) {
                      final colors = [Colors.purple, Colors.orange, Colors.red];
                      return Positioned(
                        left: 80.0 + entry.key * 120, top: 80,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors[entry.key % colors.length],
                            borderRadius: BorderRadius.circular(8)),
                          child: Text('B${entry.key + 1}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                        ),
                      );
                    }),
                  ]),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Align(alignment: Alignment.centerLeft,
                    child: Text('Active Buses', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)))),
                const SizedBox(height: 8),
                Expanded(child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: buses.length,
                  itemBuilder: (_, i) => _busCard(context, buses[i], i),
                )),
              ]),
      ),
    );
  }

  Widget _busCard(BuildContext context, Map<String, dynamic> bus, int idx) {
    final statusColors = {
      'on-route': Colors.green, 'delayed': Colors.orange,
      'idle': Colors.grey, 'returning': Colors.blue
    };
    final busColors = [Colors.purple, Colors.orange, Colors.red];
    final color = busColors[idx % busColors.length];
    final statusColor = statusColors[bus['status']] ?? Colors.grey;

    return Card(margin: const EdgeInsets.only(bottom: 10),
      child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
        Container(width: 44, height: 44,
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Center(child: Text('B${idx + 1}',
            style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 16)))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(bus['busNumber'] ?? 'Bus ${idx + 1}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(bus['route'] ?? '', style: const TextStyle(fontSize: 13)),
          if (bus['estimatedArrival'] != null)
            Text('ETA: ${bus['estimatedArrival']}',
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10)),
          child: Text(bus['status'] ?? '',
            style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600))),
      ])),
    );
  }
}
