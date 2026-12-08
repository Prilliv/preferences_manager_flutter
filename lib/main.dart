import 'dart:convert';

import 'package:flutter/material.dart';
import 'preferences_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PreferencesManager.instance.init();
  runApp(const PreferencesApp());
}

class PreferencesApp extends StatefulWidget {
  const PreferencesApp({super.key});

  @override
  State<PreferencesApp> createState() => _PreferencesAppState();
}

class _PreferencesAppState extends State<PreferencesApp> {
  final manager = PreferencesManager.instance;
  late Map<String, dynamic> data;

  @override
  void initState() {
    super.initState();
    data = manager.loadAll();
  }

  ThemeMode get themeMode => switch (data['theme']) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  @override
  Widget build(BuildContext context) {
    final factor = (data['fontSize'] as num).toDouble() / 16.0;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Менеджер налаштувань',
      themeMode: themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        textTheme: ThemeData.light().textTheme.apply(fontSizeFactor: factor),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: Brightness.dark),
        useMaterial3: true,
        textTheme: ThemeData.dark().textTheme.apply(fontSizeFactor: factor),
      ),
      home: SettingsPage(
        data: data,
        onChanged: (next) => setState(() => data = next),
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.data, required this.onChanged});
  final Map<String, dynamic> data;
  final ValueChanged<Map<String, dynamic>> onChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final manager = PreferencesManager.instance;
  late Map<String, dynamic> data;
  late final TextEditingController nameController;
  late final TextEditingController emailController;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    data = Map<String, dynamic>.from(widget.data);
    nameController = TextEditingController(text: data['name']);
    emailController = TextEditingController(text: data['email']);
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) data = Map<String, dynamic>.from(widget.data);
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    super.dispose();
  }

  String tr(String uk, String en, String pl) => switch (data['language']) {
    'en' => en,
    'pl' => pl,
    _ => uk,
  };

  Future<void> update(String key, dynamic value, {bool notify = true}) async {
    final next = Map<String, dynamic>.from(data)..[key] = value;
    setState(() { data = next; saving = true; });
    widget.onChanged(next);
    try {
      await manager.saveAll(data);
      if (!mounted) return;
      setState(() => saving = false);
      if (notify) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Налаштування збережено', 'Settings saved', 'Ustawienia zapisane')),
            duration: const Duration(milliseconds: 900),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  Future<void> updateMany(Map<String, dynamic> changes) async {
    final next = Map<String, dynamic>.from(data)..addAll(changes);
    setState(() { data = next; saving = true; });
    widget.onChanged(next);
    try {
      await manager.saveAll(next);
      if (mounted) setState(() => saving = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  Future<void> addCategory() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Нова категорія', 'New category', 'Nowa kategoria')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: tr('Наприклад, Музика', 'For example, Music', 'Na przykład Muzyka')),
          onSubmitted: (_) => Navigator.pop(context, controller.text.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Скасувати', 'Cancel', 'Anuluj'))),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: Text(tr('Додати', 'Add', 'Dodaj'))),
        ],
      ),
    );
    controller.dispose();
    if (value != null && value.isNotEmpty && !(data['categories'] as List).contains(value)) {
      await update('categories', [...data['categories'], value]);
    }
  }

  Future<void> resetDefaults() async {
    final defaults = <String, dynamic>{
      'name': '', 'email': '', 'age': 18,
      'registeredAt': DateTime.now().toIso8601String(),
      'theme': 'system', 'fontSize': 16.0, 'language': 'uk', 'compact': false,
      'push': true, 'emailNotifications': false, 'sounds': true,
      'reminderFrequency': 1, 'categories': <String>['Ігри', 'Технології'],
    };
    nameController.text = '';
    emailController.text = '';
    await updateMany(defaults);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Типові налаштування відновлено')),
    );
  }

  void exportSettings() {
    final pretty = const JsonEncoder.withIndent('  ').convert(data);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Експорт налаштувань (JSON)', 'Export settings (JSON)', 'Eksport ustawień (JSON)')),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(pretty, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Закрити', 'Close', 'Zamknij'))),
          FilledButton.icon(
            onPressed: () {
              // JSON можна виділити та скопіювати стандартними засобами ОС.
              Navigator.pop(context);
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(content: Text(tr('JSON показано — виділіть і скопіюйте текст', 'JSON displayed — select and copy the text', 'JSON wyświetlony — zaznacz i skopiuj tekst'))),
              );
            },
            icon: const Icon(Icons.check),
            label: Text(tr('Готово', 'Done', 'Gotowe')),
          ),
        ],
      ),
    );
  }

  Widget section(String title, IconData icon, List<Widget> children) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: data['compact'] ? 4 : 8),
      child: Padding(
        padding: EdgeInsets.all(data['compact'] ? 10 : 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(icon), const SizedBox(width: 10), Text(title, style: Theme.of(context).textTheme.titleLarge)]),
          const Divider(),
          ...children,
        ]),
      ),
    );
  }

  Widget field(String label, TextEditingController controller, IconData icon, {TextInputType? type, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(labelText: label, hintText: hint, prefixIcon: Icon(icon), border: const OutlineInputBorder(), isDense: data['compact']),
        onChanged: (value) => update(label == tr('Ім’я', 'Name', 'Imię') ? 'name' : 'email', value, notify: false),
      ),
    );
  }

  Widget switchTile(String title, String key, {String? subtitle}) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle),
    value: data[key] as bool,
    onChanged: (v) => update(key, v),
  );

  @override
  Widget build(BuildContext context) {
    final compact = data['compact'] as bool;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Менеджер налаштувань', 'Settings manager', 'Menedżer ustawień')),
        actions: [
          if (saving)
            const Padding(padding: EdgeInsets.all(16), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
          else
            const Padding(padding: EdgeInsets.all(16), child: Icon(Icons.cloud_done_outlined)),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(compact ? 8 : 16),
        children: [
          section(tr('Профіль', 'Profile', 'Profil'), Icons.person_outline, [
            field(tr('Ім’я', 'Name', 'Imię'), nameController, Icons.badge_outlined),
            field('Email', emailController, Icons.email_outlined, type: TextInputType.emailAddress),
            Row(children: [
              Expanded(child: Text('${tr('Вік', 'Age', 'Wiek')}: ${data['age']}')),
              IconButton(onPressed: () => update('age', (data['age'] as int) > 1 ? data['age'] - 1 : 1), icon: const Icon(Icons.remove_circle_outline)),
              IconButton(onPressed: () => update('age', (data['age'] as int) < 120 ? data['age'] + 1 : 120), icon: const Icon(Icons.add_circle_outline)),
            ]),
            Text('${tr('Дата реєстрації', 'Registration date', 'Data rejestracji')}: ${DateTime.parse(data['registeredAt']).toLocal().toString().split('.').first}'),
          ]),
          section(tr('Вигляд', 'Appearance', 'Wygląd'), Icons.palette_outlined, [
            Text(tr('Тема', 'Theme', 'Motyw')),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'light', label: Text(tr('Світла', 'Light', 'Jasny')), icon: const Icon(Icons.light_mode_outlined)),
                ButtonSegment(value: 'dark', label: Text(tr('Темна', 'Dark', 'Ciemny')), icon: const Icon(Icons.dark_mode_outlined)),
                ButtonSegment(value: 'system', label: Text(tr('Система', 'System', 'Systemowy')), icon: const Icon(Icons.settings_brightness)),
              ],
              selected: {data['theme'] as String},
              onSelectionChanged: (s) => update('theme', s.first),
            ),
            const SizedBox(height: 16),
            Row(children: [Expanded(child: Text(tr('Розмір шрифту', 'Font size', 'Rozmiar czcionki'))), Text('${(data['fontSize'] as num).round()}')]),
            Slider(
              min: 12, max: 24, divisions: 12,
              value: (data['fontSize'] as num).toDouble(),
              label: '${(data['fontSize'] as num).round()}',
              onChanged: (v) => update('fontSize', v, notify: false),
              onChangeEnd: (_) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Розмір шрифту збережено', 'Font size saved', 'Rozmiar czcionki zapisany')), duration: const Duration(milliseconds: 700))),
            ),
            DropdownButtonFormField<String>(
              value: data['language'] as String,
              decoration: InputDecoration(labelText: tr('Мова інтерфейсу', 'Interface language', 'Język interfejsu'), border: const OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'uk', child: Text('Українська')),
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'pl', child: Text('Polski')),
              ],
              onChanged: (v) { if (v != null) update('language', v); },
            ),
            switchTile(tr('Компактний режим', 'Compact mode', 'Tryb kompaktowy'), 'compact', subtitle: tr('Зменшує відступи між елементами', 'Reduces spacing between elements', 'Zmniejsza odstępy między elementami')),
          ]),
          section(tr('Сповіщення', 'Notifications', 'Powiadomienia'), Icons.notifications_outlined, [
            switchTile('Push', 'push'),
            switchTile('Email', 'emailNotifications'),
            switchTile(tr('Звуки', 'Sounds', 'Dźwięki'), 'sounds'),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              value: data['reminderFrequency'] as int,
              decoration: InputDecoration(labelText: tr('Частота нагадувань', 'Reminder frequency', 'Częstotliwość przypomnień'), border: const OutlineInputBorder()),
              items: [
                DropdownMenuItem(value: 1, child: Text(tr('Щодня', 'Daily', 'Codziennie'))),
                DropdownMenuItem(value: 2, child: Text(tr('Кожні 2 дні', 'Every 2 days', 'Co 2 dni'))),
                DropdownMenuItem(value: 7, child: Text(tr('Щотижня', 'Weekly', 'Co tydzień'))),
                DropdownMenuItem(value: 30, child: Text(tr('Щомісяця', 'Monthly', 'Co miesiąc'))),
              ],
              onChanged: (v) { if (v != null) update('reminderFrequency', v); },
            ),
          ]),
          section(tr('Улюблені категорії', 'Favorite categories', 'Ulubione kategorie'), Icons.category_outlined, [
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final category in (data['categories'] as List).cast<String>())
                InputChip(
                  label: Text(category),
                  onDeleted: () => update('categories', (data['categories'] as List).where((e) => e != category).toList()),
                ),
              ActionChip(avatar: const Icon(Icons.add, size: 18), label: Text(tr('Додати', 'Add', 'Dodaj')), onPressed: addCategory),
            ]),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            OutlinedButton.icon(onPressed: resetDefaults, icon: const Icon(Icons.restart_alt), label: Text(tr('Скинути до типових', 'Reset defaults', 'Przywróć domyślne'))),
            FilledButton.icon(onPressed: exportSettings, icon: const Icon(Icons.data_object), label: Text(tr('Експортувати налаштування', 'Export settings', 'Eksportuj ustawienia'))),
          ]),
          const SizedBox(height: 12),
          Text(
            tr('Дані зберігаються локально на пристрої та залишаються після перезапуску застосунку.',
               'Data is stored locally on the device and remains after restarting the app.',
               'Dane są przechowywane lokalnie na urządzeniu i pozostają po ponownym uruchomieniu aplikacji.'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
