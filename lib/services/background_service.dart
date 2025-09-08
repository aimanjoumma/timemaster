import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
void backgroundServiceEntryPoint(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  // Handle foreground/background state changes
  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setForegroundNotificationInfo(
        title: "TimeMaster",
        content: "Running in foreground",
      );
    });

    service.on('setAsBackground').listen((event) {
      service.setForegroundNotificationInfo(
        title: "TimeMaster",
        content: "Running in background",
      );
    });
  }

  Timer.periodic(const Duration(minutes: 1), (timer) async {
    if (service is AndroidServiceInstance) {
      if (await service.isForegroundService()) {
        // Update the ongoing notification
        service.setForegroundNotificationInfo(
          title: "TimeMaster",
          content: "Running in background",
        );
      }
    }
  });
}

class BackgroundServiceManager {
  static final BackgroundServiceManager _instance = BackgroundServiceManager._internal();
  factory BackgroundServiceManager() => _instance;
  BackgroundServiceManager._internal();

  final service = FlutterBackgroundService();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: backgroundServiceEntryPoint,
        autoStart: true,
        isForegroundMode: true,
        notificationChannelId: 'timemaster_service',
        initialNotificationTitle: 'TimeMaster',
        initialNotificationContent: 'Running in background',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: true,
        onForeground: backgroundServiceEntryPoint,
        onBackground: onIosBackground,
      ),
    );

    _isInitialized = true;
  }

  Future<void> start() async {
    await service.startService();
  }

  Future<void> stop() async {
    service.invoke('stopService');
  }
}

// iOS-specific background handler
@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}
