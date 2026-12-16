import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:pangteojyo/l10n/app_localizations.dart';
import 'package:pangteojyo/utils/app_const.dart';
import 'package:pangteojyo/utils/base_game_state.dart';
import 'package:pangteojyo/utils/game_storage.dart';

class BalloonEffectSettingsScreen extends StatefulWidget {
  const BalloonEffectSettingsScreen({super.key});

  @override
  State<BalloonEffectSettingsScreen> createState() => _BalloonEffectSettingsScreenState();
}

class _BalloonEffectSettingsScreenState extends State<BalloonEffectSettingsScreen> {
  int _type = AppConst.balloonEffectTypeConfetti;
  int _confettiMode = AppConst.confettiModeBasic;
  int? _confettiColor;
  int? _confettiColor1;
  int? _confettiColor2;
  int? _confettiColor3;
  int _animalSpecies = AppConst.animalSpeciesBear;
  int _animalColor = AppConst.balloonColors.first.toARGB32();
  int _animalSize = AppConst.animalSizeLv1;
  bool _loading = true;
  bool _saving = false;
  bool _discarding = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await Future.wait([
      GameStorage.getInt(GameStorage.balloonEffectType, defaultValue: AppConst.balloonEffectTypeConfetti),
      GameStorage.getConfettiMode(),
      GameStorage.getInt(GameStorage.balloonEffectTypeConfettiColor, defaultValue: 0),
      GameStorage.getInt(GameStorage.balloonEffectTypeConfettiColor1, defaultValue: 0),
      GameStorage.getInt(GameStorage.balloonEffectTypeConfettiColor2, defaultValue: 0),
      GameStorage.getInt(GameStorage.balloonEffectTypeConfettiColor3, defaultValue: 0),
      GameStorage.getInt(GameStorage.balloonEffectTypeAnimalSpecies, defaultValue: AppConst.animalSpeciesBear),
      GameStorage.getInt(GameStorage.balloonEffectTypeAnimalColor, defaultValue: AppConst.balloonColors.first.toARGB32()),
      GameStorage.getInt(GameStorage.balloonEffectTypeAnimalSize, defaultValue: AppConst.animalSizeLv1),
    ]);
    if (!mounted) return;
    setState(() {
      _type = _valid(values[0], [AppConst.balloonEffectTypeConfetti, AppConst.balloonEffectTypeAnimal], AppConst.balloonEffectTypeConfetti);
      _confettiMode = _valid(values[1], [AppConst.confettiModeBasic, AppConst.confettiModeRainbow, AppConst.confettiModeSelect], AppConst.confettiModeBasic);
      _confettiColor = _validOptionalColor(values[2]);
      _confettiColor1 = _validOptionalColor(values[3]);
      _confettiColor2 = _validOptionalColor(values[4]);
      _confettiColor3 = _validOptionalColor(values[5]);
      _animalSpecies = _valid(values[6], [AppConst.animalSpeciesBear, AppConst.animalSpeciesRabbit, AppConst.animalSpeciesCat], AppConst.animalSpeciesBear);
      _animalColor = _validColor(values[7]);
      _animalSize = _valid(values[8], [AppConst.animalSizeLv1, AppConst.animalSizeLv2, AppConst.animalSizeLv3], AppConst.animalSizeLv1);
      _loading = false;
    });
  }

  int _valid(int? value, List<int> allowed, int fallback) => allowed.contains(value) ? value! : fallback;
  int _validColor(int? value, [int fallback = 0xFFE62169]) => value != null && (value >> 24) == 0xFF ? value : fallback;
  int? _validOptionalColor(int? value) => value != null && (value >> 24) == 0xFF ? value : null;

  void _setConfettiColor(int slot, int? color) {
    setState(() {
      switch (slot) {
        case 0:
          _confettiColor = color;
          if (color == null) {
            _confettiColor1 = null;
            _confettiColor2 = null;
            _confettiColor3 = null;
          }
          break;
        case 1:
          _confettiColor1 = color;
          if (color == null) {
            _confettiColor2 = null;
            _confettiColor3 = null;
          }
          break;
        case 2:
          _confettiColor2 = color;
          if (color == null) _confettiColor3 = null;
          break;
        case 3:
          _confettiColor3 = color;
          break;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (_type == AppConst.balloonEffectTypeConfetti && _confettiMode == AppConst.confettiModeSelect) {
      final colors = [_confettiColor, _confettiColor1, _confettiColor2, _confettiColor3];
      final selectedColors = colors.whereType<int>().toList();
      if (selectedColors.toSet().length != selectedColors.length) {
        await Fluttertoast.showToast(msg: l10n.balloonEffectDuplicateColorsMessage);
        return;
      }
      final hasGap = colors.asMap().entries.any(
        (entry) => entry.value != null && colors.take(entry.key).any((color) => color == null),
      );
      if (hasGap) {
        final firstUnselectedIndex = colors.indexOf(null);
        await Fluttertoast.showToast(msg: l10n.balloonEffectSelectColorNumberMessage(firstUnselectedIndex + 1));
        return;
      }
      if (_confettiColor == null) {
        await Fluttertoast.showToast(msg: l10n.balloonEffectSelectColorNumberMessage(1));
        return;
      }
    }
    setState(() => _saving = true);
    await Future.wait([
      GameStorage.setInt(GameStorage.balloonEffectType, _type),
      GameStorage.setInt(GameStorage.balloonEffectTypeConfettiMode, _confettiMode),
      GameStorage.setInt(GameStorage.balloonEffectTypeConfettiColor, _confettiColor ?? 0),
      GameStorage.setInt(GameStorage.balloonEffectTypeConfettiColor1, _confettiColor1 ?? 0),
      GameStorage.setInt(GameStorage.balloonEffectTypeConfettiColor2, _confettiColor2 ?? 0),
      GameStorage.setInt(GameStorage.balloonEffectTypeConfettiColor3, _confettiColor3 ?? 0),
      GameStorage.setInt(GameStorage.balloonEffectTypeAnimalSpecies, _animalSpecies),
      GameStorage.setInt(GameStorage.balloonEffectTypeAnimalColor, _animalColor),
      GameStorage.setInt(GameStorage.balloonEffectTypeAnimalSize, _animalSize),
    ]);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmBack() async {
    if (_saving || _discarding) return;
    setState(() => _discarding = true);
    final l10n = AppLocalizations.of(context)!;
    final result = await GameDialog.show<String>(
      context: context,
      title: l10n.balloonEffectUnsavedTitle,
      message: l10n.balloonEffectUnsavedMessage,
      buttonsBuilder: (dialogContext) => [
        GameDialogButton(
          label: l10n.baseGameStateQuitButton,
          onPressed: () => Navigator.pop(dialogContext, 'discard'),
        ),
        GameDialogButton(
          label: l10n.balloonEffectSave,
          isPrimary: true,
          onPressed: () => Navigator.pop(dialogContext, 'save'),
        ),
      ],
    );
    if (!mounted) return;
    setState(() => _discarding = false);
    if (result == 'save') await _save();
    if (result == 'discard' && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _confirmBack(); },
      child: Scaffold(
        backgroundColor: AppConst.bgColor,
        appBar: AppBar(
          backgroundColor: AppConst.bgColor,
          surfaceTintColor: Colors.transparent,
          title: Text(l10n.balloonEffectSettingsTitle),
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _confirmBack),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
                  _section(l10n.balloonEffectTypeTitle, Wrap(spacing: 8, children: [
                    _choice(l10n.balloonEffectConfetti, _type == AppConst.balloonEffectTypeConfetti, () => setState(() => _type = AppConst.balloonEffectTypeConfetti)),
                    _choice(l10n.balloonEffectAnimal, _type == AppConst.balloonEffectTypeAnimal, () => setState(() => _type = AppConst.balloonEffectTypeAnimal)),
                  ])),
                  if (_type == AppConst.balloonEffectTypeConfetti) ...[
                    _section(l10n.balloonEffectConfettiMode, Wrap(spacing: 8, runSpacing: 8, children: [
                      _choice(l10n.balloonEffectBasic, _confettiMode == AppConst.confettiModeBasic, () => setState(() => _confettiMode = AppConst.confettiModeBasic)),
                      _choice(l10n.balloonEffectRainbow, _confettiMode == AppConst.confettiModeRainbow, () => setState(() => _confettiMode = AppConst.confettiModeRainbow)),
                      _choice(l10n.balloonEffectColorSelection, _confettiMode == AppConst.confettiModeSelect, () => setState(() => _confettiMode = AppConst.confettiModeSelect)),
                    ])),
                    if (_confettiMode == AppConst.confettiModeSelect) ...[
                      _colorSlot(l10n.balloonEffectColor1, _confettiColor, (v) => _setConfettiColor(0, v)),
                      _colorSlot(l10n.balloonEffectColor2, _confettiColor1, (v) => _setConfettiColor(1, v)),
                      _colorSlot(l10n.balloonEffectColor3, _confettiColor2, (v) => _setConfettiColor(2, v)),
                      _colorSlot(l10n.balloonEffectColor4, _confettiColor3, (v) => _setConfettiColor(3, v)),
                    ],
                  ] else ...[
                    _section(l10n.balloonEffectAnimalSpecies, Wrap(spacing: 8, children: [
                      _choice(l10n.balloonEffectBear, _animalSpecies == AppConst.animalSpeciesBear, () => setState(() => _animalSpecies = AppConst.animalSpeciesBear)),
                      _choice(l10n.balloonEffectRabbit, _animalSpecies == AppConst.animalSpeciesRabbit, () => setState(() => _animalSpecies = AppConst.animalSpeciesRabbit)),
                      _choice(l10n.balloonEffectCat, _animalSpecies == AppConst.animalSpeciesCat, () => setState(() => _animalSpecies = AppConst.animalSpeciesCat)),
                    ])),
                    _colorSection(l10n.balloonEffectColor, _animalColor, (v) => setState(() => _animalColor = v)),
                    _section(l10n.balloonEffectSize, Wrap(spacing: 8, children: [
                      for (var size = AppConst.animalSizeLv1; size <= AppConst.animalSizeLv3; size++) _choice('$size', _animalSize == size, () => setState(() => _animalSize = size)),
                    ])),
                  ],
                ])),
                SafeArea(top: false, child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: SizedBox(width: double.infinity, child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(backgroundColor: AppConst.mainColor, padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: Text(l10n.balloonEffectSave),
                  )),
                )),
              ]),
      ),
    );
  }

  Widget _section(String title, Widget child) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 12),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: child),
    ])),
  );

  Widget _choice(String label, bool selected, VoidCallback onTap) => ChoiceChip(
    label: Text(label), selected: selected, onSelected: (_) => onTap(), selectedColor: AppConst.mainColor.withValues(alpha: .2),
  );

  Widget _colorSection(String title, int selected, ValueChanged<int> onSelect) => _section(title, Wrap(spacing: 10, runSpacing: 10, children: [
    for (final color in AppConst.balloonColors)
      InkWell(onTap: () => onSelect(color.toARGB32()), borderRadius: BorderRadius.circular(20), child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: selected == color.toARGB32() ? Colors.black : Colors.white, width: selected == color.toARGB32() ? 3 : 1)),
      )),
  ]));

  Widget _colorSlot(String title, int? selected, ValueChanged<int?> onSelect) => _section(title, Wrap(spacing: 10, runSpacing: 10, children: [
    InkWell(
      onTap: () => onSelect(null),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: selected == null ? Colors.black : Colors.grey.shade400, width: selected == null ? 3 : 1),
        ),
        child: const Icon(Icons.close, size: 20),
      ),
    ),
    for (final color in AppConst.balloonColors)
      InkWell(onTap: () => onSelect(color.toARGB32()), borderRadius: BorderRadius.circular(20), child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: selected == color.toARGB32() ? Colors.black : Colors.white, width: selected == color.toARGB32() ? 3 : 1)),
      )),
  ]));
}
