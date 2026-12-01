import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  bool _stepTwo = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestReset() async {
    final email = _emailCtrl.text.trim();
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ایمیل معتبر وارد کنید')),
      );
      return;
    }
    final ok =
        await ref.read(authProvider.notifier).requestPasswordReset(email);
    if (ok && mounted) {
      setState(() => _stepTwo = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('کد بازیابی به ایمیل شما ارسال شد')),
      );
    }
  }

  Future<void> _confirmReset() async {
    if (_codeCtrl.text.trim().isEmpty || _newPassCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('کد تأیید و رمز عبور جدید (حداقل ۶ کاراکتر) را وارد کنید')),
      );
      return;
    }
    final ok = await ref.read(authProvider.notifier).confirmPasswordReset(
          _emailCtrl.text.trim(),
          _codeCtrl.text.trim(),
          _newPassCtrl.text,
        );
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رمز عبور با موفقیت تغییر یافت')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('فراموشی رمز عبور')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _emailCtrl,
              enabled: !_stepTwo,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'ایمیل حساب کاربری',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            if (_stepTwo) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _codeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'کد تأیید',
                  prefixIcon: Icon(Icons.pin_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _newPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'رمز عبور جدید',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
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
                  : (_stepTwo ? _confirmReset : _requestReset),
              child: authState.isLoading
                  ? const CircularProgressIndicator(color: Colors.black)
                  : Text(_stepTwo ? 'ثبت رمز عبور جدید' : 'ارسال کد بازیابی'),
            ),
          ],
        ),
      ),
    );
  }
}
