// window_manager_stub.dart - Stub pour window_manager sur le web
import 'package:flutter/material.dart';

enum TitleBarStyle {
  normal,
  hidden,
  hiddenInset,
}

class WindowOptions {
  final Size? size;
  final bool? center;
  final Size? minimumSize;
  final Size? maximumSize;
  final TitleBarStyle? titleBarStyle;
  final bool? skipTaskbar;
  final bool? alwaysOnTop;

  const WindowOptions({
    this.size,
    this.center,
    this.minimumSize,
    this.maximumSize,
    this.titleBarStyle,
    this.skipTaskbar,
    this.alwaysOnTop,
  });
}

class WindowManager {
  Future<void> ensureInitialized() async {}
  void waitUntilReadyToShow(WindowOptions options, Future<void> Function() callback) {
    callback();
  }
  Future<void> show() async {}
  Future<void> focus() async {}
}

final windowManager = WindowManager();
