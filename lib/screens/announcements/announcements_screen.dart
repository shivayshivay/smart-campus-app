import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/announcements_provider.dart';
import '../../providers/auth_provider.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});
  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AnnouncementsProvider>().fetchAnnouncements());
  }

  @override
  Widget build(BuildContext context) {
    final ann = context.watch<AnnouncementsProvider>();
    final auth = context.watch<AuthProvider>();
    final canPost = auth.role == 'faculty' || auth.role == 'admin';
    final filtered = _filter == 'all' ? ann.announcements : ann.announcements.where((a) => a['type'] == _filter).toList();

    return PopScope(
      canPop: false,
      onPopInvoked: (_) => context.go('/dashboard'),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Announcements'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/dashboard'),
          ),
        ),
        floatingActionButton: canPost
            ? FloatingActionButton.extended(
                onPressed: () => _showPostDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Post'))
            : null,
        body: Column(children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: ['all','general','exam','event','urgent'].map((f) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(f.toUpperCase(), style: const TextStyle(fontSize: 11)),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f)),
            )).toList()),
          ),
          Expanded(
            child: ann.loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                ? const Center(child: Text('No announcements'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _noticeCard(filtered[i]),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _noticeCard(Map<String, dynamic> a) {
    final typeColors = {'urgent': Colors.red, 'exam': Colors.orange, 'event': Colors.green, 'general': Colors.blue};
    final color = typeColors[a['type']] ?? Colors.blue;
    return Card(margin: const EdgeInsets.only(bottom: 10), child: IntrinsicHeight(
      child: Row(children: [
        Container(width: 4, decoration: BoxDecoration(color: color,
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)))),
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(a['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: Text(a['type'] ?? '', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 6),
          Text(a['body'] ?? '', style: const TextStyle(fontSize: 13, height: 1.4)),
          const SizedBox(height: 6),
          Text('${a['postedByName'] ?? ''} · ${_formatDate(a['createdAt'])}',
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]))),
      ]),
    ));
  }

  String _formatDate(dynamic d) {
    if (d == null) return '';
    try { return DateTime.parse(d.toString()).toLocal().toString().substring(0, 16); }
    catch (_) { return d.toString(); }
  }

  void _showPostDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String type = 'general';
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StatefulBuilder(builder: (ctx, setState) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Post Announcement', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: type,
            decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
            items: ['general','exam','event','urgent'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            onChanged: (v) => setState(() => type = v!)),
          const SizedBox(height: 12),
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: bodyCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: () async {
              await context.read<AnnouncementsProvider>().post(titleCtrl.text, bodyCtrl.text, type);
              if (context.mounted) Navigator.pop(context);
              if (context.mounted) context.read<AnnouncementsProvider>().fetchAnnouncements();
            },
            child: const Text('Post Now'),
          )),
        ]),
      )),
    );
  }
}
