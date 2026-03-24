import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/timetable_provider.dart';
import '../../providers/auth_provider.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});
  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  final List<String> _days = ['Monday','Tuesday','Wednesday','Thursday','Friday'];
  int _selectedDay = DateTime.now().weekday - 1 > 4 ? 0 : DateTime.now().weekday - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TimetableProvider>().fetch('CS', '5');
    });
  }

  @override
  Widget build(BuildContext context) {
    final tt = context.watch<TimetableProvider>();
    final auth = context.watch<AuthProvider>();
    final canEdit = auth.role.isNotEmpty;

    return PopScope(
      canPop: false,
      onPopInvoked: (_) => context.go('/dashboard'),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Timetable'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/dashboard'),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => tt.fetch('CS', '5')),
          ],
        ),
        floatingActionButton: canEdit
            ? FloatingActionButton.extended(
                onPressed: () => _showClassForm(context, null),
                icon: const Icon(Icons.add),
                label: const Text('Add Class'))
            : null,
        body: Column(children: [
          SizedBox(height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _days.length,
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => setState(() => _selectedDay = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: _selectedDay == i
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(child: Text(_days[i].substring(0, 3),
                    style: TextStyle(fontWeight: FontWeight.w600,
                      color: _selectedDay == i ? Colors.white : null))),
                ),
              ),
            ),
          ),
          Expanded(
            child: tt.loading
                ? const Center(child: CircularProgressIndicator())
                : _buildDayView(tt, canEdit),
          ),
        ]),
      ),
    );
  }

  Widget _buildDayView(TimetableProvider tt, bool canEdit) {
    final dayName = _days[_selectedDay];
    final entries = tt.entries.where((e) => e['dayOfWeek'] == dayName).toList();
    entries.sort((a, b) => (a['startTime'] ?? '').compareTo(b['startTime'] ?? ''));

    if (entries.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.free_breakfast_outlined, size: 48, color: Colors.grey),
        const SizedBox(height: 12),
        Text('No classes on $dayName', style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 8),
        if (canEdit)
          TextButton.icon(
            onPressed: () => _showClassForm(context, null),
            icon: const Icon(Icons.add),
            label: const Text('Add a class')),
      ]));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      itemBuilder: (_, i) {
        final e = entries[i];
        final now = TimeOfDay.now();
        final start = _parseTime(e['startTime']);
        final end = _parseTime(e['endTime']);
        final isNow = _dayIsToday(dayName) &&
            start != null && end != null &&
            _isBetween(now, start, end);
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          color: isNow ? Theme.of(context).colorScheme.primaryContainer : null,
          child: ListTile(
            leading: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(e['startTime'] ?? '',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              Text(e['endTime'] ?? '',
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
            title: Text(e['subject'] ?? '',
              style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${e['facultyName'] ?? ''} · ${e['room'] ?? ''}'),
            trailing: isNow
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(8)),
                    child: const Text('NOW',
                      style: TextStyle(color: Colors.white, fontSize: 10,
                        fontWeight: FontWeight.w700)))
                : canEdit
                ? PopupMenuButton(
                    icon: const Icon(Icons.more_vert, size: 18),
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: Row(children: [
                        Icon(Icons.edit, size: 16),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ])),
                      const PopupMenuItem(value: 'delete', child: Row(children: [
                        Icon(Icons.delete, size: 16, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Delete', style: TextStyle(color: Colors.red)),
                      ])),
                    ],
                    onSelected: (val) {
                      if (val == 'edit') _showClassForm(context, e);
                      if (val == 'delete') _confirmDelete(context, e['id']);
                    },
                  )
                : null,
          ),
        );
      },
    );
  }

  void _showClassForm(BuildContext context, Map<String, dynamic>? existing) {
    final subjectCtrl = TextEditingController(text: existing?['subject'] ?? '');
    final roomCtrl = TextEditingController(text: existing?['room'] ?? '');
    final facultyCtrl = TextEditingController(text: existing?['facultyName'] ?? '');
    final startCtrl = TextEditingController(text: existing?['startTime'] ?? '');
    final endCtrl = TextEditingController(text: existing?['endTime'] ?? '');
    String selectedDay = existing?['dayOfWeek'] ?? _days[_selectedDay];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StatefulBuilder(builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20,
          MediaQuery.of(context).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(existing == null ? 'Add Class' : 'Edit Class',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 16),
            TextField(controller: subjectCtrl,
              decoration: const InputDecoration(
                labelText: 'Subject', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: facultyCtrl,
              decoration: const InputDecoration(
                labelText: 'Faculty Name', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: roomCtrl,
              decoration: const InputDecoration(
                labelText: 'Room', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: selectedDay,
              decoration: const InputDecoration(
                labelText: 'Day', border: OutlineInputBorder()),
              items: _days.map((d) =>
                DropdownMenuItem(value: d, child: Text(d))).toList(),
              onChanged: (v) => setModalState(() => selectedDay = v!)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextField(controller: startCtrl,
                decoration: const InputDecoration(
                  labelText: 'Start (08:00)',
                  border: OutlineInputBorder()))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: endCtrl,
                decoration: const InputDecoration(
                  labelText: 'End (09:00)',
                  border: OutlineInputBorder()))),
            ]),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  final auth = context.read<AuthProvider>();
                  final tt = context.read<TimetableProvider>();
                  if (subjectCtrl.text.isEmpty || roomCtrl.text.isEmpty ||
                      startCtrl.text.isEmpty || endCtrl.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please fill all fields')));
                    return;
                  }
                  final data = {
                    'subject': subjectCtrl.text.trim(),
                    'facultyId': auth.user?['id'] ?? '',
                    'facultyName': facultyCtrl.text.trim(),
                    'room': roomCtrl.text.trim(),
                    'department': 'CS',
                    'semester': '5',
                    'dayOfWeek': selectedDay,
                    'startTime': startCtrl.text.trim(),
                    'endTime': endCtrl.text.trim(),
                  };
                  if (existing != null) {
                    await tt.update(existing['id'], data);
                  } else {
                    await tt.create(data);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  tt.fetch('CS', '5');
                },
                child: Text(existing == null ? 'Add Class' : 'Save Changes'),
              )),
          ]),
        ),
      )),
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Class'),
        content: const Text('Remove this class from the timetable?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<TimetableProvider>().deleteEntry(id);
              context.read<TimetableProvider>().fetch('CS', '5');
            },
            child: const Text('Delete',
              style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  TimeOfDay? _parseTime(String? t) {
    if (t == null) return null;
    try {
      final normalized = t.replaceAll('.', ':');
      final parts = normalized.split(':');
      if (parts.length < 2) return null;
      return TimeOfDay(
        hour: int.parse(parts[0].trim()),
        minute: int.parse(parts[1].trim()));
    } catch (_) { return null; }
  }

  bool _isBetween(TimeOfDay now, TimeOfDay start, TimeOfDay end) {
    final n = now.hour * 60 + now.minute;
    return n >= start.hour * 60 + start.minute &&
        n <= end.hour * 60 + end.minute;
  }

  bool _dayIsToday(String day) {
    final days = ['Monday','Tuesday','Wednesday','Thursday','Friday',
      'Saturday','Sunday'];
    return days[DateTime.now().weekday - 1] == day;
  }
}