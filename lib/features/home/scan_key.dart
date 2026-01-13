// import 'dart:typed_data';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_storage/firebase_storage.dart';
// import 'package:image/image.dart'
//     as img_lib; // <-- rename to avoid clash with Image widget
// import 'package:image_picker/image_picker.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:http/http.dart' as http;
// import 'package:keyapp/constants/gap.dart';
// import 'package:keyapp/features/home/auto_key.dart';
// import 'package:keyapp/features/home/home.dart';
// import 'package:keyapp/features/home/profile.dart';

// import 'key_location.dart';

// class KeyScanScreen extends ConsumerStatefulWidget {
//   const KeyScanScreen({super.key});

//   @override
//   ConsumerState<KeyScanScreen> createState() => _KeyScanScreenState();
// }

// class _KeyScanScreenState extends ConsumerState<KeyScanScreen> {
//   bool _isScanning = false;
//   Uint8List? _imageBytes;
//   Map<String, dynamic>? _matchedKeyData;

//   /* --------------------------------------------------------------
//      Perceptual hash (8×8 → 64-bit) – works with any image size
//    -------------------------------------------------------------- */
//   String _computePHash(Uint8List bytes) {
//     final image = img_lib.decodeImage(bytes);
//     if (image == null) return '';

//     // 1. Resize to 8x8 grayscale
//     final smallGray = img_lib.copyResize(
//       img_lib.grayscale(image),
//       width: 8,
//       height: 8,
//     );

//     // 2. Compute average pixel value
//     int sum = 0;
//     for (int y = 0; y < smallGray.height; y++) {
//       for (int x = 0; x < smallGray.width; x++) {
//         final pixel = smallGray.getPixel(x, y);
//         sum += pixel.r ~/ 1; // Get red channel (grayscale value)
//       }
//     }
//     final avg = sum ~/ (smallGray.width * smallGray.height);

//     // 3. Build 64-bit hash
//     final bits = StringBuffer();
//     for (int y = 0; y < smallGray.height; y++) {
//       for (int x = 0; x < smallGray.width; x++) {
//         final pixel = smallGray.getPixel(x, y);
//         bits.write((pixel.r ~/ 1) > avg ? '1' : '0');
//       }
//     }
//     return bits.toString();
//   } /* --------------------------------------------------------------
//      Hamming distance between two 64-bit hashes
//    -------------------------------------------------------------- */

//   int _hammingDistance(String a, String b) {
//     if (a.length != b.length) return 999;
//     int dist = 0;
//     for (int i = 0; i < a.length; i++) {
//       if (a[i] != b[i]) dist++;
//     }
//     return dist;
//   }

//   /* --------------------------------------------------------------
//      Scan → compare with every saved key
//    -------------------------------------------------------------- */
//   Future<void> _scanAndMatchKey(Uint8List bytes) async {
//     setState(() {
//       _isScanning = true;
//       _matchedKeyData = null;
//     });

//     try {
//       final uid = FirebaseAuth.instance.currentUser!.uid;
//       final snapshot =
//           await FirebaseFirestore.instance
//               .collection('users')
//               .doc(uid)
//               .collection('keys')
//               .get();

//       if (snapshot.docs.isEmpty) {
//         _showPopup(
//           'No keys',
//           'You have not saved any keys yet.',
//           Colors.orange,
//         );
//         setState(() => _isScanning = false);
//         return;
//       }

//       final newHash = _computePHash(bytes);
//       Map<String, dynamic>? bestMatch;
//       int bestDist = 999;

//       for (final doc in snapshot.docs) {
//         final data = doc.data();
//         final imageUrl = data['imageUrl'] as String?;
//         if (imageUrl == null) continue;

//         try {
//           // 1. Get download URL (already stored as gs://… or https://…)
//           final ref = FirebaseStorage.instance.refFromURL(imageUrl);
//           final url = await ref.getDownloadURL();

//           // 2. Download bytes
//           final resp = await http.get(Uri.parse(url));
//           final savedBytes = resp.bodyBytes;

