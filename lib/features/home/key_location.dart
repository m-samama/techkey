// find_locksmith_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class FindLocksmithScreen extends StatefulWidget {
  const FindLocksmithScreen({Key? key}) : super(key: key);

  @override
  _FindLocksmithScreenState createState() => _FindLocksmithScreenState();
}

class _FindLocksmithScreenState extends State<FindLocksmithScreen> {
  final Completer<GoogleMapController> _mapController = Completer();

  LatLng? _current;
  bool _loadingLocation = true;
  String? _selectedArea;
  int? _selectedLocksmithIndex;
  String _statusFilter = 'All'; // All / Open / Closed

  // 🔹 Locksmith Data (New York City)
  final List<Map<String, dynamic>> _allLocksmiths = [
    // 🏙️ Manhattan
    {
      'name': 'Manhattan Lock & Key',
      'lat': 40.758896,
      'lng': -73.985130,
      'distanceText': '',
      'status': 'Open',
      'address': '123 7th Ave, Manhattan, NY 10019',
      'phone': '+1 212-555-1122',
      'area': 'Manhattan',
    },
    {
      'name': 'Central Park Locksmith',
      'lat': 40.782865,
      'lng': -73.965355,
      'distanceText': '',
      'status': 'Closed',
      'address': '85 Central Park West, Manhattan, NY 10023',
      'phone': '+1 212-555-3344',
      'area': 'Manhattan',
    },

    // 🏙️ Brooklyn
    {
      'name': 'Brooklyn Key Masters',
      'lat': 40.678178,
      'lng': -73.944158,
      'distanceText': '',
      'status': 'Open',
      'address': '241 Atlantic Ave, Brooklyn, NY 11201',
      'phone': '+1 718-555-2211',
      'area': 'Brooklyn',
    },
    {
      'name': 'Fast & Safe Locksmith',
      'lat': 40.6925,
      'lng': -73.9903,
      'distanceText': '',
      'status': 'Closed',
      'address': 'Downtown Brooklyn, NY 11201',
      'phone': '+1 718-555-8765',
      'area': 'Brooklyn',
    },

    // 🏙️ Queens
    {
      'name': 'Queens Secure Keys',
      'lat': 40.7282,
      'lng': -73.7949,
      'distanceText': '',
      'status': 'Open',
      'address': '89-12 Queens Blvd, Elmhurst, NY 11373',
      'phone': '+1 347-555-9988',
      'area': 'Queens',
    },
    {
      'name': 'Astoria Lock Center',
      'lat': 40.7644,
      'lng': -73.9235,
      'distanceText': '',
      'status': 'Closed',
      'address': '31-20 Broadway, Astoria, NY 11106',
      'phone': '+1 347-555-7733',
      'area': 'Queens',
    },

    // 🏙️ Bronx
    {
      'name': 'Bronx Lockworks',
      'lat': 40.8448,
      'lng': -73.8648,
      'distanceText': '',
      'status': 'Open',
      'address': '125 Grand Concourse, Bronx, NY 10451',
      'phone': '+1 718-555-6677',
      'area': 'Bronx',
    },
    {
      'name': '24/7 Bronx Locksmith',
      'lat': 40.8500,
      'lng': -73.8662,
      'distanceText': '',
      'status': 'Closed',
      'address': 'East Tremont Ave, Bronx, NY 10457',
      'phone': '+1 718-555-2244',
      'area': 'Bronx',
    },

    // 🏙️ Staten Island
    {
      'name': 'Island Lock & Key',
      'lat': 40.5795,
      'lng': -74.1502,
      'distanceText': '',
      'status': 'Open',
      'address': '210 Richmond Ave, Staten Island, NY 10314',
      'phone': '+1 718-555-8899',
      'area': 'Staten Island',
    },
    {
      'name': 'Victory Locksmith',
      'lat': 40.6121,
      'lng': -74.1231,
      'distanceText': '',
      'status': 'Closed',
      'address': '65 Victory Blvd, Staten Island, NY 10301',
      'phone': '+1 718-555-4411',
      'area': 'Staten Island',
    },
  ];

