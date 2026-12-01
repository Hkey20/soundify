import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../main_shell.dart';

class OtpLoginScreen extends ConsumerStatefulWidget {
  const OtpLoginScreen({super.key});

  @override
  ConsumerState<OtpLoginScreen> createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends ConsumerState<OtpLoginScreen> {
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _codeSent = false;
  int _secondsLeft = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
        if (mounted) setState(() => _secondsLeft = 0);
      } else {
        if (mounted) setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _sendCode() async {
    final email = _emailCtrl.text.trim();
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ایمیل معتبر وارد کنید')),
      );
      return;
    }
    final ok = await ref.read(authProvider.notifier).requestOtp(email);
    if (ok && mounted) {
      setState(() => _codeSent = true);
      _startCountdown();
    }
  }

  Future<void> _verifyCode() async {
    if (_codeCtrl.text.trim().length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('کد تأیید را کامل وارد کنید')),
      );
      return;
    }
    final ok = await ref
        .read(authProvider.notifier)
        .verifyOtp(_emailCtrl.text.trim(), _codeCtrl.text.trim());
    if (ok && mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('ورود با کد یکبار مصرف')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _emailCtrl,
              enabled: !_codeSent,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'ایمیل',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            if (_codeSent) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _codeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'کد تأیید ارسال‌شده به ایمیل',
                  prefixIcon: Icon(Icons.pin_outlined),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _secondsLeft > 0
                        ? 'ارسال مجدد تا $_secondsLeft ثانیه دیگر'
                        : 'کد دریافت نشد؟',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  TextButton(
                    onPressed: (_secondsLeft == 0 && !authState.isLoading)
                        ? _sendCode
                        : null,
                    child: const Text('ارسال مجدد'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            if (authState.error != null) ...[
              Text(
                authState.error!,
                style: const TextStyle(color: AppTheme.danger),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
            ],
            ElevatedButton(
              onPressed: authState.isLoading
                  ? null
                  : (_codeSent ? _verifyCode : _sendCode),
              child: authState.isLoading
                  ? const CircularProgressIndicator(color: Colors.black)
                  : Text(_codeSent ? 'تأیید و ورود' : 'ارسال کد تأیید'),
            ),
          ],
        ),
      ),
    );
  }
}
