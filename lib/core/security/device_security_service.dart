import 'package:safe_device/safe_device.dart';

class DeviceSecurityReport {
  final bool isRootedOrJailbroken;
  final bool isEmulator;
  final bool isDevMode;

  const DeviceSecurityReport({
    required this.isRootedOrJailbroken,
    required this.isEmulator,
    required this.isDevMode,
  });

  bool get isFullySecure => !isRootedOrJailbroken && !isEmulator;
}

class DeviceSecurityService {
  DeviceSecurityService._();
  static final DeviceSecurityService instance = DeviceSecurityService._();

  Future<DeviceSecurityReport> inspectDevice() async {
    bool rooted = false;
    bool realDevice = true;
    bool devMode = false;

    try {
      rooted = await SafeDevice.isJailBroken;
    } catch (_) {}

    try {
      realDevice = await SafeDevice.isRealDevice;
    } catch (_) {}

    try {
      devMode = await SafeDevice.isDevelopmentModeEnable;
    } catch (_) {}

    return DeviceSecurityReport(
      isRootedOrJailbroken: rooted,
      isEmulator: !realDevice,
      isDevMode: devMode,
    );
  }
}