  // 🔹 Areas Dropdown List (NYC Boroughs)
  final List<String> _areas = [
    'All',
    'Manhattan',
    'Brooklyn',
    'Queens',
    'Bronx',
    'Staten Island',
  ];

  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  Future<void> _determinePosition() async {
    try {
      setState(() => _loadingLocation = true);
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location services are disabled.')),
        );
        setState(() => _loadingLocation = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location permission denied. Please enable it in settings.',
            ),
          ),
        );
        setState(() => _loadingLocation = false);
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _current = LatLng(pos.latitude, pos.longitude);
      // compute distances & initial markers
      _updateDistances();
      _buildMarkers();

      // move camera after first frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_mapController.isCompleted) {
          _moveCamera(_current!, zoom: 12.5);
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not get location: $e')));
    } finally {
      setState(() => _loadingLocation = false);
    }
  }

  void _updateDistances() {
    if (_current == null) return;
    for (var lm in _allLocksmiths) {
      final double dMeters = Geolocator.distanceBetween(
        _current!.latitude,
        _current!.longitude,
        lm['lat'],
        lm['lng'],
      );
      final double dMiles = dMeters / 1609.344;
      lm['distanceMeters'] = dMeters;
      lm['distanceMiles'] = dMiles;
      lm['distanceText'] =
          dMiles < 1
              ? '${(dMeters).round()} m'
              : '${dMiles.toStringAsFixed(1)} mi';
    }
  }

  void _buildMarkers() {
    final filtered = _filteredLocksmiths();
    final Set<Marker> markers = {};
    for (int i = 0; i < filtered.length; i++) {
      final lm = filtered[i];
      final idx = _allLocksmiths.indexOf(lm); // original index
      final bool selected = idx == _selectedLocksmithIndex;
      final hue =
          selected
              ? BitmapDescriptor.hueGreen
              : (lm['status'] == 'Open'
                  ? BitmapDescriptor.hueRed
                  : BitmapDescriptor.hueOrange);
      markers.add(
        Marker(
          markerId: MarkerId('locksmith_$idx'),
          position: LatLng(lm['lat'], lm['lng']),
          infoWindow: InfoWindow(title: lm['name'], snippet: lm['address']),
          icon: BitmapDescriptor.defaultMarkerWithHue(hue),
          onTap: () {
            setState(() {
              _selectedLocksmithIndex = idx;
              _buildMarkers(); // rebuild to highlight
            });
            _showLocksmithOnMap(idx);
          },
        ),
      );
    }

    // add current location marker (blue)
    if (_current != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('me'),
          position: _current!,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: const InfoWindow(title: 'You are here'),
        ),
      );
    }

    setState(() {
      _markers = markers;
    });
  }

  List<Map<String, dynamic>> _filteredLocksmiths() {
    Iterable<Map<String, dynamic>> filtered = _allLocksmiths;
    if (_selectedArea != null && _selectedArea != 'All') {
      filtered = filtered.where(
        (lm) => (lm['area'] ?? '').toString() == _selectedArea,
      );
    }
    if (_statusFilter == 'Open') {
      filtered = filtered.where((lm) => (lm['status'] ?? '') == 'Open');
    } else if (_statusFilter == 'Closed') {
      filtered = filtered.where((lm) => (lm['status'] ?? '') == 'Closed');
    }
    return filtered.toList();
  }

  Future<void> _moveCamera(LatLng target, {double zoom = 14}) async {
    final ctrl = await _mapController.future;
    await ctrl.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: target, zoom: zoom),
      ),
    );
  }

  void _showLocksmithOnMap(int idx) {
    final lm = _allLocksmiths[idx];
    _moveCamera(LatLng(lm['lat'], lm['lng']), zoom: 15);
    _buildMarkers();
  }

  Future<void> _openDirections(int idx) async {
    if (_current == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Current location not available')),
      );
      return;
    }
    final lm = _allLocksmiths[idx];
    final origin = '${_current!.latitude},${_current!.longitude}';
    final destination = '${lm['lat']},${lm['lng']}';
    final url =
        'https://www.google.com/maps/dir/?api=1&origin=$origin&destination=$destination&travelmode=driving';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open maps')));
    }
  }

  Future<void> _callLocksmith(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open phone dialer')),
      );
    }
  }

  Future<void> _whatsappLocksmith(String phone) async {
    if (_current == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Location unknown')));
      return;
    }
    final locationUrl =
        'https://www.google.com/maps/search/?api=1&query=${_current!.latitude},${_current!.longitude}';
    final text = Uri.encodeComponent(
      'Hi, I need a locksmith. My location: $locationUrl',
    );
    final phoneClean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final url = 'https://wa.me/$phoneClean?text=$text';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open WhatsApp')));
    }
  }

  // Helper: build bottom info card for selected locksmith
  Widget _buildInfoCard() {
    if (_selectedLocksmithIndex == null) {
      return const SizedBox.shrink();
    }
    final lm = _allLocksmiths[_selectedLocksmithIndex!];
    final distanceText = lm['distanceText'] ?? '';
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300),
      left: 12,
      right: 12,
      bottom: 12,
      height: 200,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // header row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock, size: 36, color: Colors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lm['name'] ?? '',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lm['address'] ?? '',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 14,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              distanceText,
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    lm['status'] == 'Open'
                                        ? Colors.green.shade50
                                        : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      lm['status'] == 'Open'
                                          ? Colors.green.shade200
                                          : Colors.grey.shade300,
                                ),
                              ),
                              child: Text(
                                lm['status'] ?? '',
                                style: TextStyle(
                                  color:
                                      lm['status'] == 'Open'
                                          ? Colors.green.shade800
                                          : Colors.grey.shade700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _callLocksmith(lm['phone']),
                      icon: const Icon(Icons.call, color: Colors.blue),
                      label: const Text('Call'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _whatsappLocksmith(lm['phone']),
                      icon: const Icon(Icons.chat, color: Colors.green),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed:
                          () => _openDirections(_selectedLocksmithIndex!),
                      icon: const Icon(Icons.directions, color: Colors.white),
                      label: const Text('Get Directions'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // When user selects from dropdown list of locksmiths.
  void _onLocksmithSelectedByName(String? name) {
    if (name == null) return;
    final idx = _allLocksmiths.indexWhere((lm) => lm['name'] == name);
    if (idx >= 0) {
      setState(() {
        _selectedLocksmithIndex = idx;
        _buildMarkers();
      });
      _showLocksmithOnMap(idx);
    }
  }

  // When area changes, recompute markers
  void _onAreaChanged(String? area) {
    setState(() {
      _selectedArea = area;
      _selectedLocksmithIndex = null;
      _updateDistances(); // optional
      _buildMarkers();
    });
    // (camera optionally move to first locksmith of area)
    final filtered = _filteredLocksmiths();
    if (filtered.isNotEmpty) {
      final first = filtered.first;
      _moveCamera(LatLng(first['lat'], first['lng']), zoom: 12.5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredLocksmiths();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_sharp,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text(
          'Find Locksmith',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.blue,
      ),

      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedArea ?? 'All',
                            isExpanded: true,
                            items:
                                _areas.map((a) {
                                  return DropdownMenuItem(
                                    value: a,
                                    child: Text(a),
                                  );
                                }).toList(),
                            onChanged: (v) => _onAreaChanged(v),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _statusFilter,
                          items:
                              ['All', 'Open', 'Closed']
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) {
                            setState(() {
                              _statusFilter = v ?? 'All';
                              _selectedLocksmithIndex = null;
                              _buildMarkers();
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Map
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.48,
                child:
                    _loadingLocation
                        ? const Center(child: CircularProgressIndicator())
                        : GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: _current ?? const LatLng(31.5204, 74.3587),
                            zoom: 12.0,
                          ),
                          markers: _markers,
                          myLocationEnabled: true,
                          myLocationButtonEnabled: true,
                          onMapCreated: (controller) {
                            if (!_mapController.isCompleted) {
                              _mapController.complete(controller);
                            }
                            if (_current != null) {
                              controller.animateCamera(
                                CameraUpdate.newLatLngZoom(_current!, 12.0),
                              );
                            }
                          },
                        ),
              ),

              // locksmith dropdown and small summary
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nearby Locksmiths (${filtered.length})',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),

                    // Dropdown to pick locksmith
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value:
                              _selectedLocksmithIndex != null
                                  ? _allLocksmiths[_selectedLocksmithIndex!]['name']
                                  : null,
                          isExpanded: true,
                          hint: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12.0),
                            child: Text('Select a locksmith'),
                          ),
                          items:
                              filtered.map((lm) {
                                return DropdownMenuItem<String>(
                                  value: lm['name'],
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12.0,
                                    ),
                                    child: Text(
                                      '${lm['name']} • ${lm['distanceText'] ?? ''}',
                                    ),
                                  ),
                                );
                              }).toList(),
                          onChanged: (val) => _onLocksmithSelectedByName(val),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Placeholder / details area
                    if (_selectedLocksmithIndex == null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: const [
                            Icon(
                              Icons.location_on_outlined,
                              size: 36,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Select a locksmith from the dropdown above or tap a marker on the map',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),

          // info card overlay
          if (_selectedLocksmithIndex != null) _buildInfoCard(),
        ],
      ),
    );
  }
}






