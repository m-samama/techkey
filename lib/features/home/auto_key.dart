import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:permission_handler/permission_handler.dart';

class AutoKeyCamera extends StatefulWidget {
  final Function(Uint8List) onKeyCaptured;
  const AutoKeyCamera({super.key, required this.onKeyCaptured});

  @override
  State<AutoKeyCamera> createState() => _AutoKeyCameraState();
}

class _AutoKeyCameraState extends State<AutoKeyCamera> {
  CameraController? _cameraController;
  bool _isDetecting = false;
  bool _captured = false;
  late ObjectDetector _objectDetector;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _objectDetector = ObjectDetector(
      options: ObjectDetectorOptions(
        classifyObjects: true,
        multipleObjects: false,
        mode: DetectionMode.stream,
      ),
    );
  }

  Future<void> _initializeCamera() async {
    await Permission.camera.request();
    final cameras = await availableCameras();
    final backCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
    );

    _cameraController = CameraController(backCamera, ResolutionPreset.medium);
    await _cameraController!.initialize();
    _cameraController!.startImageStream(_processCameraImage);
    setState(() {});
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isDetecting || _captured) return;
    _isDetecting = true;

    try {
      // Wait for 5 seconds after camera starts
      await Future.delayed(const Duration(seconds: 5));

      if (!_captured &&
          _cameraController != null &&
          _cameraController!.value.isInitialized) {
        final picture = await _cameraController!.takePicture();
        final bytes = await picture.readAsBytes();
        widget.onKeyCaptured(bytes);
        _captured = true;
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("Auto capture error: $e");
    }

    _isDetecting = false;
  }

  // Future<void> _processCameraImage(CameraImage image) async {
  //   if (_isDetecting || _captured) return;
  //   _isDetecting = true;

  //   try {
  //     final inputImage = _convertToInputImage(image);
  //     final objects = await _objectDetector.processImage(inputImage);

  //     for (final obj in objects) {
  //       if (obj.labels.any((l) => l.text.toLowerCase().contains("key"))) {
  //         // 🔹 Key detected, capture photo
  //         final picture = await _cameraController!.takePicture();
  //         final bytes = await picture.readAsBytes();
  //         widget.onKeyCaptured(bytes);
  //         _captured = true;
  //         if (mounted) Navigator.pop(context);
  //         break;
  //       }
  //     }
  //   } catch (e) {
  //     debugPrint("Detection error: $e");
  //   }

  //   _isDetecting = false;
  // }

  InputImage _convertToInputImage(CameraImage image) {
    final allBytes = WriteBuffer();
    for (final plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();
    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: InputImageRotation.rotation0deg,
        format: InputImageFormat.nv21,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _objectDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        alignment: Alignment.center,
        children: [
          if (_cameraController != null &&
              _cameraController!.value.isInitialized)
            CameraPreview(_cameraController!),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.green, width: 3),
              borderRadius: BorderRadius.circular(12),
            ),
            width: 250,
            height: 250,
          ),
          const Positioned(
            bottom: 30,
            child: Text(
              "Center your key inside the frame",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
