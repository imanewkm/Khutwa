import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/labels.dart';
import '../controller/app_controller.dart';
import '../services/settings_service.dart';
import '../theme.dart';
import '../widgets/contacts_editor.dart';

/// Port of settings.html. All values persist to SharedPreferences.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService s = SettingsService.instance;
  late final TextEditingController _whatsapp =
      TextEditingController(text: s.familyWhatsapp);

  @override
  void dispose() {
    _whatsapp.dispose();
    super.dispose();
  }

  String get _speedLabel {
    final r = s.speechRate;
    final lang = s.lang;
    if (r <= 0.75) return pick(lblSlow, lang);
    if (r >= 1.25) return pick(lblVeryFast, lang);
    if (r >= 1.05) return pick(lblFast, lang);
    if (r <= 0.85) return pick(lblSlow, lang);
    return pick(lblNormalSpeed, lang);
  }

  String get _sensLabel =>
      {
        1: pick(lblQuiet, s.lang),
        2: pick(lblMedium, s.lang),
        3: pick(lblNoisy, s.lang),
      }[s.sensitivity] ??
      pick(lblMedium, s.lang);

  @override
  Widget build(BuildContext context) {
    final lang = s.lang;
    final rtl = lang == 'ar';
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Brand.night,
        appBar: AppBar(
          title: Text(pick(lblSettings, lang)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _group('Language / Langue / اللغة', [
              Row(
                children: [
                  _langBtn('Français', 'fr'),
                  const SizedBox(width: 10),
                  _langBtn('English', 'en'),
                  const SizedBox(width: 10),
                  _langBtn('العربية', 'ar'),
                ],
              ),
            ]),
            _group('${pick(lblSpeechSpeed, lang)}  ($_speedLabel)', [
              Slider(
                min: 0.7,
                max: 1.3,
                divisions: 6,
                value: s.speechRate.clamp(0.7, 1.3),
                label: _speedLabel,
                semanticFormatterCallback: (_) =>
                    '${pick(lblSpeechSpeed, lang)}, $_speedLabel',
                onChanged: (v) => setState(() => s.speechRate = v),
              ),
            ]),
            _group('${pick(lblVolume, lang)}  (${(s.volume * 100).round()}%)', [
              Slider(
                min: 0,
                max: 1,
                divisions: 10,
                value: s.volume,
                label: '${(s.volume * 100).round()}%',
                semanticFormatterCallback: (v) =>
                    '${pick(lblVolume, lang)}, ${(v * 100).round()}%',
                onChanged: (v) => setState(() => s.volume = v),
              ),
            ]),
            _group(pick(lblSoundEffects, lang), [
              _toggle(pick(lblBeepsHaptics, lang), s.soundEffects,
                  (v) => setState(() => s.soundEffects = v)),
            ]),
            _group(pick(lblAccessibility, lang), [
              _toggle(pick(lblHighContrast, lang), s.highContrast,
                  (v) => setState(() => s.highContrast = v)),
              Text(
                pick(descAccessibility, lang),
                style: const TextStyle(
                    color: Brand.muted, fontSize: Brand.minText),
              ),
            ]),
            _group('${pick(lblDetectionSensitivity, lang)}  ($_sensLabel)', [
              Slider(
                min: 1,
                max: 3,
                divisions: 2,
                value: s.sensitivity.toDouble(),
                label: _sensLabel,
                semanticFormatterCallback: (_) =>
                    '${pick(lblDetectionSensitivity, lang)}, $_sensLabel',
                onChanged: (v) => setState(() => s.sensitivity = v.round()),
              ),
              Text(
                pick(descSensitivity, lang),
                style: const TextStyle(
                    color: Brand.muted, fontSize: Brand.minText),
              ),
              const SizedBox(height: 8),
              _toggle(pick(lblWarnUnknown, lang), s.announceUnknownObjects,
                  (v) => setState(() => s.announceUnknownObjects = v)),
              Text(
                pick(descWarnUnknown, lang),
                style: const TextStyle(
                    color: Brand.muted, fontSize: Brand.minText),
              ),
              const SizedBox(height: 8),
              // Only useful once a depth model is bundled.
              if (AppController.instance.detector.isDepthLoaded) ...[
                _toggle(pick(lblDepthDistance, lang), s.depthEnabled,
                    (v) => setState(() => s.depthEnabled = v)),
                Text(
                  pick(descDepth, lang),
                  style: const TextStyle(
                      color: Brand.muted, fontSize: Brand.minText),
                ),
              ],
            ]),
            _group(pick(lblLocationServices, lang), [
              _toggle(pick(lblLocationSharing, lang), s.gpsEnabled,
                  (v) => setState(() => s.gpsEnabled = v)),
              Text(
                pick(descLocationSharing, lang),
                style: const TextStyle(
                    color: Brand.muted, fontSize: Brand.minText),
              ),
            ]),
            _group(pick(lblCameraAutoStart, lang), [
              _toggle(pick(lblAutoActivateCamera, lang), s.autoCamera,
                  (v) => setState(() => s.autoCamera = v)),
            ]),
            _group(pick(lblEmergencyContacts, lang), [
              Text(
                pick(descEmergencyContacts, lang),
                style: const TextStyle(
                    color: Brand.muted, fontSize: Brand.minText),
              ),
              const SizedBox(height: 12),
              const ContactsEditor(),
              const SizedBox(height: 6),
              _input(pick(lblWhatsappNumber, lang), _whatsapp,
                  (v) => s.familyWhatsapp = v),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _testCall,
                  icon: const Icon(Icons.phone),
                  label: Text(pick(lblTestCall, lang)),
                ),
              ),
            ]),
            _group(pick(lblEmergencyBehaviour, lang), [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop('practice'),
                  child: Text(pick(lblPractice, lang)),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                pick(descPractice, lang),
                style: const TextStyle(
                    color: Brand.muted, fontSize: Brand.minText),
              ),
              const SizedBox(height: 14),
              _toggle(pick(lblConfirmSosToggle, lang), s.confirmSos,
                  (v) => setState(() => s.confirmSos = v)),
              Text(
                pick(descConfirmSos, lang),
                style: const TextStyle(
                    color: Brand.muted, fontSize: Brand.minText),
              ),
              const SizedBox(height: 14),
              _toggle(pick(lblCallFirstContact, lang), s.autoCallOnSos,
                  (v) => setState(() => s.autoCallOnSos = v)),
              const SizedBox(height: 14),
              Text(
                '${pick(lblLocationCheckIn, lang)} ${s.sosCheckInMinutes} ${pick(lblMinutesUnit, lang)}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
              Slider(
                min: 1,
                max: 10,
                divisions: 9,
                value: s.sosCheckInMinutes.toDouble(),
                label: '${s.sosCheckInMinutes} ${pick(lblMinutesUnit, lang)}',
                semanticFormatterCallback: (v) =>
                    '${pick(lblLocationCheckIn, lang)} ${v.round()} ${pick(lblMinutesUnit, lang)}',
                onChanged: (v) =>
                    setState(() => s.sosCheckInMinutes = v.round()),
              ),
              Text(
                pick(descCheckIn, lang),
                style: const TextStyle(
                    color: Brand.muted, fontSize: Brand.minText),
              ),
            ]),
            _group(pick(lblAbout, lang), [
              Text(
                pick(descAbout, lang),
                style: const TextStyle(
                    color: Brand.muted, fontSize: Brand.minText, height: 1.5),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  void _testCall() async {
    final cs = s.emergencyContacts;
    final phone = cs.isNotEmpty ? cs.first.phone.trim() : '';
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pick(msgAddPhoneFirst, s.lang))),
      );
      return;
    }
    try {
      await launchUrl(Uri.parse('tel:$phone'),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _group(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Brand.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
                color: Colors.white,
                fontSize: Brand.minText,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _langBtn(String label, String code) {
    final active = s.lang == code;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        onTap: () => setState(() => s.lang = code),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => setState(() => s.lang = code),
          child: Container(
            height: Brand.minTarget,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? Brand.yellow : Brand.night,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: active ? Brand.yellow : Brand.line, width: 2),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  color: active ? Brand.night : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) {
    return Semantics(
      container: true,
      toggled: value,
      label: label,
      onTap: () => onChanged(!value),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: Brand.minTarget),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: value ? Brand.yellow : Brand.night,
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: value ? Brand.yellow : Brand.line, width: 2),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                      color: value ? Brand.night : Colors.white,
                      fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 12),
              // On and off also differ by shape, not only by colour.
              Icon(value ? Icons.check_circle : Icons.circle_outlined,
                  color: value ? Brand.night : Colors.white, size: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _input(
      String label, TextEditingController ctrl, ValueChanged<String> onChanged,
      {TextInputType keyboard = TextInputType.phone,
      String hint = '+1 234 567 8900'}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style:
                const TextStyle(color: Brand.muted, fontSize: Brand.minText)),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          keyboardType: keyboard,
          style: const TextStyle(color: Colors.white),
          onChanged: onChanged,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}