//           // 3. Hash & compare
//           final savedHash = _computePHash(savedBytes);
//           final dist = _hammingDistance(newHash, savedHash);

//           if (dist < bestDist) {
//             bestDist = dist;
//             bestMatch = {
//               ...data,
//               'id': doc.id,
//               'matchScore': (100 - (dist / 64.0 * 100)).toStringAsFixed(1),
//             };
//           }
//         } catch (_) {
//           // skip bad images
//         }
//       }

//       // ---- Threshold: ≤ 16 bits different ≈ ≥ 75 % similarity ----
//       if (bestMatch != null && bestDist <= 16) {
//         setState(() {
//           _matchedKeyData = bestMatch;
//           _isScanning = false;
//         });
//       } else {
//         _showPopup(
//           'No match',
//           'No similar key found in your collection.',
//           Colors.red,
//         );
//         setState(() => _isScanning = false);
//       }
//     } catch (e) {
//       _showPopup('Error', e.toString(), Colors.red);
//       setState(() => _isScanning = false);
//     }
//   }

//   /* --------------------------------------------------------------
//      Image picker (gallery / camera)
//    -------------------------------------------------------------- */
//   Future<void> _pickImage(ImageSource source) async {
//     if (source == ImageSource.camera) {
//       final status = await Permission.camera.request();
//       if (!status.isGranted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Camera permission denied')),
//         );
//         return;
//       }
//     }

//     final picker = ImagePicker();
//     final picked = await picker.pickImage(source: source, imageQuality: 80);
//     if (picked == null) return;

//     final bytes = await picked.readAsBytes();
//     setState(() => _imageBytes = bytes);
//     await _scanAndMatchKey(bytes);
//   }

//   /* --------------------------------------------------------------
//      Simple alert
//    -------------------------------------------------------------- */
//   void _showPopup(String title, String message, Color color) {
//     showDialog(
//       context: context,
//       builder:
//           (ctx) => AlertDialog(
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(16),
//             ),
//             title: Row(
//               children: [
//                 Icon(
//                   color == Colors.green ? Icons.check_circle : Icons.error,
//                   color: color,
//                 ),
//                 const SizedBox(width: 8),
//                 Text(
//                   title,
//                   style: TextStyle(color: color, fontWeight: FontWeight.bold),
//                 ),
//               ],
//             ),
//             content: Text(message),
//             actions: [
//               TextButton(
//                 onPressed: () => Navigator.pop(ctx),
//                 child: const Text('OK'),
//               ),
//             ],
//           ),
//     );
//   }

//   /* --------------------------------------------------------------
//      UI
//    -------------------------------------------------------------- */
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         elevation: 0,
//         backgroundColor: Colors.blue,
//         title: const Text("Scan Key", style: TextStyle(color: Colors.white)),
//         iconTheme: IconThemeData(color: Colors.white),
//       ),
//       body: Column(
//         children: [
//           // // ───── Top blue buttons (unchanged) ─────
//           // Container(
//           //   color: Colors.blue,
//           //   padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
//           //   child: Row(
//           //     mainAxisAlignment: MainAxisAlignment.center,
//           //     children: [
//           //       _topButton(Icons.qr_code_scanner, "SCAN +\nMATCH KEY"),
//           //       gapW8,
//           //       _topButton(Icons.help_outline, "WHAT DOES\nTHIS KEY GO TO?"),
//           //       gapW8,
//           //       GestureDetector(
//           //         onTap:
//           //             () => Navigator.push(
//           //               context,
//           //               MaterialPageRoute(
//           //                 builder: (_) => const FindLocksmithScreen(),
//           //               ),
//           //             ),
//           //         child: _topButton(Icons.send, "SEND TO\nLOCKSMITH"),
//           //       ),
//           //     ],
//           //   ),
//           // ),
//           gapH12,
//           Expanded(
//             child: SingleChildScrollView(
//               child: Column(
//                 children: [
//                   // ───── Banner ─────
//                   Container(
//                     margin: const EdgeInsets.symmetric(horizontal: 16),
//                     padding: const EdgeInsets.symmetric(vertical: 10),
//                     decoration: BoxDecoration(
//                       color: Colors.cyan,
//                       borderRadius: BorderRadius.circular(30),
//                     ),
//                     alignment: Alignment.center,
//                     child: Text(
//                       _isScanning
//                           ? "SCANNING..."
//                           : _matchedKeyData != null
//                           ? "MATCH FOUND!"
//                           : "SCAN KEY",
//                       style: const TextStyle(
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                         fontSize: 16,
//                       ),
//                     ),
//                   ),
//                   gapH16,

