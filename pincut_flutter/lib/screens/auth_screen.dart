import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/pincut_repository.dart';
import '../theme/neo.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/photo_image.dart';
import '../widgets/wall_background.dart';
import '../models/booth.dart';

enum _AuthMode { signIn, signUp }

/// Màn đăng nhập / đăng ký tài khoản PINCUT (Supabase Auth, email + mật khẩu)
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _AuthMode _mode = _AuthMode.signIn;
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _username = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Nhập email và mật khẩu nhé.');
      return;
    }
    final username = _username.text.trim().toLowerCase().replaceFirst(RegExp(r'^@'), '');
    if (_mode == _AuthMode.signUp && username.isNotEmpty && !RegExp(r'^[a-z0-9._-]{3,30}$').hasMatch(username)) {
      setState(() => _error = 'Username 3–30 ký tự, chỉ gồm chữ thường, số, dấu chấm, gạch dưới, gạch ngang.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final auth = Supabase.instance.client.auth;
    try {
      if (_mode == _AuthMode.signIn) {
        await auth.signInWithPassword(email: email, password: password);
      } else {
        final res = await auth.signUp(
          email: email,
          password: password,
          data: {
            if (_name.text.trim().isNotEmpty) 'name': _name.text.trim(),
            if (username.isNotEmpty) 'username': username,
          },
        );
        if (res.session == null && mounted) {
          setState(() {
            _info = 'Đã gửi email xác nhận tới $email. Mở thư, bấm xác nhận rồi quay lại đăng nhập nhé!';
            _mode = _AuthMode.signIn;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String hint, IconData icon, {bool obscure = false, TextInputType? type}) {
    return NeoBox(
      color: Colors.white,
      radius: 14,
      borderWidth: 1.6,
      shadow: 2,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(children: [
        Icon(icon, size: 16, color: Neo.ink),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: c,
            obscureText: obscure,
            keyboardType: type,
            autocorrect: false,
            style: Neo.sans(size: 13, weight: FontWeight.w600),
            cursorColor: Neo.ink,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: hint,
              hintStyle: Neo.sans(size: 13, color: Neo.zinc500),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    final isSignUp = _mode == _AuthMode.signUp;

    return WallSurface(
      theme: WallThemeId.plaster,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // Logo + mini dải ảnh
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  NeoBox(
                    width: 40,
                    height: 40,
                    color: retro.accent,
                    radius: 12,
                    child: Center(
                      child: Container(width: 12, height: 12, decoration: const BoxDecoration(color: Neo.ink, shape: BoxShape.circle)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('PINCUT', style: Neo.display(size: 28, letterSpacing: 1.6)),
                ]),
                const SizedBox(height: 6),
                Text(
                  'Photobooth Wall cho Hội Bạn Thân',
                  textAlign: TextAlign.center,
                  style: Neo.sans(size: 12, weight: FontWeight.w600, color: Neo.zinc600),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 96,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (final (src, tilt) in const [
                      ('assets/images/booth-pink-glasses.png', -0.08),
                      ('assets/images/booth-blue-duo.png', 0.04),
                      ('assets/images/booth-mint-heart.png', -0.03),
                      ('assets/images/booth-yellow-silly.png', 0.07),
                    ])
                      Transform.rotate(
                        angle: tilt,
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 62,
                          padding: const EdgeInsets.fromLTRB(3, 3, 3, 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Neo.ink, width: 1.6),
                            boxShadow: Neo.shadow(2.5),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: AspectRatio(aspectRatio: 3 / 4, child: PhotoImage(src)),
                          ),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 18),

                NeoBox(
                  radius: 22,
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    NeoSegmented<_AuthMode>(
                      value: _mode,
                      background: Neo.card,
                      style: Neo.sans(size: 12, weight: FontWeight.w800),
                      onChanged: (m) => setState(() {
                        _mode = m;
                        _error = null;
                      }),
                      items: const [(_AuthMode.signIn, 'Đăng nhập', null), (_AuthMode.signUp, 'Tạo tài khoản', null)],
                    ),
                    const SizedBox(height: 14),
                    if (isSignUp) ...[
                      _field(_name, 'Tên hiển thị (vd: Minh Anh)', LucideIcons.user),
                      const SizedBox(height: 10),
                      _field(_username, 'Username (vd: minhanh.cut)', LucideIcons.atSign),
                      const SizedBox(height: 10),
                    ],
                    _field(_email, 'Email', LucideIcons.mail, type: TextInputType.emailAddress),
                    const SizedBox(height: 10),
                    _field(_password, 'Mật khẩu (ít nhất 6 ký tự)', LucideIcons.lock, obscure: true),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      NeoBox(
                        color: const Color(0xFFFFE1DD),
                        radius: 12,
                        borderWidth: 1.4,
                        shadow: 0,
                        padding: const EdgeInsets.all(10),
                        child: Text(_error!, style: Neo.sans(size: 12, weight: FontWeight.w700)),
                      ),
                    ],
                    if (_info != null) ...[
                      const SizedBox(height: 12),
                      NeoBox(
                        color: retro.tag,
                        radius: 12,
                        borderWidth: 1.4,
                        shadow: 0,
                        padding: const EdgeInsets.all(10),
                        child: Text(_info!, style: Neo.sans(size: 12, weight: FontWeight.w700)),
                      ),
                    ],
                    const SizedBox(height: 16),
                    NeoButton.big(
                      onTap: _busy ? null : _submit,
                      color: retro.accent,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      disabledOpacity: 0.6,
                      child: _busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Neo.ink))
                          : IconText(
                              icon: isSignUp ? LucideIcons.sparkles : LucideIcons.logIn,
                              text: isSignUp ? 'Tạo tài khoản & vào booth' : 'Vào booth',
                              style: Neo.sans(size: 13, weight: FontWeight.w900),
                            ),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
