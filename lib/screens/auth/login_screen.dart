import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import 'package:dio/dio.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  final _regNameCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();
  final _regPassCtrl = TextEditingController();
  final _regDeptCtrl = TextEditingController();
  final _regRollCtrl = TextEditingController();

  String _regRole = 'student';

  bool _obscure = true;
  bool _regLoading = false;

  String? _regError;
  String? _regSuccess;

  static const teal = Color(0xFF0D9488);
  static const bgDark = Color(0xFF0F172A);
  static const cardDark = Color(0xFF1E293B);
  static const cardDark2 = Color(0xFF334155);
  static const textMuted = Color(0xFF94A3B8);

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: bgDark,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 36),

            /// LOGO
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: teal.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: teal.withOpacity(0.5)),
              ),
              child: const Icon(Icons.school_rounded, color: teal, size: 32),
            ),

            const SizedBox(height: 14),

            const Text(
              'SmartCampus',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),

            const Text(
              'Your campus in your pocket',
              style: TextStyle(color: textMuted),
            ),

            const SizedBox(height: 24),

            /// TABS
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: cardDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabs,
                indicator: BoxDecoration(
                  color: teal,
                  borderRadius: BorderRadius.circular(10),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: textMuted,
                tabs: const [
                  Tab(text: 'Login'),
                  Tab(text: 'Register'),
                ],
              ),
            ),

            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildLogin(auth),
                  _buildRegister(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ================= LOGIN =================
  Widget _buildLogin(AuthProvider auth) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _input(_emailCtrl, 'Email', Icons.email),

          const SizedBox(height: 12),

          _input(
            _passCtrl,
            'Password',
            Icons.lock,
            obscure: _obscure,
            suffix: IconButton(
              icon: Icon(
                _obscure ? Icons.visibility_off : Icons.visibility,
                color: textMuted,
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),

          const SizedBox(height: 16),

          if (auth.error != null)
            Text(auth.error!, style: const TextStyle(color: Colors.red)),

          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: auth.loading
                ? null
                : () async {
                    final ok = await auth.login(
                      _emailCtrl.text.trim(),
                      _passCtrl.text,
                    );

                    if (!mounted) return;

                    if (ok) {
                      context.go('/dashboard');
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: teal,
              minimumSize: const Size(double.infinity, 50),
            ),
            child: auth.loading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Login'),
          ),
        ],
      ),
    );
  }

  /// ================= REGISTER =================
  Widget _buildRegister() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          if (_regSuccess != null)
            Text(_regSuccess!, style: const TextStyle(color: Colors.green)),

          if (_regError != null)
            Text(_regError!, style: const TextStyle(color: Colors.red)),

          _input(_regNameCtrl, 'Name', Icons.person),
          _input(_regEmailCtrl, 'Email', Icons.email),
          _input(_regPassCtrl, 'Password', Icons.lock, obscure: true),
          _input(_regDeptCtrl, 'Department', Icons.business),

          const SizedBox(height: 10),

          DropdownButton<String>(
            value: _regRole,
            dropdownColor: cardDark,
            items: ['student', 'faculty']
                .map((e) => DropdownMenuItem(
                      value: e,
                      child: Text(e, style: const TextStyle(color: Colors.white)),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _regRole = v!),
          ),

          if (_regRole == 'student')
            _input(_regRollCtrl, 'Roll No', Icons.badge),

          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: _regLoading ? null : _register,
            style: ElevatedButton.styleFrom(
              backgroundColor: teal,
              minimumSize: const Size(double.infinity, 50),
            ),
            child: _regLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Register'),
          ),
        ],
      ),
    );
  }

  /// ================= INPUT =================
  Widget _input(
    TextEditingController c,
    String label,
    IconData icon, {
    bool obscure = false,
    Widget? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: textMuted),
          prefixIcon: Icon(icon, color: textMuted),
          suffixIcon: suffix,
          filled: true,
          fillColor: cardDark,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  /// ================= REGISTER LOGIC =================
  Future<void> _register() async {
    if (_regNameCtrl.text.isEmpty ||
        _regEmailCtrl.text.isEmpty ||
        _regPassCtrl.text.isEmpty) {
      setState(() => _regError = 'Fill all required fields');
      return;
    }

    setState(() {
      _regLoading = true;
      _regError = null;
    });

    try {
      final api = ApiService();

      await api.dio.post('/auth/register', data: {
        'name': _regNameCtrl.text.trim(),
        'email': _regEmailCtrl.text.trim(),
        'password': _regPassCtrl.text,
        'role': _regRole,
        'department': _regDeptCtrl.text.trim(),
        if (_regRole == 'student')
          'rollNumber': _regRollCtrl.text.trim(),
      });

      if (!mounted) return;

      setState(() {
        _regSuccess = 'Account created!';
        _regLoading = false;
      });

      _tabs.animateTo(0);
    } on DioException catch (e) {
      if (!mounted) return;

      setState(() {
        _regError =
            e.response?.data?['message'] ?? 'Registration failed';
        _regLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _regNameCtrl.dispose();
    _regEmailCtrl.dispose();
    _regPassCtrl.dispose();
    _regDeptCtrl.dispose();
    _regRollCtrl.dispose();
    super.dispose();
  }
}