//                   // ───── Scanned image preview ─────
//                   Container(
//                     width: double.infinity,
//                     margin: const EdgeInsets.symmetric(horizontal: 16),
//                     height: 220,
//                     decoration: BoxDecoration(
//                       color: Colors.white,
//                       borderRadius: BorderRadius.circular(12),
//                       boxShadow: const [
//                         BoxShadow(
//                           color: Colors.black12,
//                           blurRadius: 8,
//                           offset: Offset(0, 3),
//                         ),
//                       ],
//                       image:
//                           _imageBytes != null
//                               ? DecorationImage(
//                                 image: MemoryImage(_imageBytes!),
//                                 fit: BoxFit.cover,
//                               )
//                               : null,
//                     ),
//                     child:
//                         _imageBytes == null
//                             ? const Column(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 Icon(
//                                   Icons.camera_alt,
//                                   size: 60,
//                                   color: Colors.blue,
//                                 ),
//                                 SizedBox(height: 12),
//                                 Text(
//                                   "Tap SCAN to match with saved keys",
//                                   textAlign: TextAlign.center,
//                                   style: TextStyle(
//                                     fontSize: 16,
//                                     color: Colors.grey,
//                                   ),
//                                 ),
//                               ],
//                             )
//                             : null,
//                   ),
//                   gapH20,

//                   // ───── SCAN BUTTON ─────
//                   Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 24),
//                     child: ElevatedButton.icon(
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor:
//                             _isScanning ? Colors.orange : Colors.green,
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 40,
//                           vertical: 16,
//                         ),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         elevation: 6,
//                       ),
//                       onPressed:
//                           _isScanning
//                               ? null
//                               : () => showModalBottomSheet(
//                                 context: context,
//                                 shape: const RoundedRectangleBorder(
//                                   borderRadius: BorderRadius.vertical(
//                                     top: Radius.circular(20),
//                                   ),
//                                 ),
//                                 builder:
//                                     (ctx) => SafeArea(
//                                       child: Column(
//                                         mainAxisSize: MainAxisSize.min,
//                                         children: [
//                                           Container(
//                                             width: 50,
//                                             height: 4,
//                                             margin: const EdgeInsets.only(
//                                               top: 12,
//                                             ),
//                                             decoration: BoxDecoration(
//                                               color: Colors.grey[300],
//                                               borderRadius:
//                                                   BorderRadius.circular(2),
//                                             ),
//                                           ),
//                                           ListTile(
//                                             leading: const Icon(
//                                               Icons.camera_alt,
//                                               color: Colors.green,
//                                             ),
//                                             title: const Text("Take Photo"),
//                                             onTap: () async {
//                                               Navigator.pop(ctx);
//                                               await Navigator.push(
//                                                 context,
//                                                 MaterialPageRoute(
//                                                   builder:
//                                                       (_) => AutoKeyCamera(
//                                                         onKeyCaptured:
//                                                             _scanAndMatchKey,
//                                                       ),
//                                                 ),
//                                               );
//                                             },
//                                           ),
//                                           ListTile(
//                                             leading: const Icon(Icons.photo),
//                                             title: const Text(
//                                               "Choose from Gallery",
//                                             ),
//                                             onTap: () {
//                                               Navigator.pop(ctx);
//                                               _pickImage(ImageSource.gallery);
//                                             },
//                                           ),
//                                         ],
//                                       ),
//                                     ),
//                               ),
//                       icon:
//                           _isScanning
//                               ? const SizedBox(
//                                 width: 24,
//                                 height: 24,
//                                 child: CircularProgressIndicator(
//                                   color: Colors.white,
//                                   strokeWidth: 2.5,
//                                 ),
//                               )
//                               : const Icon(
//                                 Icons.search,
//                                 size: 28,
//                                 color: Colors.white,
//                               ),
//                       label: Text(
//                         _isScanning ? "MATCHING..." : "SCAN & FIND MATCH",
//                         style: const TextStyle(
//                           color: Colors.white,
//                           fontSize: 18,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                     ),
//                   ),