// import 'package:flutter/material.dart';

// class FindLocksmithScreen extends StatefulWidget {
//   @override
//   _FindLocksmithScreenState createState() => _FindLocksmithScreenState();
// }

// class _FindLocksmithScreenState extends State<FindLocksmithScreen> {
//   String? _selectedArea;
//   String? _selectedLocksmith;
//   bool _showLocksmithDetails = false;

//   final List<Map<String, dynamic>> _areas = [
//     {
//       'name': 'Salkham',
//       'subAreas': [
//         'Kala Shah',
//         'Kaku',
//         'Kikhaura',
//         'Kahara',
//         'Mahdara',
//         'Jal',
//         'Liabore',
//         'Lahore',
//         'Lahore',
//         'Kahna',
//         'Lahya',
//         'Lahya',
//         'Lahya',
//       ],
//     },
//     {
//       'name': 'Kaku',
//       'subAreas': ['کاال شاه', 'کاوک'],
//     },
//     {
//       'name': 'Ferozewala',
//       'subAreas': ['فیروزوال'],
//     },
//     {
//       'name': 'Rachna Town',
//       'subAreas': ['IMAMIA COLONY'],
//     },
//     {
//       'name': 'Shahdara',
//       'subAreas': ['شایدرو'],
//     },
//     {
//       'name': 'Batti Chowk Park',
//       'subAreas': ['نویس کوک پارک'],
//     },
//   ];

