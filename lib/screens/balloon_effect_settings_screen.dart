import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pangteojyo/l10n/app_localizations.dart';
import 'package:pangteojyo/service/admob_service.dart';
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
  int? _confettiColor1;
  int? _confettiColor2;
  int? _confettiColor3;
  int? _confettiColor4;
  bool _loading = true;
  bool _saving = false;
  bool _discarding = false;
  bool _showingAd = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await Future.wait([
      GameStorage.getInt(GameStorage.balloonEffectType, defaultValue: AppConst.balloonEffectTypeConfetti),
      GameStorage.getConfettiMode(),
      GameStorage.getConfettiColors(),
    ]);
    if (!mounted) return;
    setState(() {
      _type = _valid(values[0] as int, [AppConst.balloonEffectTypeConfetti], AppConst.balloonEffectTypeConfetti);
      _confettiMode = _valid(values[1] as int, [AppConst.confettiModeBasic, AppConst.confettiModeRainbow, AppConst.confettiModeSelect], AppConst.confettiModeBasic);
      final colors = values[2] as List<int>;
      _confettiColor1 = _validOptionalColor(colors[0]);
      _confettiColor2 = _validOptionalColor(colors[1]);
      _confettiColor3 = _validOptionalColor(colors[2]);
      _confettiColor4 = _validOptionalColor(colors[3]);
      _loading = false;
    });
  }

  int _valid(int? value, List<int> allowed, int fallback) => allowed.contains(value) ? value! : fallback;
  int? _validOptionalColor(int? value) => value != null && (value >> 24) == 0xFF ? value : null;

  void _setConfettiColor(int colorNumber, int? color) {
    setState(() {
      switch (colorNumber) {
        case 1:
          _confettiColor1 = color;
          if (color == null) {
            _confettiColor2 = null;
            _confettiColor3 = null;
            _confettiColor4 = null;
          }
          break;
        case 2:
          _confettiColor2 = color;
          if (color == null) {
            _confettiColor3 = null;
            _confettiColor4 = null;
          }
          break;
        case 3:
          _confettiColor3 = color;
          if (color == null) {
            _confettiColor4 = null;
          }
          break;
        case 4:
          _confettiColor4 = color;
          break;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (_type == AppConst.balloonEffectTypeConfetti && _confettiMode == AppConst.confettiModeSelect) {
      final colors = [_confettiColor1, _confettiColor2, _confettiColor3, _confettiColor4];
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
      if (_confettiColor1 == null) {
        await Fluttertoast.showToast(msg: l10n.balloonEffectSelectColorNumberMessage(1));
        return;
      }
    }
    setState(() => _saving = true);
    await Future.wait([
      GameStorage.setInt(GameStorage.balloonEffectType, _type),
      GameStorage.setInt(GameStorage.balloonEffectTypeConfettiMode, _confettiMode),
      GameStorage.setConfettiColors([
        _confettiColor1 ?? 0,
        _confettiColor2 ?? 0,
        _confettiColor3 ?? 0,
        _confettiColor4 ?? 0,
      ]),
    ]);
    final count = await GameStorage.incrementAdBalloonEffectCount();
    final shouldShowAd = count >= 2 && (kDebugMode || await _hasNetworkConnection());
    if (shouldShowAd) {
      if (mounted) setState(() => _showingAd = true);
      try {
        final adShown = await (kDebugMode ? _showDebugAdFeedback() : AdmobService.showAppOpenAd());
        if (adShown) {
          await GameStorage.setInt(GameStorage.adBalloonEffectCountKey, 0);
        } else {
          await GameStorage.incrementAdBalloonEffectCount();
        }
      } finally {
        if (mounted) setState(() => _showingAd = false);
      }
    }
    if (mounted) {
      if (!(kDebugMode && shouldShowAd)) {
        await Fluttertoast.showToast(msg: l10n.balloonEffectSavedToast);
      }
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<bool> _hasNetworkConnection() async {
    try {
      final connectivity = await Connectivity().checkConnectivity();
      return connectivity.any((result) => result != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _showDebugAdFeedback() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await Fluttertoast.showToast(msg: 'Debugging mode');
    return true;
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
      child: Stack(children: [
        Scaffold(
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
                  ])),
                  if (_type == AppConst.balloonEffectTypeConfetti) ...[
                    _section(l10n.balloonEffectConfettiMode, Wrap(spacing: 8, runSpacing: 8, children: [
                      _choice(l10n.balloonEffectBasic, _confettiMode == AppConst.confettiModeBasic, () => setState(() => _confettiMode = AppConst.confettiModeBasic)),
                      _choice(l10n.balloonEffectRainbow, _confettiMode == AppConst.confettiModeRainbow, () => setState(() => _confettiMode = AppConst.confettiModeRainbow)),
                      _choice(l10n.balloonEffectColorSelection, _confettiMode == AppConst.confettiModeSelect, () => setState(() => _confettiMode = AppConst.confettiModeSelect)),
                    ])),
                    if (_confettiMode == AppConst.confettiModeSelect) ...[
                      _colorSlot(l10n.balloonEffectColor1, _confettiColor1, (v) => _setConfettiColor(1, v)),
                      _colorSlot(l10n.balloonEffectColor2, _confettiColor2, (v) => _setConfettiColor(2, v)),
                      _colorSlot(l10n.balloonEffectColor3, _confettiColor3, (v) => _setConfettiColor(3, v)),
                      _colorSlot(l10n.balloonEffectColor4, _confettiColor4, (v) => _setConfettiColor(4, v)),
                    ],
                  ]
                ])),
                SafeArea(top: false, child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: SizedBox(width: double.infinity, child: FilledButton(
                    onPressed: _saving || _showingAd ? null : _save,
                    style: FilledButton.styleFrom(backgroundColor: AppConst.mainColor, padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: Text(l10n.balloonEffectSave),
                  )),
                )),
              ]),
        ),
        if (_showingAd) ...[
          const Positioned.fill(
            child: ModalBarrier(dismissible: false, color: Color(0x66000000)),
          ),
          const Center(child: CircularProgressIndicator()),
        ],
      ]),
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
