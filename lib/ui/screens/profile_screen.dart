import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final security = auth.securityReport;

    return Scaffold(
      appBar: AppBar(title: const Text('پروفایل و تنظیمات امنیتی')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppTheme.primary,
                    child: Text(
                      (user?.name.isNotEmpty == true ? user!.name[0] : 'S')
                          .toUpperCase(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'کاربر Soundify',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? '',
                          style: const TextStyle(color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              title: const Text('ورود با اثر انگشت / تشخیص چهره'),
              subtitle: const Text('فعال‌سازی احراز هویت بیومتریک (local_auth)'),
              secondary: const Icon(Icons.fingerprint_rounded, color: AppTheme.primary),
              value: auth.biometricEnabled,
              activeThumbColor: AppTheme.primary,
              onChanged: (val) async {
                final ok = await ref.read(authProvider.notifier).toggleBiometric(val);
                if (!ok && context.mounted && ref.read(authProvider).error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(ref.read(authProvider).error!)),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'وضعیت امنیتی دستگاه',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: () =>
                            ref.read(authProvider.notifier).refreshSecurityReport(),
                      ),
                    ],
                  ),
                  const Divider(),
                  _securityRow(
                    'وضعیت Root / Jailbreak',
                    security == null
                        ? 'نامشخص'
                        : (security.isRootedOrJailbroken ? 'روت شده (ناامن)' : 'سالم'),
                    isSafe: !(security?.isRootedOrJailbroken ?? false),
                  ),
                  _securityRow(
                    'محیط اجرا (دستگاه واقعی / شبیه‌ساز)',
                    security == null
                        ? 'نامشخص'
                        : (security.isEmulator ? 'شبیه‌ساز (Emulator)' : 'دستگاه واقعی'),
                    isSafe: !(security?.isEmulator ?? false),
                  ),
                  _securityRow(
                    'حالت توسعه‌دهنده (Developer Mode)',
                    security == null
                        ? 'نامشخص'
                        : (security.isDevMode ? 'فعال' : 'غیرفعال'),
                    isSafe: !(security?.isDevMode ?? false),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => ref.read(authProvider.notifier).logout(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('خروج از حساب کاربری'),
          ),
        ],
      ),
    );
  }

  Widget _securityRow(String label, String value, {required bool isSafe}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
          Row(
            children: [
              Icon(
                isSafe ? Icons.verified_user_rounded : Icons.warning_amber_rounded,
                size: 18,
                color: isSafe ? AppTheme.primary : AppTheme.danger,
              ),
              const SizedBox(width: 6),
              Text(
                value,
                style: TextStyle(
                  color: isSafe ? AppTheme.primary : AppTheme.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