//                   // ───── Scanning indicator ─────
//                   if (_isScanning) ...[
//                     gapH16,
//                     const Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         SizedBox(
//                           width: 20,
//                           height: 20,
//                           child: CircularProgressIndicator(strokeWidth: 2.5),
//                         ),
//                         SizedBox(width: 12),
//                         Text(
//                           "Comparing with your saved keys...",
//                           style: TextStyle(fontSize: 16),
//                         ),
//                       ],
//                     ),
//                   ],

//                   // ───── MATCH RESULT CARD ─────
//                   if (_matchedKeyData != null) ...[
//                     gapH24,
//                     Padding(
//                       padding: const EdgeInsets.symmetric(horizontal: 16),
//                       child: Container(
//                         width: double.infinity,
//                         padding: const EdgeInsets.all(20),
//                         decoration: BoxDecoration(
//                           gradient: LinearGradient(
//                             colors: [Colors.green.shade50, Colors.cyan.shade50],
//                           ),
//                           borderRadius: BorderRadius.circular(16),
//                           boxShadow: [
//                             BoxShadow(
//                               color: Colors.green.withOpacity(0.3),
//                               blurRadius: 12,
//                               offset: const Offset(0, 6),
//                             ),
//                           ],
//                         ),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Row(
//                               children: [
//                                 const Icon(
//                                   Icons.check_circle,
//                                   color: Colors.green,
//                                   size: 32,
//                                 ),
//                                 gapW12,
//                                 Text(
//                                   "Match Found! (${_matchedKeyData!['matchScore']}% similarity)",
//                                   style: const TextStyle(
//                                     fontSize: 18,
//                                     fontWeight: FontWeight.bold,
//                                     color: Colors.green,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                             gapH16,
//                             const Divider(color: Colors.green, thickness: 1.5),
//                             gapH12,
//                             _infoRow(
//                               "Key Name",
//                               _matchedKeyData!['name'] ?? '—',
//                             ),
//                             _infoRow(
//                               "Category",
//                               _matchedKeyData!['category'] ?? '—',
//                             ),
//                             // _infoRow("Location",
//                             //     _matchedKeyData!['location'] ?? '—'),
//                             _infoRow("Notes", _matchedKeyData!['notes'] ?? '—'),
//                             gapH20,
//                             SizedBox(
//                               width: double.infinity,
//                               child: ElevatedButton(
//                                 style: ElevatedButton.styleFrom(
//                                   backgroundColor: Colors.blue,
//                                   padding: const EdgeInsets.symmetric(
//                                     vertical: 16,
//                                   ),
//                                 ),
//                                 onPressed:
//                                     () => Navigator.pushAndRemoveUntil(
//                                       context,
//                                       MaterialPageRoute(
//                                         builder: (_) => const HomeScreen(),
//                                       ),
//                                       (r) => false,
//                                     ),
//                                 child: const Text(
//                                   "DONE",
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontWeight: FontWeight.bold,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ],
//                   gapH32,
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // -------------------------------------------------------------------------
//   // Helper UI widgets
//   // -------------------------------------------------------------------------
//   Widget _infoRow(String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 6),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           SizedBox(
//             width: 110,
//             child: Text(
//               "$label:",
//               style: const TextStyle(
//                 fontWeight: FontWeight.w600,
//                 color: Colors.blue,
//               ),
//             ),
//           ),
//           Expanded(
//             child: Text(
//               value,
//               style: const TextStyle(fontSize: 15, color: Colors.black87),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _topButton(IconData icon, String title) {
//     return Container(
//       decoration: const BoxDecoration(
//         borderRadius: BorderRadius.all(Radius.circular(8)),
//         color: Color.fromARGB(255, 33, 132, 212),
//       ),
//       child: Padding(
//         padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
//         child: Column(
//           children: [
//             Icon(icon, color: Colors.white),
//             const SizedBox(height: 6),
//             Text(
//               title,
//               textAlign: TextAlign.center,
//               style: const TextStyle(fontSize: 11, color: Colors.white),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
// ─────────────────────────────────────────────────────────────────────────────
// KeyScanScreen.dart
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img_lib;
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;

