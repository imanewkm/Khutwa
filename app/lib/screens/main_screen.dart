import 'package:flutter/material.dart';

import '../constants/labels.dart';
import '../controller/app_controller.dart';
import '../models/app_state.dart';
import '../theme.dart';
import '../widgets/camera_view.dart';
import '../widgets/khutwa_mark.dart';

/// Diagnostics overlay. Turn on with `--dart-define=DEBUG_HUD=true`.
const bool kShowDebug = bool.fromEnvironment('DEBUG_HUD');

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  final AppController c = AppController.instance;

  /// High-contrast mode: black background, white outlines, larger controls.
  bool get _hc => c.settings.highContrast;
  Color get _background => _hc ? Colors.black : Brand.night;

  String _t(Map<String, String> label) => pick(label, c.curLang);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    c.updateAccessibility(WidgetsBinding.instance.platformDispatcher
        .accessibilityFeatures.accessibleNavigation);
    // Auto-activate on launch (no tap-to-start screen): request permissions,
    // greet, and begin listening as soon as the first frame is up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (c.state == AppState.idle) c.activate();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() {
    c.updateAccessibility(WidgetsBinding.instance.platformDispatcher
        .accessibilityFeatures.accessibleNavigation);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.inactive) {
      c.onAppPause();
      if (s == AppLifecycleState.paused) c.onAppHidden();
    } else if (s == AppLifecycleState.resumed) {
      c.onAppResume();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => Directionality(
        textDirection: c.isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: _background,
          // Long-press anywhere → SOS, so a blind user can trigger an emergency
          // without locating the button.
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPress: c.triggerSOS,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Hidden from screen readers while the SOS countdown covers it.
                ExcludeSemantics(excluding: c.sosConfirming, child: _body()),
                if (c.sosConfirming) _sosCountdown(),
                if (kShowDebug) _debugHud(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    const gap = SizedBox(height: 14);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            gap,
            Expanded(child: _tile()),
            gap,
            if (c.canSendAllClear) ...[_allClearButton(), gap],
            _controls(),
            gap,
            _sosButton(),
          ],
        ),
      ),
    );
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: _OneLine(_t(lblAppName),
                  header: true, size: 24, weight: FontWeight.w700),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: _OneLine(
                  _t(c.detectionLost
                      ? lblDetectionLost
                      : c.cameraOn
                          ? lblCameraOn
                          : lblCameraOff),
                  size: 18, weight: FontWeight.w400),
            ),
          ],
        ),
      );

  /// The yellow tile: one very large button. Tapping it starts or stops
  /// listening. Bars mean "go", dots mean an obstacle is close.
  Widget _tile() {
    final hazard = c.hazard;
    final String title, detail;
    if (hazard != null) {
      title = hazard.spokenFor(c.curLang);
      detail = '';
    } else {
      switch (c.state) {
        case AppState.idle:
          title = _t(lblTapAndSpeak);
          detail = _t(c.cameraOn ? hintSayWhatSee : hintSayOpenCamera);
        case AppState.listening:
          title = c.statusText;
          detail = _t(c.cameraOn ? hintSayWhatSee : hintSayOpenCamera);
        case AppState.responding:
          title = '';
          detail = c.statusText;
      }
    }
    return Semantics(
      button: true,
      label: _t(lblMicrophone),
      hint: _t(switch (c.state) {
        AppState.idle => hintOrbIdle,
        AppState.listening => hintOrbListening,
        AppState.responding => hintOrbSpeaking,
      }),
      onTap: c.toggleListening,
      // Khutwa says the tile's words itself; a screen reader must not repeat them.
      excludeSemantics: true,
      child: Material(
        color: Brand.yellow,
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: c.toggleListening,
          child: Padding(
            padding: const EdgeInsets.all(26),
            child: LayoutBuilder(
              builder: (context, box) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.topStart,
                            child: hazard != null && hazard.isNear
                                ? const WarningDots()
                                : KhutwaMark(
                                    walking: c.state == AppState.listening),
                          ),
                        ),
                        CameraView(controller: c),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Large system fonts and long sentences shrink to fit instead
                  // of being cut off.
                  ConstrainedBox(
                    constraints:
                        BoxConstraints(maxHeight: box.maxHeight * 0.62),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.bottomStart,
                      child: SizedBox(
                        width: box.maxWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (title.isNotEmpty)
                              Text(title,
                                  style: const TextStyle(
                                      color: Brand.night,
                                      fontSize: 38,
                                      height: 1.2,
                                      fontWeight: FontWeight.w700)),
                            if (title.isNotEmpty && detail.isNotEmpty)
                              const SizedBox(height: 8),
                            if (detail.isNotEmpty)
                              Text(detail,
                                  style: TextStyle(
                                      color: Brand.night,
                                      fontSize: title.isEmpty ? 26 : 22,
                                      height: 1.4,
                                      fontWeight: title.isEmpty
                                          ? FontWeight.w600
                                          : FontWeight.w400)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _controls() => Row(
        children: [
          _control(
            icon: c.cameraOn ? Icons.videocam : Icons.videocam_outlined,
            label: _t(lblCamera),
            active: c.cameraOn,
            onTap: () => c.cameraOn ? c.stopCamera() : c.startCamera(),
          ),
          const SizedBox(width: 12),
          _control(
              icon: Icons.people_outline,
              label: _t(lblFamily),
              onTap: c.openFamily),
          const SizedBox(width: 12),
          _control(
              icon: Icons.tune, label: _t(lblSettings), onTap: c.openSettings),
        ],
      );

  Widget _control({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool? active,
  }) {
    final on = active ?? false;
    final fg = on ? Brand.night : Colors.white;
    return Expanded(
      child: Semantics(
        button: true,
        toggled: active,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: on ? Colors.white : (_hc ? Colors.black : Brand.surface),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: _hc
                ? const BorderSide(color: Colors.white, width: 3)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: _hc ? 112 : 96,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: fg, size: _hc ? 40 : 34),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _OneLine(label,
                        size: _hc ? 20 : 18,
                        weight: FontWeight.w600,
                        color: fg),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sosButton() => Semantics(
        button: true,
        label: _t(lblSosButton),
        onTap: c.triggerSOS,
        excludeSemantics: true,
        child: Material(
          color: Brand.red,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Colors.white, width: 3),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: c.triggerSOS,
            child: SizedBox(
              height: _hc ? 108 : 92,
              child: const Center(
                child: _OneLine('SOS', size: 36, weight: FontWeight.w700),
              ),
            ),
          ),
        ),
      );

  /// Shown after an SOS until every contact has been told the user is safe.
  Widget _allClearButton() => _WhiteButton(
        text: _t(c.confirmingAllClear ? lblFalseAlarmConfirm : lblFalseAlarm),
        height: 104,
        size: 26,
        onTap: c.requestAllClear,
      );

  /// Covers the screen during the SOS countdown: a large "send now" area and a
  /// separate cancel button at the bottom. No answer sends the alert. A practice
  /// run looks the same, in blue.
  Widget _sosCountdown() {
    final practice = c.sosPractice;
    final contacts = c.settings.emergencyContacts.length;
    return Material(
      color: practice ? Brand.practice : Brand.red,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  liveRegion: true,
                  label: _t(practice ? lblPracticeBanner : lblSosCountdown),
                  onTap: c.confirmSosNow,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: c.confirmSosNow,
                    // Long press is always the real SOS, even during practice.
                    onLongPress: practice ? c.triggerSOS : c.confirmSosNow,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
                      child: LayoutBuilder(
                        builder: (context, box) => FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.topStart,
                          child: SizedBox(
                            width: box.maxWidth,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  practice
                                      ? _t(lblPracticeBanner)
                                      : sosCountdownTitle(c.curLang, contacts),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 36,
                                      height: 1.2,
                                      fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  '${c.sosCountdown}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 200,
                                      height: 1.1,
                                      fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _t(practice ? lblTapToFinishPractice : lblTapToSendSos),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      height: 1.4),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _WhiteButton(
                text: _t(lblCancelSos),
                height: 160,
                size: 40,
                onTap: c.cancelSosConfirm,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _debugHud() => Align(
        alignment: Alignment.topCenter,
        child: IgnorePointer(
          child: SafeArea(
            child: Container(
              color: const Color(0xAA000000),
              padding: const EdgeInsets.all(6),
              child: Text(c.debugHud, style: const TextStyle(fontSize: 11)),
            ),
          ),
        ),
      );
}

/// One line of text that shrinks instead of wrapping or being cut off.
class _OneLine extends StatelessWidget {
  final String text;
  final double size;
  final FontWeight weight;
  final Color color;
  final bool header;
  const _OneLine(this.text,
      {required this.size,
      required this.weight,
      this.color = Colors.white,
      this.header = false});

  @override
  Widget build(BuildContext context) => Semantics(
        header: header,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text,
              maxLines: 1,
              style:
                  TextStyle(color: color, fontSize: size, fontWeight: weight)),
        ),
      );
}

class _WhiteButton extends StatelessWidget {
  final String text;
  final double height;
  final double size;
  final VoidCallback onTap;
  const _WhiteButton(
      {required this.text,
      required this.height,
      required this.size,
      required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Brand.night,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          ),
          onPressed: onTap,
          child: LayoutBuilder(
            builder: (context, box) => FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth),
                child: Text(text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: size,
                        height: 1.25,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ),
      );
}
