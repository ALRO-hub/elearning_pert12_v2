// ignore_for_file: unused_import, unused_field

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class MapDirectionScreen extends StatefulWidget {
  const MapDirectionScreen({super.key});

  @override
  State<MapDirectionScreen> createState() => _MapDirectionScreenState();
}

class _MapDirectionScreenState extends State<MapDirectionScreen> {
  // --- MANAGEMENT CONTROLLERS ---
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  // --- STATE VARIABLES ---
  LatLng? _currentPosition;
  LatLng? _destinationPosition;
  bool _isLoading = false;
  bool _hasError = false;
  String _errorMessage = '';
  String _destinationName = '';
  List<LatLng> _routePoints = [];
  double _routeDistance = 0.0; // Satuan Meter
  double _routeDuration = 0.0; // Satuan Detik
  bool _isMapReady = false;
  List<dynamic> _searchResults = [];

  // Jakarta Pusat sebagai titik tengah default jika GPS belum aktif
  final LatLng _defaultCenter = const LatLng(-6.2088, 106.8456);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getCurrentLocation();
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // --- KOORDINAT VALIDATION & SANITIZATION HELPER ---
  bool _isValidLatlng(LatLng? point) {
    if (point == null) return false;
    return point.latitude.isFinite && 
           point.longitude.isFinite &&
           point.latitude >= -90 && 
           point.latitude <= 90 &&
           point.longitude >= -180 && 
           point.longitude <= 180;
  }

  LatLng? _sanitizeLatlng(double lat, double lng) {
    if (lat.isNaN || lng.isNaN) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return LatLng(lat, lng);
  }