import 'package:keyapp/constants/gap.dart';
import 'package:keyapp/features/home/auto_key.dart';
import 'package:keyapp/features/home/home.dart';
import 'package:keyapp/features/home/key_location.dart';

import 'search_keys.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MATCH THRESHOLDS
// ─────────────────────────────────────────────────────────────────────────────
const int MAX_DIST_100 = 0;   // exact
const int MAX_DIST_80  = 13;  // ≥80 %
const int MAX_DIST_60  = 26;  // ≥60 %

class KeyScanScreen extends StatefulWidget {
  const KeyScanScreen({super.key});

  @override
  State<KeyScanScreen> createState() => _KeyScanScreenState();
}

class _KeyScanScreenState extends State<KeyScanScreen> {
  bool _isScanning = false;
  Uint8List? _imageBytes;
  final List<Map<String, dynamic>> _matches = [];

  // --------------------------------------------------------------
  // 8×8 perceptual hash
  // --------------------------------------------------------------
  String _computePHash(Uint8List bytes) {
    final img = img_lib.decodeImage(bytes);
    if (img == null) return '';

    final gray = img_lib.grayscale(img);
    final small = img_lib.copyResize(gray, width: 8, height: 8);

    int sum = 0;
    for (int y = 0; y < 8; y++) {
      for (int x = 0; x < 8; x++) {
        sum += small.getPixel(x, y).r ~/ 1;
      }
    }
    final avg = sum ~/ 64;

    final sb = StringBuffer();
    for (int y = 0; y < 8; y++) {
      for (int x = 0; x < 8; x++) {
        sb.write(small.getPixel(x, y).r ~/ 1 > avg ? '1' : '0');
      }
    }
    return sb.toString();
  }

  // --------------------------------------------------------------
  // Hamming distance
  // --------------------------------------------------------------
  int _hammingDistance(String a, String b) {
    if (a.length != b.length) return 999;
    int d = 0;
    for (int i = 0; i < a.length; i++) if (a[i] != b[i]) d++;
    return d;
  }