//   final List<Map<String, dynamic>> _locksmiths = [
//     {
//       'name': 'Azem Lock Master',
//       'distance': '5.1 miles',
//       'status': 'Open',
//       'address': 'Sharapur Road, Jinnah Garden, Lahore, 54950, Pakistan',
//       'phone': '0307 4600818',
//     },
//     // Add more locksmiths here as needed
//   ];

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         title: Text(
//           'Find Locksmith',
//           style: TextStyle(
//             fontSize: 18,
//             fontWeight: FontWeight.bold,
//             color: Colors.black,
//           ),
//         ),
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,
//         iconTheme: IconThemeData(color: Colors.black),
//       ),
//       body: Column(
//         children: [
//           // Dropdown Section
//           Padding(
//             padding: const EdgeInsets.all(16.0),
//             child: Container(
//               decoration: BoxDecoration(
//                 border: Border.all(color: Colors.grey.shade300),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: DropdownButtonHideUnderline(
//                 child: DropdownButton<String>(
//                   value: _selectedArea,
//                   isExpanded: true,
//                   hint: Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 16.0),
//                     child: Text('Select Area'),
//                   ),
//                   items: _areas.map((area) {
//                     return DropdownMenuItem<String>(
//                       value: area['name'],
//                       child: Padding(
//                         padding: const EdgeInsets.symmetric(horizontal: 16.0),
//                         child: Text(area['name']),
//                       ),
//                     );
//                   }).toList(),
//                   onChanged: (value) {
//                     setState(() {
//                       _selectedArea = value;
//                       _selectedLocksmith = null;
//                       _showLocksmithDetails = false;
//                     });
//                   },
//                 ),
//               ),
//             ),
//           ),

//           // Area List
//           if (_selectedArea != null) _buildAreaList(),

//           // Nearby Locksmiths Section
//           Expanded(child: _buildLocksmithsSection()),
//         ],
//       ),
//     );
//   }

//   Widget _buildAreaList() {
//     final selectedAreaData = _areas.firstWhere(
//       (area) => area['name'] == _selectedArea,
//       orElse: () => {'subAreas': []},
//     );

//     final subAreas = selectedAreaData['subAreas'] as List<String>;

//     return Container(
//       margin: EdgeInsets.symmetric(horizontal: 16),
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.grey.shade300),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Padding(
//             padding: const EdgeInsets.all(12.0),
//             child: Text(
//               _selectedArea!,
//               style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
//             ),
//           ),
//           ...subAreas.map(
//             (subArea) => Column(
//               children: [
//                 Divider(height: 1, color: Colors.grey.shade300),
//                 ListTile(
//                   title: Text(subArea),
//                   onTap: () {
//                     setState(() {
//                       _selectedLocksmith = _locksmiths.isNotEmpty
//                           ? _locksmiths[0]['name']
//                           : null;
//                       _showLocksmithDetails = true;
//                     });
//                   },
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildLocksmithsSection() {
//     return Container(
//       margin: EdgeInsets.all(16),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'Nearby Locksmiths (8)',
//             style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//           ),
//           SizedBox(height: 16),

//           if (!_showLocksmithDetails) _buildLocksmithDropdown(),

//           if (_showLocksmithDetails && _selectedLocksmith != null)
//             _buildLocksmithDetails(),

//           if (!_showLocksmithDetails && _selectedLocksmith == null)
//             _buildPlaceholderMessage(),
//         ],
//       ),
//     );
//   }

//   Widget _buildLocksmithDropdown() {
//     return Container(
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.grey.shade300),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: DropdownButtonHideUnderline(
//         child: DropdownButton<String>(
//           value: _selectedLocksmith,
//           isExpanded: true,
//           hint: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 16.0),
//             child: Text('Select a locksmith'),
//           ),
//           items: _locksmiths.map((locksmith) {
//             return DropdownMenuItem<String>(
//               value: locksmith['name'],
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16.0),
//                 child: Text(locksmith['name']),
//               ),
//             );
//           }).toList(),
//           onChanged: (value) {
//             setState(() {
//               _selectedLocksmith = value;
//               _showLocksmithDetails = true;
//             });
//           },
//         ),
//       ),
//     );
//   }

//   Widget _buildLocksmithDetails() {
//     final locksmith = _locksmiths.firstWhere(
//       (l) => l['name'] == _selectedLocksmith,
//       orElse: () => {},
//     );

//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.grey.shade300),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Locksmith name and status
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 locksmith['name'] ?? '',
//                 style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//               ),
//               Container(
//                 padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Colors.green.shade50,
//                   borderRadius: BorderRadius.circular(4),
//                   border: Border.all(color: Colors.green.shade200),
//                 ),
//                 child: Text(
//                   locksmith['status'] ?? '',
//                   style: TextStyle(color: Colors.green.shade800, fontSize: 12),
//                 ),
//               ),
//             ],
//           ),
//           SizedBox(height: 8),

//           // Distance
//           Text(
//             '${locksmith['distance']} • ${locksmith['status']}',
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//           SizedBox(height: 16),

//           // Locksmith details header
//           Text(
//             locksmith['name'] ?? '',
//             style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//           ),
//           SizedBox(height: 8),

//           // Address
//           Text(
//             locksmith['address'] ?? '',
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//           SizedBox(height: 4),

//           // Distance away
//           Text(
//             '${locksmith['distance']} away',
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//           SizedBox(height: 4),

//           // Phone number
//           Text(
//             locksmith['phone'] ?? '',
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//           SizedBox(height: 16),

//           // Get Directions Button
//           Container(
//             width: double.infinity,
//             decoration: BoxDecoration(
//               border: Border.all(color: Colors.blue.shade300),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: Material(
//               color: Colors.blue.shade50,
//               borderRadius: BorderRadius.circular(8),
//               child: InkWell(
//                 onTap: () {
//                   // Handle get directions
//                 },
//                 borderRadius: BorderRadius.circular(8),
//                 child: Container(
//                   padding: EdgeInsets.symmetric(vertical: 12),
//                   child: Center(
//                     child: Text(
//                       'Get Directions',
//                       style: TextStyle(
//                         color: Colors.blue,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildPlaceholderMessage() {
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(40),
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.grey.shade300),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(
//             Icons.location_on_outlined,
//             size: 48,
//             color: Colors.grey.shade400,
//           ),
//           SizedBox(height: 16),
//           Text(
//             'Select a locksmith from the dropdown above or tap a marker on the map',
//             textAlign: TextAlign.center,
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//         ],
//       ),
//     );
//   }
// }







// ===================================

// class FindLocksmithScreen extends StatefulWidget {
//   @override
//   _FindLocksmithScreenState createState() => _FindLocksmithScreenState();
// }

// class _FindLocksmithScreenState extends State<FindLocksmithScreen> {
//   String? _selectedArea;
//   String? _selectedLocksmith;
//   bool _showLocksmithDetails = false;
//   GoogleMapController? _mapController;
//   Position? _currentPosition;
//   Set<Marker> _markers = {};

//   final List<Map<String, dynamic>> _areas = [
//     {
//       'name': 'Salkham',
//       'subAreas': [
//         'Kala Shah',
//         'Kaku',
//         'Kikhaura',
//         'Kahara',
//         'Mahdara',
//         'Jal',
//         'Liabore',
//         'Lahore',
//         'Lahore',
//         'Kahna',
//         'Lahya',
//         'Lahya',
//         'Lahya',
//       ],
//     },
//     {
//       'name': 'Kaku',
//       'subAreas': ['کاال شاه', 'کاوک'],
//     },
//     {
//       'name': 'Ferozewala',
//       'subAreas': ['فیروزوال'],
//     },
//     {
//       'name': 'Rachna Town',
//       'subAreas': ['IMAMIA COLONY'],
//     },
//     {
//       'name': 'Shahdara',
//       'subAreas': ['شایدرو'],
//     },
//     {
//       'name': 'Batti Chowk Park',
//       'subAreas': ['نویس کوک پارک'],
//     },
//   ];

//   final List<Map<String, dynamic>> _locksmiths = [
//     {
//       'name': 'Azem Lock Master',
//       'distance': '5.1 miles',
//       'status': 'Open',
//       'address': 'Sharapur Road, Jinnah Garden, Lahore, 54950, Pakistan',
//       'phone': '0307 4600818',
//       'lat': 31.5204,
//       'lng': 74.3587,
//     },
//     {
//       'name': 'City Lock Services',
//       'distance': '2.3 miles',
//       'status': 'Open',
//       'address': 'Main Boulevard, Gulberg, Lahore',
//       'phone': '0300 1234567',
//       'lat': 31.5200,
//       'lng': 74.3400,
//     },
//     {
//       'name': 'Quick Lock Repair',
//       'distance': '3.7 miles',
//       'status': 'Closed',
//       'address': 'Model Town, Lahore',
//       'phone': '0321 7654321',
//       'lat': 31.5300,
//       'lng': 74.3500,
//     },
//   ];

//   @override
//   void initState() {
//     super.initState();
//     _getCurrentLocation();
//     _addMarkers();
//   }

//   void _getCurrentLocation() async {
//     bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) {
//       return;
//     }

//     LocationPermission permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//       if (permission == LocationPermission.denied) {
//         return;
//       }
//     }

//     if (permission == LocationPermission.deniedForever) {
//       return;
//     }

//     Position position = await Geolocator.getCurrentPosition(
//       desiredAccuracy: LocationAccuracy.high,
//     );

//     setState(() {
//       _currentPosition = position;
//     });

//     if (_mapController != null) {
//       _mapController!.animateCamera(
//         CameraUpdate.newLatLng(LatLng(position.latitude, position.longitude)),
//       );
//     }
//   }

//   void _addMarkers() {
//     _markers.clear();

//     // Current location marker
//     if (_currentPosition != null) {
//       _markers.add(
//         Marker(
//           markerId: MarkerId('current_location'),
//           position: LatLng(
//             _currentPosition!.latitude,
//             _currentPosition!.longitude,
//           ),
//           icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
//           infoWindow: InfoWindow(title: 'Your Location'),
//         ),
//       );
//     }

//     // Locksmith markers
//     for (int i = 0; i < _locksmiths.length; i++) {
//       final locksmith = _locksmiths[i];
//       _markers.add(
//         Marker(
//           markerId: MarkerId('locksmith_$i'),
//           position: LatLng(locksmith['lat'], locksmith['lng']),
//           icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
//           infoWindow: InfoWindow(
//             title: locksmith['name'],
//             snippet: locksmith['address'],
//           ),
//           onTap: () {
//             setState(() {
//               _selectedLocksmith = locksmith['name'];
//               _showLocksmithDetails = true;
//             });
//           },
//         ),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         title: Text(
//           'Find Locksmith',
//           style: TextStyle(
//             fontSize: 18,
//             fontWeight: FontWeight.bold,
//             color: Colors.black,
//           ),
//         ),
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,
//         iconTheme: IconThemeData(color: Colors.black),
//       ),
//       body: Column(
//         children: [
//           // Dropdown Section
//           Padding(
//             padding: const EdgeInsets.all(16.0),
//             child: Container(
//               decoration: BoxDecoration(
//                 border: Border.all(color: Colors.grey.shade300),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: DropdownButtonHideUnderline(
//                 child: DropdownButton<String>(
//                   value: _selectedArea,
//                   isExpanded: true,
//                   hint: Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 16.0),
//                     child: Text('Select Area'),
//                   ),
//                   items: _areas.map((area) {
//                     return DropdownMenuItem<String>(
//                       value: area['name'],
//                       child: Padding(
//                         padding: const EdgeInsets.symmetric(horizontal: 16.0),
//                         child: Text(area['name']),
//                       ),
//                     );
//                   }).toList(),
//                   onChanged: (value) {
//                     setState(() {
//                       _selectedArea = value;
//                       _selectedLocksmith = null;
//                       _showLocksmithDetails = false;
//                     });
//                   },
//                 ),
//               ),
//             ),
//           ),

//           // Area List
//           if (_selectedArea != null)
//             Container(height: 150, child: _buildAreaList()),

//           // Map Section
//           Expanded(
//             flex: 2,
//             child: Container(
//               margin: EdgeInsets.symmetric(horizontal: 16),
//               decoration: BoxDecoration(
//                 border: Border.all(color: Colors.grey.shade300),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: ClipRRect(
//                 borderRadius: BorderRadius.circular(8),
//                 child: GoogleMap(
//                   onMapCreated: (GoogleMapController controller) {
//                     _mapController = controller;
//                     _addMarkers();
//                   },
//                   initialCameraPosition: CameraPosition(
//                     target: LatLng(31.5204, 74.3587), // Lahore coordinates
//                     zoom: 12,
//                   ),
//                   markers: _markers,
//                   myLocationEnabled: true,
//                   myLocationButtonEnabled: true,
//                   zoomControlsEnabled: false,
//                 ),
//               ),
//             ),
//           ),

//           // Nearby Locksmiths Section
//           Expanded(flex: 1, child: _buildLocksmithsSection()),
//         ],
//       ),
//     );
//   }

//   Widget _buildAreaList() {
//     final selectedAreaData = _areas.firstWhere(
//       (area) => area['name'] == _selectedArea,
//       orElse: () => {'subAreas': []},
//     );

//     final subAreas = selectedAreaData['subAreas'] as List<String>;

//     return Container(
//       margin: EdgeInsets.symmetric(horizontal: 16),
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.grey.shade300),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: ListView.builder(
//         itemCount: subAreas.length,
//         itemBuilder: (context, index) {
//           return Column(
//             children: [
//               if (index == 0) SizedBox(height: 8),
//               ListTile(
//                 title: Text(subAreas[index]),
//                 onTap: () {
//                   setState(() {
//                     _selectedLocksmith = _locksmiths.isNotEmpty
//                         ? _locksmiths[0]['name']
//                         : null;
//                     _showLocksmithDetails = true;

//                     // Move camera to selected area
//                     if (_mapController != null) {
//                       _mapController!.animateCamera(
//                         CameraUpdate.newLatLng(
//                           LatLng(_locksmiths[0]['lat'], _locksmiths[0]['lng']),
//                         ),
//                       );
//                     }
//                   });
//                 },
//               ),
//               if (index < subAreas.length - 1)
//                 Divider(height: 1, color: Colors.grey.shade300),
//             ],
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildLocksmithsSection() {
//     return Container(
//       margin: EdgeInsets.all(16),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'Nearby Locksmiths (${_locksmiths.length})',
//             style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//           ),
//           SizedBox(height: 16),

//           if (!_showLocksmithDetails) _buildLocksmithDropdown(),

//           if (_showLocksmithDetails && _selectedLocksmith != null)
//             Expanded(child: _buildLocksmithDetails()),

//           if (!_showLocksmithDetails && _selectedLocksmith == null)
//             Expanded(child: _buildPlaceholderMessage()),
//         ],
//       ),
//     );
//   }

//   Widget _buildLocksmithDropdown() {
//     return Container(
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.grey.shade300),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: DropdownButtonHideUnderline(
//         child: DropdownButton<String>(
//           value: _selectedLocksmith,
//           isExpanded: true,
//           hint: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 16.0),
//             child: Text('Select a locksmith'),
//           ),
//           items: _locksmiths.map((locksmith) {
//             return DropdownMenuItem<String>(
//               value: locksmith['name'],
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16.0),
//                 child: Text(locksmith['name']),
//               ),
//             );
//           }).toList(),
//           onChanged: (value) {
//             setState(() {
//               _selectedLocksmith = value;
//               _showLocksmithDetails = true;

//               // Move camera to selected locksmith
//               final selectedLocksmith = _locksmiths.firstWhere(
//                 (l) => l['name'] == value,
//                 orElse: () => _locksmiths[0],
//               );

//               if (_mapController != null) {
//                 _mapController!.animateCamera(
//                   CameraUpdate.newLatLng(
//                     LatLng(selectedLocksmith['lat'], selectedLocksmith['lng']),
//                   ),
//                 );
//               }
//             });
//           },
//         ),
//       ),
//     );
//   }

//   Widget _buildLocksmithDetails() {
//     final locksmith = _locksmiths.firstWhere(
//       (l) => l['name'] == _selectedLocksmith,
//       orElse: () => _locksmiths[0],
//     );

//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.grey.shade300),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Locksmith name and status
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 locksmith['name'] ?? '',
//                 style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//               ),
//               Container(
//                 padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: locksmith['status'] == 'Open'
//                       ? Colors.green.shade50
//                       : Colors.red.shade50,
//                   borderRadius: BorderRadius.circular(4),
//                   border: Border.all(
//                     color: locksmith['status'] == 'Open'
//                         ? Colors.green.shade200
//                         : Colors.red.shade200,
//                   ),
//                 ),
//                 child: Text(
//                   locksmith['status'] ?? '',
//                   style: TextStyle(
//                     color: locksmith['status'] == 'Open'
//                         ? Colors.green.shade800
//                         : Colors.red.shade800,
//                     fontSize: 12,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           SizedBox(height: 8),

//           // Distance
//           Text(
//             '${locksmith['distance']} • ${locksmith['status']}',
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//           SizedBox(height: 16),

//           // Locksmith details header
//           Text(
//             locksmith['name'] ?? '',
//             style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//           ),
//           SizedBox(height: 8),

//           // Address
//           Text(
//             locksmith['address'] ?? '',
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//           SizedBox(height: 4),

//           // Distance away
//           Text(
//             '${locksmith['distance']} away',
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//           SizedBox(height: 4),

//           // Phone number
//           Text(
//             locksmith['phone'] ?? '',
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//           SizedBox(height: 16),

//           // Get Directions Button
//           Container(
//             width: double.infinity,
//             decoration: BoxDecoration(
//               border: Border.all(color: Colors.blue.shade300),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: Material(
//               color: Colors.blue.shade50,
//               borderRadius: BorderRadius.circular(8),
//               child: InkWell(
//                 onTap: () {
//                   _openDirections(locksmith);
//                 },
//                 borderRadius: BorderRadius.circular(8),
//                 child: Container(
//                   padding: EdgeInsets.symmetric(vertical: 12),
//                   child: Center(
//                     child: Text(
//                       'Get Directions',
//                       style: TextStyle(
//                         color: Colors.blue,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   void _openDirections(Map<String, dynamic> locksmith) async {
//     final url =
//         'https://www.google.com/maps/dir/?api=1&destination=${locksmith['lat']},${locksmith['lng']}';

//     // You can use url_launcher package to open the URL
//     // await launchUrl(Uri.parse(url));

//     // For now, just show a snackbar
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text('Opening directions to ${locksmith['name']}')),
//     );
//   }

//   Widget _buildPlaceholderMessage() {
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.grey.shade300),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(
//             Icons.location_on_outlined,
//             size: 48,
//             color: Colors.grey.shade400,
//           ),
//           SizedBox(height: 16),
//           Text(
//             'Select a locksmith from the dropdown above or tap a marker on the map',
//             textAlign: TextAlign.center,
//             style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//           ),
//         ],
//       ),
//     );
//   }

//   @override
//   void dispose() {
//     _mapController?.dispose();
//     super.dispose();
//   }
// }
