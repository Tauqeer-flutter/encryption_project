import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/models/models.dart';
import '../../../core/services/services.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

class SettingsViewModel extends StateNotifier<AsyncValue<Map<String, dynamic>>> {
  final UserService _userService;
  late final SharedPreferences _prefs;

  SettingsViewModel(this._userService) : super(const AsyncValue.loading()) {
    _loadSettings();
  }

  /// Load all settings
  Future<void> _loadSettings() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      
      // Load notification settings from server
      final notificationSettings = await _userService.getNotificationSettings();
      
      // Load local app settings
      final appSettings = _loadAppSettings();
      
      final allSettings = {
        ...notificationSettings,
        ...appSettings,
      };
      
      state = AsyncValue.data(allSettings);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Load app settings from local storage
  Map<String, dynamic> _loadAppSettings() {
    return {
      'theme': _prefs.getString('theme') ?? 'system',
      'language': _prefs.getString('language') ?? 'en',
      'fontSize': _prefs.getDouble('fontSize') ?? 14.0,
      'autoDownloadMedia': _prefs.getBool('autoDownloadMedia') ?? true,
      'autoDownloadOnWifi': _prefs.getBool('autoDownloadOnWifi') ?? true,
      'saveToGallery': _prefs.getBool('saveToGallery') ?? false,
      'enterToSend': _prefs.getBool('enterToSend') ?? false,
      'vibration': _prefs.getBool('vibration') ?? true,
      'keepScreenOn': _prefs.getBool('keepScreenOn') ?? false,
    };
  }

