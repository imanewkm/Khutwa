import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../constants/labels.dart';
import '../controller/app_controller.dart';
import '../models/alert.dart';
import '../theme.dart';

/// Family dashboard — OpenStreetMap with last known position + alert log.
class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final hasFix = c.gps.hasFix;
        final center = LatLng(c.gps.lat ?? 33.57, c.gps.lng ?? -7.59);
        return Scaffold(
          backgroundColor: Brand.night,
          appBar: AppBar(
            title: Text(pick(lblFamilyTracking, c.curLang)),
          ),
          body: ListView(
            children: [
              SizedBox(
                height: 280,
                child: FlutterMap(
                  options: MapOptions(initialCenter: center, initialZoom: 14),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.khutwa.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: center,
                          width: 44,
                          height: 44,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Brand.yellow,
                              border: Border.all(color: Brand.night, width: 3),
                            ),
                            child: const Icon(Icons.person,
                                color: Brand.night, size: 24),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _liveStatus(c, hasFix),
              ..._alertList(c.alerts.alerts, c.curLang),
            ],
          ),
        );
      },
    );
  }

  Widget _liveStatus(AppController c, bool hasFix) {
    final lang = c.curLang;
    final age = c.gps.lastUpdate == null
        ? '—'
        : '${DateTime.now().difference(c.gps.lastUpdate!).inSeconds}s';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: Brand.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(hasFix ? Icons.gps_fixed : Icons.gps_not_fixed,
                  color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(
                hasFix ? pick(lblOnline, lang) : pick(lblWaitingGps, lang),
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              )),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasFix
                ? 'Lat: ${c.gps.lat!.toStringAsFixed(5)}   Lng: ${c.gps.lng!.toStringAsFixed(5)}'
                : pick(lblNoLocationYet, lang),
            style:
                const TextStyle(color: Colors.white, fontSize: Brand.minText),
          ),
          Text('${pick(lblLastUpdate, lang)}: $age',
              style:
                  const TextStyle(color: Brand.muted, fontSize: Brand.minText)),
        ],
      ),
    );
  }

  List<Widget> _alertList(List<KhutwaAlert> alerts, String lang) {
    if (alerts.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(pick(lblNoAlertsYet, lang),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Brand.muted)),
        ),
      ];
    }
    return [
      const SizedBox(height: 16),
      for (final a in alerts.take(20)) _alertCard(a),
    ];
  }

  Widget _alertCard(KhutwaAlert a) {
    final loc = (a.lat != null && a.lng != null)
        ? '${a.lat!.toStringAsFixed(5)}, ${a.lng!.toStringAsFixed(5)}'
        : '';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Brand.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.message,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(_fmtTime(a.timestamp),
              style:
                  const TextStyle(color: Brand.muted, fontSize: Brand.minText)),
          if (loc.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(loc,
                  style: const TextStyle(
                      color: Brand.muted, fontSize: Brand.minText)),
            ),
        ],
      ),
    );
  }

  String _fmtTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }
}
