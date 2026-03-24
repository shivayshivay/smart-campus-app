import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late IO.Socket _socket;
  final List<Map<String, dynamic>> _messages = [];
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  String _chatWithId = '';
  String _chatWithName = 'Faculty';

  final List<Map<String, dynamic>> _contacts = [
    {'id': 'faculty1', 'name': 'Prof. Ramesh P.', 'role': 'faculty'},
    {'id': 'faculty2', 'name': 'Dr. Kavitha R.', 'role': 'faculty'},
    {'id': 'admin1', 'name': 'Admin Office', 'role': 'admin'},
  ];

  @override
  void initState() {
    super.initState();
    _initSocket();
  }

  void _initSocket() {
    final auth = context.read<AuthProvider>();
    _socket = IO.io('${ApiService.baseUrl}/chat',
      IO.OptionBuilder().setTransports(['websocket']).build());
    _socket.onConnect((_) => _socket.emit('register', auth.user?['id']));
    _socket.on('receive_message', (data) {
      setState(() => _messages.add(Map<String, dynamic>.from(data)));
      _scrollToBottom();
    });
  }

  void _sendMessage() {
    final auth = context.read<AuthProvider>();
    if (_msgCtrl.text.trim().isEmpty || _chatWithId.isEmpty) return;
    final msg = {
      'fromId': auth.user?['id'] ?? '',
      'toId': _chatWithId,
      'message': _msgCtrl.text.trim(),
      'fromName': auth.name,
    };
    _socket.emit('send_message', msg);
    setState(() => _messages.add({...msg, 'timestamp': DateTime.now().toIso8601String(), 'isMine': true}));
    _msgCtrl.clear();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return PopScope(
      canPop: false,
      onPopInvoked: (_) => context.go('/dashboard'),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Messages'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/dashboard'),
          ),
        ),
        body: Row(children: [
          // Contact list
          Container(
            width: 180,
            decoration: BoxDecoration(
              border: Border(right: BorderSide(color: Theme.of(context).dividerColor))),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Conversations',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant))),
              Expanded(child: ListView(children: _contacts.map((c) => ListTile(
                selected: _chatWithId == c['id'],
                selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
                dense: true,
                leading: CircleAvatar(child: Text(c['name'].toString()[0])),
                title: Text(c['name'],
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                subtitle: Text(c['role'], style: const TextStyle(fontSize: 10)),
                onTap: () => setState(() {
                  _chatWithId = c['id'];
                  _chatWithName = c['name'];
                }),
              )).toList())),
            ]),
          ),

          // Chat window
          Expanded(child: _chatWithId.isEmpty
              ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('Select a contact to start chatting',
                    style: TextStyle(color: Colors.grey)),
                ]))
              : Column(children: [
                  // Chat header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor))),
                    child: Row(children: [
                      CircleAvatar(child: Text(_chatWithName[0])),
                      const SizedBox(width: 10),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_chatWithName,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                        const Text('Online', style: TextStyle(fontSize: 11, color: Colors.green)),
                      ]),
                    ])),
                  // Messages
                  Expanded(child: ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.where((m) =>
                      m['fromId'] == _chatWithId || m['toId'] == _chatWithId).length,
                    itemBuilder: (_, i) {
                      final filtered = _messages.where((m) =>
                        m['fromId'] == _chatWithId || m['toId'] == _chatWithId).toList();
                      final m = filtered[i];
                      final isMine = m['fromId'] == (auth.user?['id'] ?? '') || m['isMine'] == true;
                      return Align(
                        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          constraints: const BoxConstraints(maxWidth: 240),
                          decoration: BoxDecoration(
                            color: isMine
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(12),
                              topRight: const Radius.circular(12),
                              bottomLeft: Radius.circular(isMine ? 12 : 0),
                              bottomRight: Radius.circular(isMine ? 0 : 12),
                            ),
                          ),
                          child: Text(m['message'] ?? '',
                            style: TextStyle(color: isMine ? Colors.white : null, fontSize: 13)),
                        ),
                      );
                    },
                  )),
                  // Input bar
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: Theme.of(context).dividerColor))),
                    child: Row(children: [
                      Expanded(child: TextField(
                        controller: _msgCtrl,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none),
                          filled: true,
                          fillColor: Theme.of(context).colorScheme.surfaceVariant),
                      )),
                      const SizedBox(width: 8),
                      IconButton.filled(onPressed: _sendMessage, icon: const Icon(Icons.send)),
                    ])),
                ])),
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _socket.dispose(); _msgCtrl.dispose(); _scrollCtrl.dispose();
    super.dispose();
  }
}