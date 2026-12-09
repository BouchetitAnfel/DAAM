import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../providers/settings_provider.dart';
import '../utils/traductions.dart';
import 'login_screen.dart' show bleuMedical, turquoise;

// Exercice 07 : choisir une adresse sur une carte OpenStreetMap.
// (flutter_map : pas besoin de clé API, contrairement à Google Maps)
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final mapController = MapController();

  // Position choisie (au début : Constantine)
  LatLng position = const LatLng(36.365, 6.6147);
  bool chargement = false;

  // Bouton "Ma position" : on demande la permission puis le GPS
  Future<void> allerAMaPosition() async {
    final langue = ref.read(langueProvider);
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    final gpsActif = await Geolocator.isLocationServiceEnabled();
    if (!gpsActif ||
        permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr(langue, 'localisationRefusee'))));
      }
      return;
    }

    final gps = await Geolocator.getCurrentPosition();
    setState(() => position = LatLng(gps.latitude, gps.longitude));
    mapController.move(position, 16);
  }

  // Bouton "Valider" : on transforme la position en adresse (texte)
  // avec le service gratuit OpenStreetMap (Nominatim).
  Future<void> valider() async {
    setState(() => chargement = true);
    final langue = ref.read(langueProvider);
    String adresse =
        '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';

    try {
      final url = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json'
          '&lat=${position.latitude}&lon=${position.longitude}'
          '&accept-language=$langue');
      final reponse =
          await http.get(url, headers: {'User-Agent': 'pharma_app'});
      final data = jsonDecode(reponse.body);
      if (data['display_name'] != null) {
        adresse = data['display_name'];
      }
    } catch (e) {
      // Pas d'internet : on garde la latitude / longitude
    }

    if (mounted) Navigator.pop(context, adresse);
  }

  @override
  Widget build(BuildContext context) {
    final langue = ref.watch(langueProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(langue, 'carte')),
        backgroundColor: bleuMedical,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(tr(langue, 'toucheCarte')),
          ),
          // ----- La carte -----
          Expanded(
            child: FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: position,
                initialZoom: 13,
                // Toucher la carte = choisir cette position
                onTap: (tapPosition, point) {
                  setState(() => position = point);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.pharma_app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: position,
                      width: 50,
                      height: 50,
                      child: const Icon(Icons.location_pin,
                          size: 50, color: Colors.red),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // ----- Boutons -----
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: allerAMaPosition,
                    icon: const Icon(Icons.my_location, color: turquoise),
                    label: Text(tr(langue, 'maPosition')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: chargement ? null : valider,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: bleuMedical,
                      foregroundColor: Colors.white,
                    ),
                    child: chargement
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(tr(langue, 'valider')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
