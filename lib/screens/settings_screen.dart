import 'package:flutter/material.dart';
import 'package:pangteojyo/l10n/app_localizations.dart';
import 'package:pangteojyo/utils/app_language.dart';
import 'package:pangteojyo/utils/app_const.dart';
import 'package:pangteojyo/utils/game_storage.dart';
import 'package:pangteojyo/utils/vibration_feedback.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _backgroundMusic = true;
  bool _vibration = false;
  int _language = 0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final music = await GameStorage.getSetting(GameStorage.settingBackgroundMusic, defaultValue: true);
    final vibration = await GameStorage.getSetting(GameStorage.settingVibration, defaultValue: false);
    final language = await GameStorage.getLanguage();
    if (!mounted) return;
    setState(() {
      _backgroundMusic = music;
      _vibration = vibration;
      _language = language;
    });
  }

  Future<void> _setLanguage(int value) async {
    setState(() => _language = value);
    appLanguageMode.value = value;
    await GameStorage.setLanguage(value);
  }

  Future<void> _setValue(String key, bool value, {required bool isMusic}) async {
    setState(() {
      if (isMusic) {
        _backgroundMusic = value;
      } else {
        _vibration = value;
      }
    });
    await GameStorage.setSetting(key, value);
    if (!isMusic && value) {
      await VibrationFeedback.vibrate(durationMs: 300);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppConst.bgColor,
      appBar: AppBar(
        backgroundColor: AppConst.bgColor,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.settingsScreenTitle),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _LanguageTile(
              title: l10n.settingsLanguageTitle,
              value: _language,
              systemLanguage: l10n.settingsSystemLanguage,
              onChanged: _setLanguage,
            ),
            const SizedBox(height: 12),
            _SettingTile(
              title: l10n.settingsBackgroundMusicTitle,
              description: l10n.settingsBackgroundMusicDescription,
              value: _backgroundMusic,
              onChanged: (value) => _setValue(GameStorage.settingBackgroundMusic, value, isMusic: true),
            ),
            const SizedBox(height: 12),
            _SettingTile(
              title: l10n.settingsVibrationTitle,
              description: l10n.settingsVibrationDescription,
              value: _vibration,
              onChanged: (value) => _setValue(GameStorage.settingVibration, value, isMusic: false),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({required this.title, required this.value, required this.systemLanguage, required this.onChanged});
  final String title;
  final int value;
  final String systemLanguage;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
          DropdownButton<int>(
            value: value,
            underline: const SizedBox.shrink(),
            items: [
              DropdownMenuItem(value: 0, child: Text(systemLanguage)),
              const DropdownMenuItem(value: 1, child: Text('English')),
              const DropdownMenuItem(value: 2, child: Text('한국어')),
            ],
            onChanged: (selected) {
              if (selected != null) onChanged(selected);
            },
          ),
        ],
      ),
    ),
  );
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({required this.title, required this.description, required this.value, required this.onChanged});
  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: SwitchListTile.adaptive(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Text(description)),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppConst.mainColor,
    ),
  );
}