  /// Update notification settings
  Future<void> updateNotificationSettings({
    bool? enablePushNotifications,
    bool? enableEmailNotifications,
    bool? enableSoundNotifications,
    bool? enableMessagePreview,
    Map<String, bool>? chatSpecificSettings,
  }) async {
    try {
      await _userService.updateNotificationSettings(
        enablePushNotifications: enablePushNotifications,
        enableEmailNotifications: enableEmailNotifications,
        enableSoundNotifications: enableSoundNotifications,
        enableMessagePreview: enableMessagePreview,
        chatSpecificSettings: chatSpecificSettings,
      );
      
      // Update local state
      await _loadSettings();
      
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Update theme setting
  Future<void> updateTheme(String theme) async {
    try {
      await _prefs.setString('theme', theme);
      _updateLocalSetting('theme', theme);
    } catch (error) {
      rethrow;
    }
  }

  /// Update language setting
  Future<void> updateLanguage(String language) async {
    try {
      await _prefs.setString('language', language);
      _updateLocalSetting('language', language);
    } catch (error) {
      rethrow;
    }
  }

  /// Update font size
  Future<void> updateFontSize(double fontSize) async {
    try {
      await _prefs.setDouble('fontSize', fontSize);
      _updateLocalSetting('fontSize', fontSize);
    } catch (error) {
      rethrow;
    }
  }

  /// Update auto download media setting
  Future<void> updateAutoDownloadMedia(bool enabled) async {
    try {
      await _prefs.setBool('autoDownloadMedia', enabled);
      _updateLocalSetting('autoDownloadMedia', enabled);
    } catch (error) {
      rethrow;
    }
  }

  /// Update auto download on wifi setting
  Future<void> updateAutoDownloadOnWifi(bool enabled) async {
    try {
      await _prefs.setBool('autoDownloadOnWifi', enabled);
      _updateLocalSetting('autoDownloadOnWifi', enabled);
    } catch (error) {
      rethrow;
    }
  }

  /// Update save to gallery setting
  Future<void> updateSaveToGallery(bool enabled) async {
    try {
      await _prefs.setBool('saveToGallery', enabled);
      _updateLocalSetting('saveToGallery', enabled);
    } catch (error) {
      rethrow;
    }
  }

  /// Update enter to send setting
  Future<void> updateEnterToSend(bool enabled) async {
    try {
      await _prefs.setBool('enterToSend', enabled);
      _updateLocalSetting('enterToSend', enabled);
    } catch (error) {
      rethrow;
    }
  }

  /// Update vibration setting
  Future<void> updateVibration(bool enabled) async {
    try {
      await _prefs.setBool('vibration', enabled);
      _updateLocalSetting('vibration', enabled);
    } catch (error) {
      rethrow;
    }
  }

  /// Update keep screen on setting
  Future<void> updateKeepScreenOn(bool enabled) async {
    try {
      await _prefs.setBool('keepScreenOn', enabled);
      _updateLocalSetting('keepScreenOn', enabled);
    } catch (error) {
      rethrow;
    }
  }

  /// Clear chat data
  Future<void> clearChatData() async {
    try {
      // This would clear local chat database
      // Implementation depends on your local storage solution
      
      // Clear shared preferences chat-related data
      await _prefs.remove('cached_chats');
      await _prefs.remove('cached_messages');
      await _prefs.remove('media_cache');
      
    } catch (error) {
      rethrow;
    }
  }

  /// Export chat data
  Future<String> exportChatData() async {
    try {
      // This would export chat data to a file
      // Implementation depends on your requirements
      throw UnimplementedError('Export chat data not implemented');
    } catch (error) {
      rethrow;
    }
  }

  /// Delete account
  Future<void> deleteAccount() async {
    try {
      // Note: Auth ViewModel would need to be called externally
      throw UnimplementedError('Delete account functionality not implemented');
    } catch (error) {
      rethrow;
    }
  }

  /// Update local setting in state
  void _updateLocalSetting(String key, dynamic value) {
    final currentSettings = state.valueOrNull ?? {};
    final updatedSettings = Map<String, dynamic>.from(currentSettings);
    updatedSettings[key] = value;
    state = AsyncValue.data(updatedSettings);
  }

  /// Get all settings
  Map<String, dynamic> get settings {
    return state.valueOrNull ?? {};
  }

  /// Get specific setting
  T getSetting<T>(String key, T defaultValue) {
    final settings = state.valueOrNull ?? {};
    return settings[key] as T? ?? defaultValue;
  }

  /// Get theme setting
  String get theme => getSetting('theme', 'system');

  /// Get language setting
  String get language => getSetting('language', 'en');

  /// Get font size setting
  double get fontSize => getSetting('fontSize', 14.0);

  /// Get push notifications setting
  bool get pushNotifications => getSetting('enablePushNotifications', true);

  /// Get sound notifications setting
  bool get soundNotifications => getSetting('enableSoundNotifications', true);

  /// Get message preview setting
  bool get messagePreview => getSetting('enableMessagePreview', true);

  /// Get auto download media setting
  bool get autoDownloadMedia => getSetting('autoDownloadMedia', true);

  /// Get auto download on wifi setting
  bool get autoDownloadOnWifi => getSetting('autoDownloadOnWifi', true);

  /// Get save to gallery setting
  bool get saveToGallery => getSetting('saveToGallery', false);

  /// Get enter to send setting
  bool get enterToSend => getSetting('enterToSend', false);

  /// Get vibration setting
  bool get vibration => getSetting('vibration', true);

  /// Get keep screen on setting
  bool get keepScreenOn => getSetting('keepScreenOn', false);

  /// Check if settings are loading
  bool get isLoading => state.isLoading;

  /// Get settings error
  String? get error => state.hasError ? state.error.toString() : null;

  /// Refresh settings
  Future<void> refreshSettings() async {
    state = const AsyncValue.loading();
    await _loadSettings();
  }
}

class AppInfoViewModel extends StateNotifier<Map<String, String>> {
  AppInfoViewModel() : super({
    'appName': 'Chat App',
    'version': '1.0.0',
    'buildNumber': '1',
    'developer': 'Your Company',
    'email': 'support@yourcompany.com',
    'website': 'https://yourcompany.com',
    'privacyPolicy': 'https://yourcompany.com/privacy',
    'termsOfService': 'https://yourcompany.com/terms',
  });

  /// Get app information
  String getAppInfo(String key) {
    return state[key] ?? '';
  }

  /// Get app version
  String get appVersion => getAppInfo('version');

  /// Get app name
  String get appName => getAppInfo('appName');

  /// Get build number
  String get buildNumber => getAppInfo('buildNumber');

  /// Get developer info
  String get developer => getAppInfo('developer');

  /// Get support email
  String get supportEmail => getAppInfo('email');

  /// Get website
  String get website => getAppInfo('website');

  /// Get privacy policy URL
  String get privacyPolicyUrl => getAppInfo('privacyPolicy');

  /// Get terms of service URL
  String get termsOfServiceUrl => getAppInfo('termsOfService');
}

final settingsViewModelProvider = StateNotifierProvider<SettingsViewModel, AsyncValue<Map<String, dynamic>>>((ref) {
  final userService = UserService(dio: ref.read(dioProvider));
  return SettingsViewModel(userService);
});

final appInfoViewModelProvider = StateNotifierProvider<AppInfoViewModel, Map<String, String>>((ref) {
  return AppInfoViewModel();
});
