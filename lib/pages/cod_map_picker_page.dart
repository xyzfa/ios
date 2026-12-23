import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../theme/reloop_theme.dart';

class CodMapPoint {
  const CodMapPoint({
    required this.latitude,
    required this.longitude,
    this.placeName,
  });

  final double latitude;
  final double longitude;
  final String? placeName;
}

class CodMapPickerPage extends StatefulWidget {
  const CodMapPickerPage({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
  });

  final double? initialLatitude;
  final double? initialLongitude;

  @override
  State<CodMapPickerPage> createState() => _CodMapPickerPageState();
}

class _CodMapPickerPageState extends State<CodMapPickerPage> {
  static const LatLng _defaultCenter = LatLng(-6.2, 106.816666);
  static const double _initialZoom = 16;

  late final MapController _mapController;
  final TextEditingController _searchController = TextEditingController();
  final Map<String, List<_CodLocationResult>> _searchCache = {};
  final Map<String, String> _reverseSearchCache = {};
  Future<void> _nominatimQueue = Future<void>.value();
  late LatLng _selectedPoint;
  List<_CodLocationResult> _searchResults = [];
  Timer? _reverseSearchTimer;
  DateTime? _lastNominatimRequestAt;
  bool _searching = false;
  bool _resolvingAddress = false;
  String? _selectedPlaceName;
  String? _searchError;
  bool _gettingLocation = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedPoint =
        widget.initialLatitude != null && widget.initialLongitude != null
        ? LatLng(widget.initialLatitude!, widget.initialLongitude!)
        : _defaultCenter;
    if (widget.initialLatitude == null || widget.initialLongitude == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _centerOnCurrentLocation();
      });
    }
  }

  @override
  void dispose() {
    _reverseSearchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchLocation() async {
    final query = _searchController.text.trim();
    if (query.isEmpty || _searching) return;

    final cacheKey = query.toLowerCase();
    final cachedResults = _searchCache[cacheKey];
    if (cachedResults != null) {
      setState(() {
        _searchResults = cachedResults;
        _searchError = cachedResults.isEmpty
            ? 'Lokasi tidak ditemukan. Coba kata kunci lain.'
            : null;
      });
      return;
    }

    setState(() {
      _searching = true;
      _searchError = null;
      _searchResults = [];
    });
    try {
      // Nominatim permits at most one request per second. Search only runs
      // after the user submits the form, never for each keystroke.
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'limit': '5',
        'countrycodes': 'id',
        'accept-language': 'id',
      });
      final response = await _nominatimRequest(uri);
      if (response.statusCode != 200) {
        throw Exception('Pencarian lokasi gagal (${response.statusCode}).');
      }

      final data = jsonDecode(response.body) as List<dynamic>;
      final results = data
          .whereType<Map<String, dynamic>>()
          .map(_CodLocationResult.fromJson)
          .toList(growable: false);
      _searchCache[cacheKey] = results;
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        if (results.isEmpty) {
          _searchError = 'Lokasi tidak ditemukan. Coba kata kunci lain.';
        }
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _searchError = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _selectSearchResult(_CodLocationResult result) {
    final point = LatLng(result.latitude, result.longitude);
    setState(() {
      _selectedPoint = point;
      _selectedPlaceName = result.name;
      _searchController.text = result.name;
      _searchResults = [];
      _searchError = null;
    });
    _mapController.move(point, _initialZoom);
  }

  Future<http.Response> _nominatimRequest(Uri uri) {
    final result = Completer<http.Response>();
    _nominatimQueue = _nominatimQueue.then((_) async {
      final lastRequestAt = _lastNominatimRequestAt;
      if (lastRequestAt != null) {
        final wait =
            const Duration(seconds: 1) -
            DateTime.now().difference(lastRequestAt);
        if (wait > Duration.zero) await Future<void>.delayed(wait);
      }
      _lastNominatimRequestAt = DateTime.now();
      try {
        final response = await http
            .get(
              uri,
              headers: const {
                'User-Agent': 'ReloopMobile/1.0 (COD location search)',
                'Accept': 'application/json',
              },
            )
            .timeout(const Duration(seconds: 15));
        result.complete(response);
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    });
    return result.future;
  }

  void _scheduleReverseSearch(LatLng point) {
    _reverseSearchTimer?.cancel();
    setState(() {
      _selectedPoint = point;
      _selectedPlaceName = null;
    });
    _reverseSearchTimer = Timer(const Duration(milliseconds: 900), () {
      _resolveAddress(point);
    });
  }

  Future<void> _resolveAddress(LatLng point) async {
    final cacheKey =
        '${point.latitude.toStringAsFixed(4)},${point.longitude.toStringAsFixed(4)}';
    final cachedAddress = _reverseSearchCache[cacheKey];
    if (cachedAddress != null) {
      if (mounted && _selectedPoint == point) {
        setState(() => _selectedPlaceName = cachedAddress);
      }
      return;
    }

    if (mounted) setState(() => _resolvingAddress = true);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'format': 'jsonv2',
        'zoom': '18',
        'accept-language': 'id',
      });
      final response = await _nominatimRequest(uri);
      if (response.statusCode != 200) {
        throw Exception('Alamat titik peta tidak dapat dimuat.');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final address = data['display_name'] as String?;
      if (address == null || address.isEmpty) return;
      _reverseSearchCache[cacheKey] = address;
      if (mounted && _selectedPoint == point) {
        setState(() => _selectedPlaceName = address);
      }
    } catch (_) {
      // Keep the coordinates selectable when reverse geocoding is unavailable.
    } finally {
      if (mounted) setState(() => _resolvingAddress = false);
    }
  }

  void _onMapTap(LatLng point) {
    _mapController.move(point, _initialZoom);
    _scheduleReverseSearch(point);
  }

  Future<void> _centerOnCurrentLocation() async {
    setState(() {
      _gettingLocation = true;
      _locationError = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Aktifkan layanan lokasi perangkat.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi diperlukan untuk menuju posisi saat ini.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() => _selectedPoint = point);
      _mapController.move(point, _initialZoom);
      _scheduleReverseSearch(point);
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _locationError = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _gettingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih titik COD'),
        actions: [
          IconButton(
            tooltip: 'Gunakan lokasi saat ini',
            onPressed: _gettingLocation ? null : _centerOnCurrentLocation,
            icon: _gettingLocation
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchLocation(),
                  decoration: InputDecoration(
                    hintText: 'Cari tempat anda untuk COD',
                    // Menambahkan hintStyle untuk mengecilkan ukuran teks hint
                    hintStyle: const TextStyle(
                      fontSize: 12,
                    ),
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                ),
              ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _searching ? null : _searchLocation,
                    child: _searching
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.search),
                  ),
                ),
              ],
            ),
          ),
          if (_searchError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _searchError!,
                  style: TextStyle(
                    color: _searchError!.startsWith('Lokasi tidak ditemukan')
                        ? Colors.black54
                        : Colors.red,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          if (_searchResults.isNotEmpty)
            SizedBox(
              height: 156,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                itemCount: _searchResults.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final result = _searchResults[index];
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined),
                    title: Text(
                      result.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _selectSearchResult(result),
                  );
                },
              ),
            ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _selectedPoint,
                initialZoom: _initialZoom,
                minZoom: 3,
                maxZoom: 19,
                onTap: (_, point) => _onMapTap(point),
                onPositionChanged: (camera, hasGesture) {
                  if (hasGesture) _scheduleReverseSearch(camera.center);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'reloop_mobile',
                  maxNativeZoom: 19,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedPoint,
                      width: 48,
                      height: 52,
                      child: const Icon(
                        Icons.location_pin,
                        color: Color(0xFFD94343),
                        size: 46,
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Container(
                    margin: const EdgeInsets.all(6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(color: Color(0xFF424B46), fontSize: 9),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_locationError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                _locationError!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Titik terpilih: ${_selectedPoint.latitude.toStringAsFixed(6)}, ${_selectedPoint.longitude.toStringAsFixed(6)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  if (_resolvingAddress)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Mencari nama lokasi…',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: Colors.black54),
                      ),
                    ),
                  if (_selectedPlaceName != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _selectedPlaceName!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(
                      context,
                      CodMapPoint(
                        latitude: _selectedPoint.latitude,
                        longitude: _selectedPoint.longitude,
                        placeName: _selectedPlaceName,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: reloopGreen,
                      foregroundColor: Colors.white,
                      textStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.check),
                    label: const Text(
                      'Gunakan titik ini',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CodLocationResult {
  const _CodLocationResult({
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final double latitude;
  final double longitude;

  factory _CodLocationResult.fromJson(Map<String, dynamic> json) {
    return _CodLocationResult(
      name: json['display_name'] as String? ?? 'Lokasi tanpa nama',
      latitude: double.parse(json['lat'] as String),
      longitude: double.parse(json['lon'] as String),
    );
  }
}
