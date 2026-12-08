import 'package:shared_preferences/shared_preferences.dart';

/// Singleton-сервіс для локального збереження налаштувань.
/// SharedPreferences підтримує прості типи key-value, тому дата зберігається
/// у вигляді ISO-рядка, а список категорій — як List<String>.
class PreferencesManager {
  PreferencesManager._();
  static final PreferencesManager instance = PreferencesManager._();

  static const _name = 'profile_name';
  static const _email = 'profile_email';
  static const _age = 'profile_age';
  static const _registeredAt = 'profile_registered_at';
  static const _theme = 'ui_theme';
  static const _fontSize = 'ui_font_size';
  static const _language = 'ui_language';
  static const _compact = 'ui_compact';
  static const _push = 'notification_push';
  static const _emailNotifications = 'notification_email';
  static const _sounds = 'notification_sounds';
  static const _reminderFrequency = 'reminder_frequency';
  static const _categories = 'favorite_categories';

  late SharedPreferences _prefs;
  bool _initialized = false;

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _initialized = true;
    } catch (e) {
      throw Exception('Не вдалося ініціалізувати SharedPreferences: $e');
    }
  }

  void _checkInit() {
    if (!_initialized) {
      throw StateError('Спочатку викличте PreferencesManager.init()');
    }
  }

  Future<void> saveString(String key, String value) async {
    _checkInit();
    try { await _prefs.setString(key, value); }
    catch (e) { throw Exception('Помилка збереження рядка: $e'); }
  }

  Future<void> saveInt(String key, int value) async {
    _checkInit();
    try { await _prefs.setInt(key, value); }
    catch (e) { throw Exception('Помилка збереження числа: $e'); }
  }

  Future<void> saveDouble(String key, double value) async {
    _checkInit();
    try { await _prefs.setDouble(key, value); }
    catch (e) { throw Exception('Помилка збереження числа: $e'); }
  }

  Future<void> saveBool(String key, bool value) async {
    _checkInit();
    try { await _prefs.setBool(key, value); }
    catch (e) { throw Exception('Помилка збереження перемикача: $e'); }
  }

  Future<void> saveStringList(String key, List<String> value) async {
    _checkInit();
    try { await _prefs.setStringList(key, value); }
    catch (e) { throw Exception('Помилка збереження списку: $e'); }
  }

  String getString(String key, String fallback) {
    _checkInit();
    try { return _prefs.getString(key) ?? fallback; }
    catch (e) { throw Exception('Помилка читання рядка: $e'); }
  }

  int getInt(String key, int fallback) {
    _checkInit();
    try { return _prefs.getInt(key) ?? fallback; }
    catch (e) { throw Exception('Помилка читання числа: $e'); }
  }

  double getDouble(String key, double fallback) {
    _checkInit();
    try { return _prefs.getDouble(key) ?? fallback; }
    catch (e) { throw Exception('Помилка читання числа: $e'); }
  }

  bool getBool(String key, bool fallback) {
    _checkInit();
    try { return _prefs.getBool(key) ?? fallback; }
    catch (e) { throw Exception('Помилка читання перемикача: $e'); }
  }

  List<String> getStringList(String key, List<String> fallback) {
    _checkInit();
    try { return _prefs.getStringList(key) ?? List<String>.from(fallback); }
    catch (e) { throw Exception('Помилка читання списку: $e'); }
  }

  Future<void> remove(String key) async {
    _checkInit();
    try { await _prefs.remove(key); }
    catch (e) { throw Exception('Помилка видалення: $e'); }
  }

  Future<void> clearAll() async {
    _checkInit();
    try { await _prefs.clear(); }
    catch (e) { throw Exception('Помилка очищення налаштувань: $e'); }
  }

  Map<String, dynamic> loadAll() {
    _checkInit();
    return {
      'name': getString(_name, ''),
      'email': getString(_email, ''),
      'age': getInt(_age, 18),
      'registeredAt': getString(_registeredAt, DateTime.now().toIso8601String()),
      'theme': getString(_theme, 'system'),
      'fontSize': getDouble(_fontSize, 16),
      'language': getString(_language, 'uk'),
      'compact': getBool(_compact, false),
      'push': getBool(_push, true),
      'emailNotifications': getBool(_emailNotifications, false),
      'sounds': getBool(_sounds, true),
      'reminderFrequency': getInt(_reminderFrequency, 1),
      'categories': getStringList(_categories, ['Ігри', 'Технології']),
    };
  }

  Future<void> saveAll(Map<String, dynamic> data) async {
    _checkInit();
    await saveString(_name, data['name'] as String);
    await saveString(_email, data['email'] as String);
    await saveInt(_age, data['age'] as int);
    await saveString(_registeredAt, data['registeredAt'] as String);
    await saveString(_theme, data['theme'] as String);
    await saveDouble(_fontSize, (data['fontSize'] as num).toDouble());
    await saveString(_language, data['language'] as String);
    await saveBool(_compact, data['compact'] as bool);
    await saveBool(_push, data['push'] as bool);
    await saveBool(_emailNotifications, data['emailNotifications'] as bool);
    await saveBool(_sounds, data['sounds'] as bool);
    await saveInt(_reminderFrequency, data['reminderFrequency'] as int);
    await saveStringList(_categories, List<String>.from(data['categories'] as List));
  }

  Map<String, dynamic> exportData() => loadAll();
}