  // --- GEOLOCATOR LOKASI & MANAGING PERMISSIONS ---
  Future<bool> _handleLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showSnackBar('Layanan lokasi (GPS) Anda dinonaktifkan. Silakan aktifkan sistem GPS perangkat.');
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showSnackBar('Akses izin lokasi ditolak oleh pengguna.');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showSnackBar('Izin lokasi ditolak secara permanen. Silakan ubah izin melalui pengaturan aplikasi.');
      return false;
    }

    return true;
  }

  Future<void> _getCurrentLocation() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final hasPermission = await _handleLocationPermission();
      if (!hasPermission) {
        setState(() { _isLoading = false; });
        return;
      }

      // PERBAIKAN: Menggunakan locationSettings agar tidak deprecated
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      final currentPos = _sanitizeLatlng(position.latitude, position.longitude);
      if (currentPos != null) {
        setState(() {
          _currentPosition = currentPos;
          _isLoading = false;
        });
        if (_isMapReady) {
          _mapController.move(currentPos, 15.0);
        }
      } else {
        throw Exception('Koordinat GPS perangkat saat ini tidak valid.');
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Gagal melacak lokasi: ${e.toString()}';
        _isLoading = false;
      });
      _showSnackBar(_errorMessage);
    }
  }

  // --- OSRM API ROUTING LOGIC ---
  Future<void> _getRoute() async {
    if (_currentPosition == null || _destinationPosition == null) return;

    setState(() { _isLoading = true; });

    final start = '${_currentPosition!.longitude},${_currentPosition!.latitude}';
    final end = '${_destinationPosition!.longitude},${_destinationPosition!.latitude}';
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/$start;$end?overview=full&geometries=geojson&steps=false&alternatives=false'
    );

    try {
      final response = await http.get(url, headers: {
        'User-Agent': 'FlutterMapApp/1.0 (Contact: development@project.com)'
      }).timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry'];
          final coordinates = geometry['coordinates'] as List;

          setState(() {
            _routePoints = coordinates.map((coord) => LatLng(coord[1], coord[0])).toList();
            _routeDistance = (route['distance'] as num).toDouble();
            _routeDuration = (route['duration'] as num).toDouble();
            _isLoading = false;
          });

          _zoomToRoute();
        } else {
          throw Exception('Tidak ada rute berkendara yang tersedia untuk titik tersebut.');
        }
      } else {
        throw Exception('Server routing mengembalikan respons status: ${response.statusCode}');
      }
    } catch (e) {
      setState(() { _isLoading = false; });
      _showSnackBar('Gagal mendapatkan rute navigasi: ${e.toString()}');
    }
  }

  // --- AUTOMATIC ZOOM TO FIT TOTAL BOUNDS ---
  void _zoomToRoute() {
    if (_routePoints.isEmpty || !_isMapReady) return;

    double minLat = _routePoints.first.latitude;
    double maxLat = _routePoints.first.latitude;
    double minLng = _routePoints.first.longitude;
    double maxLng = _routePoints.first.longitude;

    for (var point in _routePoints) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    // PERBAIKAN: Mengubah BoxBounds menjadi LatLngBounds
    final bounds = LatLngBounds(
      LatLng(minLat, minLng),
      LatLng(maxLat, maxLng),
    );

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.symmetric(horizontal: 60.0, vertical: 100.0),
      ),
    );
  }

  // --- NOMINATIM OSM API PLACE SEARCH LOGIC ---
  Future<void> _searchPlace(String query) async {
    if (query.trim().isEmpty) return;

    setState(() { _isLoading = true; });

    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=5&addressdetails=1'
    );

    try {
      final response = await http.get(url, headers: {
        'User-Agent': 'FlutterMapApp/1.0 (Contact: development@project.com)',
        'Accept-Language': 'id,en'
      }).timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final List<dynamic> results = jsonDecode(response.body);
        setState(() {
          _searchResults = results;
          _isLoading = false;
        });

        if (results.isNotEmpty) {
          _showSearchResultsDialog(results);
        } else {
          _showSnackBar('Alamat atau nama lokasi tidak dapat ditemukan.');
        }
      } else {
        throw Exception('Respons server pencarian bermasalah.');
      }
    } catch (e) {
      setState(() { _isLoading = false; });
      _showSnackBar('Kesalahan sistem pencarian: ${e.toString()}');
    }
  }

  // --- CUSTOM DIALOG WINDOW FOR SEARCH RESULTS ---
  void _showSearchResultsDialog(List<dynamic> results) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Hasil Pencarian Alamat', 
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: results.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = results[index];
                final displayName = item['display_name'] ?? 'Lokasi Tanpa Keterangan';
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  leading: CircleAvatar(
                    // PERBAIKAN: Mengganti Colors.tealHorizontal dengan Colors.teal.shade100
                    backgroundColor: Colors.teal.shade100,
                    child: const Icon(Icons.location_on, color: Colors.teal),
                  ),
                  title: Text(
                    displayName, 
                    maxLines: 2, 
                    overflow: TextOverflow.ellipsis, 
                    style: const TextStyle(fontSize: 13, height: 1.3)
                  ),
                  onTap: () {
                    final lat = double.tryParse(item['lat'].toString());
                    final lon = double.tryParse(item['lon'].toString());

                    if (lat != null && lon != null) {
                      final targetLatLng = _sanitizeLatlng(lat, lon);
                      if (targetLatLng != null) {
                        setState(() {
                          _destinationPosition = targetLatLng;
                          _destinationName = displayName;
                        });
                        Navigator.pop(context);
                        _getRoute();
                      }
                    }
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            )
          ],
        );
      },
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message), 
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // --- CORE CUSTOM COMPONENT BUILDERS ---
  Widget _buildMarkerIcon(IconData icon, Color color) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.location_on, color: color, size: 45),
        Positioned(
          top: 8,
          child: Icon(icon, color: Colors.white, size: 16),
        )
      ],
    );
  }

  Widget _buildInfoItem(IconData icon, String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.teal, size: 26),
        const SizedBox(height: 6),
        Text(
          value, 
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)
        ),
        const SizedBox(height: 2),
        Text(
          label, 
          style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w500)
        ),
      ],
    );
  }

  Widget _buildInfoCard() {
    final kmDistance = (_routeDistance / 1000).toStringAsFixed(2);
    final minutesDuration = (_routeDuration / 60).toStringAsFixed(0);

    return Card(
      elevation: 8,
      shadowColor: Colors.black38,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_destinationName.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(Icons.explore, color: Colors.teal, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _destinationName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.teal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Divider(height: 20, thickness: 1),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(child: _buildInfoItem(Icons.directions_car, '$kmDistance Km', 'Jarak Rute')),
                Container(width: 1, height: 35, color: Colors.grey.shade300),
                Expanded(child: _buildInfoItem(Icons.schedule, '$minutesDuration Mnt', 'Waktu Tempuh')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.grey),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) => _searchPlace(value),
              decoration: const InputDecoration(
                hintText: 'Cari alamat atau nama tempat tujuan...',
                hintStyle: TextStyle(fontSize: 14, color: Colors.grey),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear, color: Colors.grey, size: 20),
              onPressed: () {
                setState(() {
                  _searchController.clear();
                });
              },
            ),
          IconButton(
            icon: const Icon(Icons.send, color: Colors.teal, size: 20),
            onPressed: () => _searchPlace(_searchController.text),
          ),
        ],
      ),
    );
  }

  // --- MAIN ROOT SCREEN LAYOUT GRAPH ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Aplikasi Peta Rute Navigasi', 
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)
        ),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 3,
        actions: [
          IconButton(
            icon: const Icon(Icons.layers_clear),
            tooltip: 'Bersihkan Rute',
            onPressed: () {
              setState(() {
                _routePoints.clear();
                _destinationPosition = null;
                _destinationName = '';
                _searchController.clear();
              });
              _showSnackBar('Rute peta berhasil dibersihkan.');
            },
          )
        ],
      ),
      body: Stack(
        children: [
          // OpenStreetMap Tile Canvas Layout Engine
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPosition ?? _defaultCenter,
              initialZoom: 14.0,
              maxZoom: 18.0,
              minZoom: 3.0,
              onTap: (tapPosition, point) {
                if (_isMapReady && _isValidLatlng(point)) {
                  setState(() {
                    _destinationPosition = point;
                    _destinationName = 'Titik Koordinat Pilihan Manual';
                  });
                  _getRoute();
                }
              },
              onMapReady: () {
                setState(() { _isMapReady = true; });
                if (_currentPosition != null) {
                  _mapController.move(_currentPosition!, 15.0);
                }
              },
            ),
            children: [
              // Tile Rendering Layer
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.mapapp',
              ),
              // Polyline Custom Vector Route Drawing Layer
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _routePoints,
                    color: Colors.teal.shade700,
                    strokeWidth: 6.0,
                    // PERBAIKAN: Menghapus isFilled karena tidak ada di Polyline
                  ),
                ],
              ),
              // Geolocation Point Custom Marker Layer
              MarkerLayer(
                markers: [
                  if (_currentPosition != null)
                    Marker(
                      point: _currentPosition!,
                      width: 50,
                      height: 50,
                      child: _buildMarkerIcon(Icons.person, Colors.blue),
                    ),
                  if (_destinationPosition != null)
                    Marker(
                      point: _destinationPosition!,
                      width: 50,
                      height: 50,
                      child: _buildMarkerIcon(Icons.flag, Colors.red),
                    ),
                ],
              ),
            ],
          ),

          // Search Bar Overlay Widget Layer
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: _buildSearchBar(),
          ),

          // Informational Journey Summary HUD Overlay Layer
          if (_routePoints.isNotEmpty)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: _buildInfoCard(),
            ),

          // System Processing Linear Loading Spinner Box
          if (_isLoading)
            Container(
              color: Colors.black26,
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.teal),
                  strokeWidth: 5.0,
                ),
              ),
            ),
        ],
      ),
      // Action Floating Button to Re-center Current GPS Device Location
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: _routePoints.isNotEmpty ? 130.0 : 0.0),
        child: FloatingActionButton(
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          elevation: 6,
          shape: const CircleBorder(),
          onPressed: _getCurrentLocation,
          child: const Icon(Icons.my_location),
        ),
      ),
    );
  }
}