  // --------------------------------------------------------------
  // Scan → compare → keep only real matches
  // --------------------------------------------------------------
  Future<void> _scanAndMatchKey(Uint8List bytes) async {
    setState(() {
      _isScanning = true;
      _matches.clear();
    });

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('keys')
          .get();

      if (snap.docs.isEmpty) {
        _showPopup('No keys', 'You have not saved any keys yet.', Colors.orange);
        setState(() => _isScanning = false);
        return;
      }

      final newHash = _computePHash(bytes);
      final List<_Candidate> candidates = [];

      for (final doc in snap.docs) {
        final data = doc.data();
        final url = data['imageUrl'] as String?;
        if (url == null) continue;

        try {
          final ref = FirebaseStorage.instance.refFromURL(url);
          final dlUrl = await ref.getDownloadURL();
          final resp = await http.get(Uri.parse(dlUrl));
          final savedBytes = resp.bodyBytes;

          final savedHash = _computePHash(savedBytes);
          final dist = _hammingDistance(newHash, savedHash);

          // keep only ≥60 %
          if (dist <= MAX_DIST_60) {
            final score = (100 - (dist / 64.0 * 100)).toStringAsFixed(1);
            candidates.add(_Candidate(
              data: {
                ...data,
                'id': doc.id,
                'matchScore': score,
                'imageBytes': savedBytes,
                'distance': dist,
              },
              distance: dist,
            ));
          }
        } catch (_) {
          // skip bad image
        }
      }

      if (candidates.isEmpty) {
        _showNoMatch();
        return;
      }

      // best first
      candidates.sort((a, b) => a.distance.compareTo(b.distance));
      final Set<String> usedIds = {};

      // 100%
      final exact = candidates.where((c) => c.distance <= MAX_DIST_100).firstOrNull;
      if (exact != null && usedIds.add(exact.data['id'] as String)) {
        _matches.add(exact.data);
      }

      // 80%
      final eighty = candidates
          .where((c) =>
              c.distance <= MAX_DIST_80 && c.distance > MAX_DIST_100 && usedIds.add(c.data['id'] as String))
          .firstOrNull;
      if (eighty != null) _matches.add(eighty.data);

      // 60%
      final sixty = candidates
          .where((c) =>
              c.distance <= MAX_DIST_60 && c.distance > MAX_DIST_80 && usedIds.add(c.data['id'] as String))
          .firstOrNull;
      if (sixty != null) _matches.add(sixty.data);

      if (_matches.isEmpty) {
        _showNoMatch();
      } else {
        setState(() => _isScanning = false);
      }
    } catch (e) {
      _showPopup('Error', e.toString(), Colors.red);
      setState(() => _isScanning = false);
    }
  }

  void _showNoMatch() {
    _showPopup('No Match', 'No similar key found in your collection.', Colors.red);
    setState(() => _isScanning = false);
  }

  // --------------------------------------------------------------
  // Image picker (gallery / camera)
  // --------------------------------------------------------------
  Future<void> _pickImage(ImageSource src) async {
    if (src == ImageSource.camera) {
      final s = await Permission.camera.request();
      if (!s.isGranted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Camera permission denied')));
        return;
      }
    }

    final p = ImagePicker();
    final x = await p.pickImage(source: src, imageQuality: 80);
    if (x == null) return;

    final b = await x.readAsBytes();
    setState(() => _imageBytes = b);
    await _scanAndMatchKey(b);
  }

  // --------------------------------------------------------------
  // Simple alert
  // --------------------------------------------------------------
  void _showPopup(String title, String msg, Color col) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(col == Colors.green ? Icons.check_circle : Icons.error, color: col),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(color: col, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );
  }

  // --------------------------------------------------------------
  // UI – EXACT SAME DESIGN
  // --------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blue,
        title: const Text("Scan Key", style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
            Padding(
            padding: EdgeInsets.only(right: 16),
            child: IconButton(onPressed: (){
                Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SearchKeys()),
                    );
            }, icon:  Icon(Icons.search, color: Colors.white))
            
            
          
          ),
        ],
      ),
      body: Column(
        children: [
          gapH12,
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // ───── Banner ─────
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.cyan,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _isScanning
                          ? "SCANNING..."
                          : _matches.isNotEmpty
                              ? "MATCHES FOUND!"
                              : "SCAN KEY",
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
                    ),
                  ),
                  gapH16,

                  // ───── Scanned preview ─────
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    height: 220,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
                      ],
                      image: _imageBytes != null
                          ? DecorationImage(image: MemoryImage(_imageBytes!), fit: BoxFit.cover)
                          : null,
                    ),
                    child: _imageBytes == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt, size: 60, color: Colors.blue),
                              SizedBox(height: 12),
                              Text(
                                "Tap SCAN to match with saved keys",
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 16, color: Colors.grey),
                              ),
                            ],
                          )
                        : null,
                  ),
                  gapH20,

                  // ───── SCAN BUTTON ─────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isScanning ? Colors.orange : Colors.green,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 6,
                      ),
                      onPressed: _isScanning
                          ? null
                          : () => showModalBottomSheet(
                                context: context,
                                shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                                builder: (ctx) => SafeArea(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 50,
                                        height: 4,
                                        margin: const EdgeInsets.only(top: 12),
                                        decoration: BoxDecoration(
                                            color: Colors.grey[300],
                                            borderRadius: BorderRadius.circular(2)),
                                      ),
                                      ListTile(
                                        leading: const Icon(Icons.camera_alt, color: Colors.green),
                                        title: const Text("Take Photo"),
                                        // Inside your scan button → "Take Photo"
onTap: () async {
  Navigator.pop(ctx);
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => AutoKeyCamera(
        onKeyCaptured: (bytes) {
          setState(() => _imageBytes = bytes);
          _scanAndMatchKey(bytes); // your match logic
        },
      ),
    ),
  );
},
                                        // onTap: () async {
                                        //   Navigator.pop(ctx);
                                        //   await Navigator.push(
                                        //     context,
                                        //     MaterialPageRoute(
                                        //         builder: (_) => AutoKeyCamera(
                                        //             onKeyCaptured: _scanAndMatchKey)),
                                        //   );
                                        // },
                                      ),
                                      ListTile(
                                        leading: const Icon(Icons.photo),
                                        title: const Text("Choose from Gallery"),
                                        onTap: () {
                                          Navigator.pop(ctx);
                                          _pickImage(ImageSource.gallery);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      icon: _isScanning
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Icon(Icons.search, size: 28, color: Colors.white),
                      label: Text(
                        _isScanning ? "MATCHING..." : "SCAN & FIND MATCH",
                        style: const TextStyle(
                            color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                  // ───── Scanning indicator ─────
                  if (_isScanning) ...[
                    gapH16,
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5)),
                        SizedBox(width: 12),
                        Text("Comparing with your saved keys...",
                            style: TextStyle(fontSize: 16)),
                      ],
                    ),
                  ],

                  // ───── MATCH CARDS (max 3) ─────
                  if (_matches.isNotEmpty) ...[
                    gapH24,
                    ..._matches.asMap().entries.map((e) {
                      final i = e.key;
                      final m = e.value;
                      final pct = m['matchScore'];
                      final title = i == 0
                          ? "100% Match"
                          : i == 1
                              ? "~80% Match"
                              : "~60% Match";

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                colors: [Colors.green.shade50, Colors.cyan.shade50]),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.green.withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6)),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.check_circle,
                                      color: Colors.green, size: 32),
                                  gapW12,
                                  Text(
                                    "$title ($pct% similarity)",
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green),
                                  ),
                                ],
                              ),
                              gapH16,
                              Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    m['imageBytes'] as Uint8List,
                                    height: 120,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              gapH12,
                              const Divider(color: Colors.green, thickness: 1.5),
                              gapH12,
                              _infoRow("Key Name", m['name'] ?? '—'),
                              _infoRow("Category", m['category'] ?? '—'),
                              _infoRow("Notes", m['notes'] ?? '—'),
                              if (i == 0) ...[
                                gapH20,
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      padding:
                                          const EdgeInsets.symmetric(vertical: 16),
                                    ),
                                    onPressed: () => Navigator.pushAndRemoveUntil(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => const HomeScreen()),
                                      (r) => false,
                                    ),
                                    child: const Text("DONE",
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ],

                  // ───── SEND TO LOCKSMITH (always after any scan) ─────
                  if (_imageBytes != null && !_isScanning) ...[
                    gapH32,
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(255, 33, 132, 212),
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 6,
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const FindLocksmithScreen()),
                        ),
                        icon: const Icon(Icons.send, color: Colors.white),
                        label: const Text(
                          "SEND TO LOCKSMITH",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                  gapH32,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Helper UI
  // -------------------------------------------------------------------------
  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text("$label:",
                style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.blue)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 15, color: Colors.black87)),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------------
class _Candidate {
  final Map<String, dynamic> data;
  final int distance;
  _Candidate({required this.data, required this.distance});
}

// -------------------------------------------------------------------------
extension FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}