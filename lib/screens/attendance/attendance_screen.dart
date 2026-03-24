import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../../providers/attendance_provider.dart';
import '../../providers/auth_provider.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _scanning = false;
  bool _scanned = false;
  final _subjectCtrl = TextEditingController();
  final _roomCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AttendanceProvider>().fetchMyAttendance();
    });
  }

  @override
  Widget build(BuildContext context) {
    final att = context.watch<AttendanceProvider>();
    final auth = context.watch<AuthProvider>();
    final isFaculty = auth.role == 'faculty' || auth.role == 'admin';

    return PopScope(
      canPop: false,
      onPopInvoked: (_) => context.go('/dashboard'),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Attendance'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/dashboard'),
          ),
          bottom: TabBar(controller: _tabs, tabs: [
            Tab(text: isFaculty ? 'Generate QR' : 'Scan QR'),
            const Tab(text: 'My Records'),
          ]),
        ),
        body: TabBarView(controller: _tabs, children: [
          isFaculty ? _buildGenerateTab(att) : _buildScanTab(att),
          _buildRecordsTab(att),
        ]),
      ),
    );
  }

  Widget _buildScanTab(AttendanceProvider att) {
    if (_scanned) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.check_circle, color: Colors.green, size: 80),
        const SizedBox(height: 16),
        Text(att.message ?? 'Attendance marked!', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 24),
        FilledButton(onPressed: () => setState(() { _scanned = false; _scanning = false; }), child: const Text('Scan another')),
      ]));
    }

    if (_scanning) {
      return Stack(children: [
        MobileScanner(
          onDetect: (capture) async {
            if (_scanned) return;
            final raw = capture.barcodes.first.rawValue;
            if (raw == null) return;
            try {
              final data = jsonDecode(raw);
              final ok = await context.read<AttendanceProvider>().markAttendance(data['sessionId'], data['token']);
              setState(() => _scanned = ok);
            } catch (_) {}
          },
        ),
        Positioned(bottom: 32, left: 0, right: 0, child: Center(
          child: FilledButton.tonal(onPressed: () => setState(() => _scanning = false), child: const Text('Cancel')),
        )),
        Center(child: Container(width: 240, height: 240,
          decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 2), borderRadius: BorderRadius.circular(12)))),
      ]);
    }

    return Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, shape: BoxShape.circle),
        child: Icon(Icons.qr_code_scanner, size: 64, color: Theme.of(context).colorScheme.primary)),
      const SizedBox(height: 24),
      const Text('Scan the QR code displayed by your faculty to mark attendance.',
        textAlign: TextAlign.center, style: TextStyle(fontSize: 15)),
      const SizedBox(height: 32),
      SizedBox(width: double.infinity, height: 52,
        child: FilledButton.icon(
          onPressed: () => setState(() => _scanning = true),
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Open Camera & Scan'),
          style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        ),
      ),
    ]));
  }

  Widget _buildGenerateTab(AttendanceProvider att) {
    return Padding(padding: const EdgeInsets.all(16), child: SingleChildScrollView(child: Column(children: [
      if (att.activeQR != null) ...[
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
          const Text('Active QR Code', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 12),
          _buildQRImage(att.activeQR!['qrImage']),
          const SizedBox(height: 8),
          Text('Subject: ${att.activeQR!['session']?['subject'] ?? ''}',
            style: const TextStyle(fontWeight: FontWeight.w500)),
          Text('Expires: ${att.activeQR!['expiresAt'] ?? ''}',
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: const Text('Show this to students to scan', style: TextStyle(color: Colors.green, fontSize: 12))),
        ]))),
        const SizedBox(height: 16),
      ],
      TextField(controller: _subjectCtrl,
        decoration: const InputDecoration(labelText: 'Subject (e.g. Data Structures)', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: _roomCtrl,
        decoration: const InputDecoration(labelText: 'Room (e.g. Hall A-101)', border: OutlineInputBorder())),
      const SizedBox(height: 16),
      SizedBox(width: double.infinity, height: 52,
        child: FilledButton.icon(
          onPressed: () {
            if (_subjectCtrl.text.isEmpty || _roomCtrl.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please enter subject and room')));
              return;
            }
            context.read<AttendanceProvider>().generateQR(_subjectCtrl.text, _roomCtrl.text);
          },
          icon: const Icon(Icons.qr_code),
          label: const Text('Generate QR Code'),
        ),
      ),
    ])));
  }

  Widget _buildQRImage(String? qrImage) {
    if (qrImage == null) return const CircularProgressIndicator();
    try {
      final base64Str = qrImage.contains(',') ? qrImage.split(',')[1] : qrImage;
      final Uint8List bytes = base64Decode(base64Str);
      return Image.memory(bytes, height: 200, width: 200);
    } catch (e) {
      return Container(height: 200, width: 200,
        color: Colors.grey[200],
        child: const Center(child: Text('QR Generated!\nShow to students', textAlign: TextAlign.center)));
    }
  }

  Widget _buildRecordsTab(AttendanceProvider att) {
    if (att.loading) return const Center(child: CircularProgressIndicator());
    if (att.records.isEmpty && att.stats.isEmpty) {
      return const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.assignment_outlined, size: 64, color: Colors.grey),
        SizedBox(height: 12),
        Text('No attendance records yet', style: TextStyle(color: Colors.grey)),
      ]));
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (att.stats.isNotEmpty) ...[
        const Text('Subject-wise Attendance', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        const SizedBox(height: 8),
        ...att.stats.map((s) {
          final pct = s['percentage'] as int;
          final color = pct >= 85 ? Colors.green : pct >= 75 ? Colors.orange : Colors.red;
          return Card(margin: const EdgeInsets.only(bottom: 8),
            child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(s['subject'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('$pct%', style: TextStyle(color: color, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              LinearProgressIndicator(value: pct / 100, color: color,
                backgroundColor: color.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
              const SizedBox(height: 4),
              Text('${s['present']} / ${s['total']} classes', style: const TextStyle(fontSize: 11)),
            ])));
        }),
        const SizedBox(height: 16),
        const Text('Recent Records', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        const SizedBox(height: 8),
      ],
      ...att.records.take(20).map((r) => ListTile(
        leading: Icon(r['status'] == 'present' ? Icons.check_circle : Icons.cancel,
          color: r['status'] == 'present' ? Colors.green : Colors.red),
        title: Text(r['subject'] ?? ''),
        subtitle: Text(r['markedAt']?.toString().substring(0, 10) ?? ''),
        trailing: Chip(label: Text(r['status'] ?? '', style: const TextStyle(fontSize: 11))),
      )),
    ]);
  }

  @override
  void dispose() { _tabs.dispose(); _subjectCtrl.dispose(); _roomCtrl.dispose(); super.dispose(); }
}