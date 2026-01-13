import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';

class KeyItem {
  final String id;
  final String name;
  final String category;
  final String notes;
  final String imageUrl;
  final String thumbnailUrl;
  final String imageHash;
  final GeoPoint? location;
  final Timestamp createdAt;

  KeyItem({
    required this.id,
    required this.name,
    required this.category,
    required this.notes,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.imageHash,
    required this.location,
    required this.createdAt,
  });

  factory KeyItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return KeyItem(
      id: doc.id,
      name: d['name'] ?? '',
      category: d['category'] ?? '',
      notes: d['notes'] ?? '',
      imageUrl: d['imageUrl'] ?? '',
      thumbnailUrl: d['thumbnailUrl'] ?? '',
      imageHash: d['imageHash'] ?? '',
      location: d['location'] as GeoPoint?,
      createdAt: d['createdAt'] ?? Timestamp.now(),
    );
  }
}

class KeyRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final _uuid = Uuid();

  Stream<List<KeyItem>> userKeysStream(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('keys')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (d) => KeyItem.fromDoc(
                  d as DocumentSnapshot<Map<String, dynamic>>,
                ),
              )
              .toList(),
        );
  }

  Future<String> _uploadBytes(Uint8List bytes, String path) async {
    try {
      final ref = _storage.ref().child(path);
      final task = await ref.putData(
        bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final url = await task.ref.getDownloadURL();
      print("✅ Uploaded: $path");
      return url;
    } catch (e) {
      print("❌ Upload failed at $path: $e");
      rethrow;
    }
  }

  // aHash compute
  String computeAHash(Uint8List bytes) {
    final image = img.decodeImage(bytes);
    if (image == null) return '0';
    final resized = img.copyResize(
      image,
      width: 8,
      height: 8,
      interpolation: img.Interpolation.average,
    );

    final gray = <int>[];
    for (var y = 0; y < 8; y++) {
      for (var x = 0; x < 8; x++) {
        final pixel = resized.getPixel(x, y);

        // Use Pixel object properties
        final r = pixel.r;
        final g = pixel.g;
        final b = pixel.b;

        final l = (0.299 * r + 0.587 * g + 0.114 * b).round();
        gray.add(l);
      }
    }

    final avg = (gray.reduce((a, b) => a + b) / gray.length).round();
    BigInt bits = BigInt.zero;
    for (var i = 0; i < 64; i++) {
      if (gray[i] >= avg) bits |= (BigInt.one << i);
    }
    return bits.toRadixString(16).padLeft(16, '0');
  }

  Uint8List buildThumbnail(Uint8List bytes, {int size = 200}) {
    final image = img.decodeImage(bytes)!;
    final thumb = img.copyResize(image, width: size);
    return Uint8List.fromList(img.encodeJpg(thumb, quality: 70));
  }

  Future<void> addKey({
    required String uid,
    required String name,
    required String category,
    required String notes,
    required Uint8List imageBytes,
    GeoPoint? location,
  }) async {
    final keyId = _uuid.v4();
    final imagePath = 'users/$uid/keys/$keyId/image.jpg';
    final thumbPath = 'users/$uid/keys/$keyId/thumb.jpg';
    

    print("📤 Uploading main image...");
    final imageUrl = await _uploadBytes(imageBytes, imagePath);

    print("📤 Uploading thumbnail...");
    final thumbBytes = buildThumbnail(imageBytes);
    final thumbnailUrl = await _uploadBytes(thumbBytes, thumbPath);

    final hash = computeAHash(imageBytes);

    await _db.collection('users').doc(uid).collection('keys').doc(keyId).set({
      'name': name,
      'category': category,
      'notes': notes,
      'imageUrl': imageUrl,
      'thumbnailUrl': thumbnailUrl,
      'imageHash': hash,
      'location': location,
      'createdAt': FieldValue.serverTimestamp(),
    });

    print("✅ Key saved to Firestore with id: $keyId");
  }

  int hammingDistanceHex(String aHex, String bHex) {
    final a = BigInt.parse(aHex, radix: 16);
    final b = BigInt.parse(bHex, radix: 16);
    BigInt x = a ^ b;
    int count = 0;
    while (x > BigInt.zero) {
      if ((x & BigInt.one) == BigInt.one) count++;
      x = x >> 1;
    }
    return count;
  }

  Future<List<KeyItem>> findMatches(
    String uid,
    Uint8List queryImage, {
    int hammingThreshold = 12,
  }) async {
    final qHash = computeAHash(queryImage);
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('keys')
        .get();
    final items = snap.docs
        .map(
          (d) => KeyItem.fromDoc(d as DocumentSnapshot<Map<String, dynamic>>),
        )
        .toList();
    final results = <MapEntry<KeyItem, int>>[];
    for (var it in items) {
      if (it.imageHash.isEmpty) continue;
      final dist = hammingDistanceHex(qHash, it.imageHash);
      if (dist <= hammingThreshold) results.add(MapEntry(it, dist));
    }
    results.sort((a, b) => a.value.compareTo(b.value));
    return results.map((e) => e.key).toList();
  }
}
