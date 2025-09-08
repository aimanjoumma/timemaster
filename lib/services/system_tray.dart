import 'package:system_tray/system_tray.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

class SystemTrayManager {
  static final SystemTrayManager _instance = SystemTrayManager._internal();
  factory SystemTrayManager() => _instance;
  SystemTrayManager._internal();

  final SystemTray _systemTray = SystemTray();
  final Menu _menu = Menu();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    await _systemTray.initSystemTray(
      title: "TimeMaster",
      iconPath: 'assets/app_icon.ico',
    );

    await _menu.buildFrom([
      MenuItemLabel(label: 'Show', onClicked: (_) async {
        await windowManager.show();
        await windowManager.focus();
      }),
      MenuItemLabel(label: 'Hide', onClicked: (_) async {
        await windowManager.hide();
      }),
      MenuSeparator(),
      MenuItemLabel(label: 'Exit', onClicked: (_) async {
        await windowManager.destroy();
      }),
    ]);

    await _systemTray.setContextMenu(_menu);

    // Handle system tray click
    _systemTray.registerSystemTrayEventHandler((eventName) async {
      debugPrint("eventName: $eventName");
      if (eventName == kSystemTrayEventClick) {
        final bool isVisible = await windowManager.isVisible();
        if (isVisible) {
          await windowManager.hide();
        } else {
          await windowManager.show();
          await windowManager.focus();
        }
      } else if (eventName == kSystemTrayEventRightClick) {
        _systemTray.popUpContextMenu();
      }
    });

    _isInitialized = true;
  }
}
