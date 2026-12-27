import 'dart:ffi' hide Size;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'package:window_manager/window_manager.dart';

import '../theme/vixo_colors.dart';

/// Platform-aware Windows frameless window & native Windows 11 Mica configuration.
abstract final class WindowConfig {
  static const double titleBarHeight = 36;

  static bool _initialized = false;

  static bool get isWindowsDesktop => !kIsWeb && Platform.isWindows;

  /// True when custom frameless title bar is active.
  static bool get useCustomTitleBar => isWindowsDesktop && _initialized;

  /// Top padding reserved for the custom frameless title bar on Windows.
  static double get topInset => useCustomTitleBar ? titleBarHeight : 0;

  static Future<void> init({bool initialMica = false}) async {
    if (!isWindowsDesktop) return;

    await Window.initialize();
    await windowManager.ensureInitialized();

    const options = WindowOptions(
      size: Size(1280, 800),
      minimumSize: Size(420, 600),
      center: true,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
    );

    _initialized = true;

    await windowManager.waitUntilReadyToShow(options, () async {
      await setMicaEnabled(initialMica);
      await windowManager.show();
      await windowManager.focus();
    });
  }

  /// Toggles native Windows 11 dark Mica backdrop vs pure AMOLED #000000.
  /// Handled solely by flutter_acrylic so window_manager never races with DWM.
  static Future<void> setMicaEnabled(bool enabled) async {
    if (!useCustomTitleBar) return;
    if (enabled) {
      await Window.setEffect(
        effect: WindowEffect.mica,
        dark: true,
      );
    } else {
      await Window.setEffect(
        effect: WindowEffect.solid,
        color: VixoColors.background,
        dark: true,
      );
    }
  }

  /// Prepares transparent Win32 window for media_kit_hdr D3D11 surface behind Flutter.
  /// Uses WindowEffect.disabled (NOT WindowEffect.transparent) so Windows 11 keeps
  /// its native DWM rounded corners intact.
  static Future<void> prepareForHdrPlayer() async {
    if (!useCustomTitleBar) return;
    await Window.setEffect(
      effect: WindowEffect.disabled,
      color: Colors.transparent,
      dark: true,
    );
    await windowManager.setBackgroundColor(Colors.transparent);
  }

  /// Restores either Mica or solid #000000 after closing the video player.
  static Future<void> restoreAfterPlayer({required bool micaEnabled}) async {
    if (!useCustomTitleBar) return;
    await setMicaEnabled(micaEnabled);
  }

  /// Applies native Windows 11 DWM rounded corners (DWMWCP_ROUND) to the
  /// background WS_POPUP window created by media_kit_hdr so square corners
  /// never stick out behind the rounded Flutter window.
  static void setHdrHostWindowRounded(bool rounded) {
    if (!isWindowsDesktop) return;
    try {
      final kernel32 = DynamicLibrary.open('kernel32.dll');
      final user32 = DynamicLibrary.open('user32.dll');
      final dwmapi = DynamicLibrary.open('dwmapi.dll');

      final localAlloc = kernel32.lookupFunction<
          Pointer<Void> Function(Uint32, IntPtr),
          Pointer<Void> Function(int, int)>('LocalAlloc');
      final localFree = kernel32.lookupFunction<
          Pointer<Void> Function(Pointer<Void>),
          Pointer<Void> Function(Pointer<Void>)>('LocalFree');
      final findWindowA = user32.lookupFunction<
          IntPtr Function(Pointer<Uint8>, Pointer<Uint8>),
          int Function(Pointer<Uint8>, Pointer<Uint8>)>('FindWindowA');
      final dwmSetWindowAttribute = dwmapi.lookupFunction<
          Int32 Function(IntPtr, Uint32, Pointer<Void>, Uint32),
          int Function(int, int, Pointer<Void>, int)>('DwmSetWindowAttribute');

      const className = 'MEDIA_KIT_HDR_HOST_WINDOW';
      final namePtr = localAlloc(0x0040, className.length + 1).cast<Uint8>();
      final prefPtr = localAlloc(0x0040, 4).cast<Uint32>();
      try {
        final bytes = namePtr.asTypedList(className.length + 1);
        for (var i = 0; i < className.length; i++) {
          bytes[i] = className.codeUnitAt(i);
        }
        bytes[className.length] = 0;

        final hwnd = findWindowA(namePtr, nullptr);
        if (hwnd == 0) return;

        // DWMWA_WINDOW_CORNER_PREFERENCE = 33
        // DWMWCP_ROUND = 2, DWMWCP_DONOTROUND = 1
        prefPtr.value = rounded ? 2 : 1;
        dwmSetWindowAttribute(hwnd, 33, prefPtr.cast<Void>(), 4);
      } finally {
        localFree(namePtr.cast<Void>());
        localFree(prefPtr.cast<Void>());
      }
    } catch (e) {
      debugPrint('[WindowConfig] setHdrHostWindowRounded error: $e');
    }
  }
}
