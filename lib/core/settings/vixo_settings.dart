import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../platform/window_config.dart';
import '../theme/vixo_colors.dart';

/// App-wide Local-First persistent settings (saved via SharedPreferences on
/// both Windows and Android).
class VixoSettings extends ChangeNotifier {
  VixoSettings._();

  static final VixoSettings instance = VixoSettings._();

  static const String _keyLang = 'vixo_lang';
  static const String _keyImageProxy = 'vixo_use_image_proxy';
  static const String _keyWindowsMica = 'vixo_use_windows_mica';
  static const String _keyLargeMobileBackdrop = 'vixo_large_mobile_backdrop';
  static const String _keyUpdateChannel = 'vixo_update_channel';

  SharedPreferences? _prefs;

  String _lang = 'ru';
  bool _useImageProxy = true;
  bool _useWindowsMica = false;
  bool _largeMobileBackdrop = false;
  String _updateChannel = 'release';

  String get lang => _lang;
  bool get useImageProxy => _useImageProxy;
  bool get useWindowsMica => _useWindowsMica;
  bool get largeMobileBackdrop => _largeMobileBackdrop;
  String get updateChannel => _updateChannel;
  bool get isBetaChannel => _updateChannel == 'beta';

  /// True when Windows 11 Mica backdrop is currently active.
  bool get isMicaActive => WindowConfig.isWindowsDesktop && _useWindowsMica;

  /// Root page/shell background color: transparent when Mica is active, else #000000.
  Color get canvasColor =>
      isMicaActive ? Colors.transparent : VixoColors.background;

  /// Loads persisted settings from disk before runApp().
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      final savedLang = prefs.getString(_keyLang);
      if (savedLang == 'en' || savedLang == 'ru') {
        _lang = savedLang!;
      }
      _useImageProxy = prefs.getBool(_keyImageProxy) ?? true;
      _useWindowsMica = prefs.getBool(_keyWindowsMica) ?? false;
      _largeMobileBackdrop = prefs.getBool(_keyLargeMobileBackdrop) ?? false;
      final savedChannel = prefs.getString(_keyUpdateChannel);
      if (savedChannel == 'release' || savedChannel == 'beta') {
        _updateChannel = savedChannel!;
      }
    } catch (e) {
      debugPrint('[VixoSettings] Failed to load preferences: $e');
    }
  }

  void setLang(String value) {
    final normalized = value == 'en' ? 'en' : 'ru';
    if (_lang == normalized) return;
    _lang = normalized;
    _prefs?.setString(_keyLang, normalized);
    notifyListeners();
  }

  void setUseImageProxy(bool value) {
    if (_useImageProxy == value) return;
    _useImageProxy = value;
    _prefs?.setBool(_keyImageProxy, value);
    notifyListeners();
  }

  void setUseWindowsMica(bool value) {
    if (_useWindowsMica == value) return;
    _useWindowsMica = value;
    _prefs?.setBool(_keyWindowsMica, value);
    WindowConfig.setMicaEnabled(value);
    notifyListeners();
  }

  void setLargeMobileBackdrop(bool value) {
    if (_largeMobileBackdrop == value) return;
    _largeMobileBackdrop = value;
    _prefs?.setBool(_keyLargeMobileBackdrop, value);
    notifyListeners();
  }

  void setUpdateChannel(String value) {
    final normalized = value == 'beta' ? 'beta' : 'release';
    if (_updateChannel == normalized) return;
    _updateChannel = normalized;
    _prefs?.setString(_keyUpdateChannel, normalized);
    notifyListeners();
  }
}
