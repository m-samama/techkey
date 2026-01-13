import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:keyapp/common_widgets/custom_textformfield.dart';
import 'package:keyapp/constants/gap.dart';
import 'package:keyapp/features/home/auto_key.dart';
import 'package:keyapp/features/home/home.dart';
import 'package:keyapp/features/home/key_location.dart';
import 'package:keyapp/features/home/profile.dart';
import 'package:keyapp/features/providers.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../common_widgets/custom_drawer.dart';
import 'search_keys.dart';

class AddNewKey extends ConsumerStatefulWidget {
  const AddNewKey({super.key});

  @override
  ConsumerState<AddNewKey> createState() => _AddNewKeyState();
}

class _AddNewKeyState extends ConsumerState<AddNewKey> {
  bool _isCapturing = false;
  bool _isScanning = false;
  bool _isCaptureComplete = false;
  Uint8List? imageBytes;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController categoryController = TextEditingController();
  final TextEditingController locationController = TextEditingController();
  final TextEditingController notesController = TextEditingController();
  bool isSaving = false; // 🔹 Add this line at the top of your State class

  Future<void> _pickImage(ImageSource source) async {
    // Camera ke liye permission check
    if (source == ImageSource.camera) {
      var status = await Permission.camera.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Camera permission denied")),
        );
        return;
      }
    }

    // Gallery ke liye permission check
    if (source == ImageSource.gallery) {
      var status = await Permission.photos.request(); // iOS
      var storageStatus = await Permission.storage.request(); // Android
      if (!status.isGranted && !storageStatus.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gallery permission denied")),
        );
        return;
      }
    }

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source, imageQuality: 75);

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        imageBytes = bytes;
      });
    }
  }

  void _showPopup(
    BuildContext context,
    String title,
    String message,
    Color color,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  color == Colors.green ? Icons.check_circle : Icons.error,
                  color: color,
                  size: 60,
                ),
                const SizedBox(height: 15),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: color,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    // Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => HomeScreen()),
                    );
                  },
                  child: const Text(
                    "OK",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blue,
        title: const Text("Add Key", style: TextStyle(color: Colors.white)),
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SearchKeys()),
                );
              },
              icon: Icon(Icons.search, color: Colors.white),
            ),
          ),
        ],
      ),

      body: Column(
        children: [
          // 🔹 Top Blue Buttons
          // Container(
          //   color: Colors.blue,
          //   padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
          //   child: Row(
          //     mainAxisAlignment: MainAxisAlignment.center,
          //     children: [
          //       _topButton(Icons.qr_code_scanner, "SCAN +\nLABEL KEY"),
          //       gapW8,
          //       _topButton(Icons.help_outline, "WHAT DOES\nTHIS KEY GO TO?"),
          //       gapW8,
          //       GestureDetector(
          //         onTap: () {
          //           Navigator.push(
          //             context,
          //             MaterialPageRoute(
          //               builder: (context) => FindLocksmithScreen(),
          //             ),
          //           );
          //         },
          //         child: _topButton(Icons.send, "SEND TO\nLOCKSMITH"),
          //       ),
          //     ],
          //   ),
          // ),
          gapH12,

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Banner
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.cyan,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      "FIRST SCAN KEY ADD KEY HERE",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  gapH16,

                  // Key Image
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                      image:
                          imageBytes != null
                              ? DecorationImage(
                                image: MemoryImage(imageBytes!),
                                fit: BoxFit.cover,
                              )
                              : null, // agar image nahi to icon-text show karega
                    ),
                    child:
                        imageBytes == null
                            ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(
                                  Icons.camera_alt,
                                  size: 50,
                                  color: Colors.blue,
                                ),
                                SizedBox(height: 10),
                                Text(
                                  "Tap Key Scan to Add Photo",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            )
                            : null,
                  ),

                  gapH16,

                  // Key Scan Button
                  // 🔹 Key Scan Button
                  // ------------------ KEY SCAN BUTTON + STATUS ------------------
                  Column(
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isCapturing || _isScanning
                                  ? Colors.orange
                                  : Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 12,
                          ),
                        ),
                        onPressed:
                            _isCapturing || _isScanning
                                ? null // disable while busy
                                : () {
                                  showModalBottomSheet(
                                    context: context,
                                    builder:
                                        (ctx) => SafeArea(
                                          child: Wrap(
                                            children: [
                                              ListTile(
                                                leading: const Icon(
                                                  Icons.camera_alt,
                                                ),
                                                title: const Text(
                                                  "Take a photo",
                                                ),
                                                onTap: () async {
                                                  Navigator.pop(ctx);

                                                  // 🔸 Start Capturing Animation
                                                  setState(() {
                                                    _isCapturing = true;
                                                    _isCaptureComplete = false;
                                                  });

                                                  // simulate capturing process delay
                                                  await Future.delayed(
                                                    const Duration(seconds: 2),
                                                  );

                                                  await Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder:
                                                          (_) => AutoKeyCamera(
                                                            onKeyCaptured: (
                                                              capturedBytes,
                                                            ) async {
                                                              setState(() {
                                                                imageBytes =
                                                                    capturedBytes;
                                                                _isCapturing =
                                                                    false;
                                                                _isScanning =
                                                                    true;
                                                              });

                                                              // simulate scanning delay
                                                              await Future.delayed(
                                                                const Duration(
                                                                  seconds: 3,
                                                                ),
                                                              );

                                                              setState(() {
                                                                _isScanning =
                                                                    false;
                                                                _isCaptureComplete =
                                                                    true;
                                                              });
                                                            },
                                                          ),
                                                    ),
                                                  );
                                                },
                                              ),
                                              ListTile(
                                                leading: const Icon(
                                                  Icons.photo,
                                                ),
                                                title: const Text(
                                                  "Choose from gallery",
                                                ),
                                                onTap: () {
                                                  Navigator.pop(ctx);
                                                  _pickImage(
                                                    ImageSource.gallery,
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                  );
                                },
                        icon:
                            _isCapturing || _isScanning
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Icon(
                                  Icons.vpn_key,
                                  color: Colors.white,
                                ),
                        label: Text(
                          _isCapturing
                              ? "CAPTURING..."
                              : _isScanning
                              ? "SCANNING..."
                              : "KEY SCAN",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ),

                      gapH16,

                      // 🔹 Loader + Status Text Below Button
                      if (_isCapturing) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text(
                              "Capturing Image...",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(width: 10),
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ],
                        ),
                      ] else if (_isScanning) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text(
                              "Scanning Key...",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(width: 10),
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ],
                        ),
                      ] else if (_isCaptureComplete) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              "Key Features Extracted Successfully",
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),

                  // gapH12,

                  // White Container with Form
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.all(Radius.circular(8)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Key Name
                          CustomTextFormField(
                            controller: nameController,
                            hintText: "Key Name",
                            prefixIcon: const Icon(
                              Icons.vpn_key_outlined,
                              color: Colors.blue,
                            ),
                            keyboardType: TextInputType.text,
                            borderColor: Colors.blue,
                            onChanged: (_) {},
                          ),
                          const SizedBox(height: 16),

                          // Category
                          CustomTextFormField(
                            controller: categoryController,
                            hintText: "Category",
                            prefixIcon: const Icon(
                              Icons.category_outlined,
                              color: Colors.blue,
                            ),
                            keyboardType: TextInputType.text,
                            borderColor: Colors.blue,
                            onChanged: (_) {},
                          ),
                          const SizedBox(height: 16),

                          // Location
                          CustomTextFormField(
                            controller: locationController,
                            hintText: "Location (Optional)",
                            prefixIcon: const Icon(
                              Icons.location_on_outlined,
                              color: Colors.blue,
                            ),
                            keyboardType: TextInputType.text,
                            borderColor: Colors.blue,
                            onChanged: (_) {},
                          ),
                          const SizedBox(height: 24),

                          // Section Title
                          Row(
                            children: [
                              const Text(
                                "Enter info about your key",
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              gapW8,
                              const Expanded(
                                child: Divider(
                                  thickness: 4,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                          gapH16,

                          TextField(
                            controller: notesController,

                            maxLines: 5,
                            decoration: InputDecoration(
                              hintText:
                                  "Enter additional information about your key...",
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Colors.grey,
                                  width: 1.5,
                                ),
                              ),
                              contentPadding: const EdgeInsets.all(12),
                            ),
                          ),

                          // Inside build method:
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed:
                                    isSaving
                                        ? null // disable button during saving
                                        : () async {
                                          // 🔹 Must fields check
                                          if (nameController.text
                                                  .trim()
                                                  .isEmpty ||
                                              imageBytes == null) {
                                            _showPopup2(
                                              context,
                                              "Missing Info",
                                              "Please enter a Key Name and Scan the Key before saving.",
                                              Colors.orange,
                                            );
                                            return;
                                          }

                                          try {
                                            setState(() => isSaving = true);

                                            LocationPermission permission =
                                                await Geolocator.checkPermission();
                                            if (permission ==
                                                LocationPermission.denied) {
                                              permission =
                                                  await Geolocator.requestPermission();
                                            }

                                            GeoPoint? geoPoint;
                                            if (permission ==
                                                    LocationPermission.always ||
                                                permission ==
                                                    LocationPermission
                                                        .whileInUse) {
                                              final pos =
                                                  await Geolocator.getCurrentPosition(
                                                    desiredAccuracy:
                                                        LocationAccuracy.high,
                                                  );
                                              geoPoint = GeoPoint(
                                                pos.latitude,
                                                pos.longitude,
                                              );
                                            }

                                            final user =
                                                FirebaseAuth
                                                    .instance
                                                    .currentUser!;

                                            await ref
                                                .read(keyRepoProvider)
                                                .addKey(
                                                  uid: user.uid,
                                                  name:
                                                      nameController.text
                                                          .trim(),
                                                  category:
                                                      categoryController.text
                                                              .trim()
                                                              .isEmpty
                                                          ? "Uncategorized"
                                                          : categoryController
                                                              .text
                                                              .trim(),
                                                  notes:
                                                      notesController.text
                                                              .trim()
                                                              .isEmpty
                                                          ? "No additional info"
                                                          : notesController.text
                                                              .trim(),
                                                  imageBytes: imageBytes!,
                                                  location:
                                                      geoPoint ??
                                                      const GeoPoint(0, 0),
                                                );

                                            _showPopup(
                                              context,
                                              "Success",
                                              "Your key has been saved successfully!",
                                              Colors.green,
                                            );

                                            setState(() {
                                              imageBytes = null;
                                              nameController.clear();
                                              categoryController.clear();
                                              locationController.clear();
                                              notesController.clear();
                                            });
                                          } catch (e) {
                                            _showPopup2(
                                              context,
                                              "Error",
                                              e.toString(),
                                              Colors.red,
                                            );
                                          } finally {
                                            setState(
                                              () => isSaving = false,
                                            ); // stop loader ✅
                                          }
                                        },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 5,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                ),
                                child:
                                    isSaving
                                        ? Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: const [
                                            SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            ),
                                            SizedBox(width: 10),
                                            Text(
                                              "Saving...",
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        )
                                        : const Text(
                                          "SAVE KEY",
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  gapH32,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topButton(IconData icon, String title) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        color: const Color.fromARGB(255, 33, 132, 212),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
        child: Column(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

void _showPopup2(
  BuildContext context,
  String title,
  String message,
  Color color,
) {
  showDialog(
    context: context,
    builder: (ctx) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                color == Colors.green ? Icons.check_circle : Icons.error,
                color: color,
                size: 60,
              ),
              const SizedBox(height: 15),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: color,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                },
                child: const Text("OK", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    },
  );
}
