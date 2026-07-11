import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:get/get.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:get_storage/get_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import '../../../config/api_config.dart';

// 🔥 Perhatikan tambahan 'with WidgetsBindingObserver' di sini
class ModeGuardController extends GetxController with WidgetsBindingObserver {
  final String baseUrl = ApiConfig.baseUrl;
  final box = GetStorage();

  // --- VARIABEL UNTUK UI ---
  var isGuardActive = false.obs;
  var distanceValue = 0.obs;
  var blinkRate = 0.obs;
  var sessionTime = "00:00".obs;
  Rx<Color> statusColor = Colors.grey.obs;
  var isCalibrating = false.obs;

  // --- VARIABEL KAMERA & AI ---
  CameraController? cameraController;
  FaceDetector? _faceDetector;
  var isCameraInitialized = false.obs;
  bool _isProcessingFrame = false;

  // --- TIMERS ---
  Timer? _sessionTimer;
  Timer? _patrolTimer;
  int _secondsElapsed = 0;

  // --- LOGIKA SIKLUS AI ---
  int _jumlahKedipanMenitIni = 0;
  bool _isBlinkingState = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance
        .addObserver(this); // 🔥 Daftarkan pemantau siklus minimize/resume
    _initForegroundTask();
    _initFaceDetector();
  }

  void _initFaceDetector() {
    final options = FaceDetectorOptions(
      enableClassification: true, // Wajib untuk baca mata
      performanceMode:
          FaceDetectorMode.fast, // Gunakan mode cepat agar tidak delay
      // Hapus enableTracking agar RAM Poco Pad tidak terbagi
    );
    _faceDetector = FaceDetector(options: options);
  }

  Future<void> _initCamera() async {
    try {
      List<CameraDescription> cameras = await availableCameras();
      CameraDescription frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
      );

      cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup:
            ImageFormatGroup.nv21, // 🔥 Format paling stabil untuk Android
      );

      await cameraController!.initialize();
      isCameraInitialized.value = true;

      await Future.delayed(const Duration(milliseconds: 1000));

      if (!isGuardActive.value) return;

      _jumlahKedipanMenitIni = 0;

      await cameraController!.startImageStream((CameraImage image) {
        if (isGuardActive.value && !_isProcessingFrame) {
          _processCameraImage(image);
        }
      });
    } catch (e) {
      print("❌ Kamera gagal diinisialisasi: $e");
    }
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (image.planes.isEmpty || image.planes[0].bytes.isEmpty) return;

    if (_isProcessingFrame) return;
    _isProcessingFrame = true;

    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final rotation = InputImageRotation.rotation0deg;

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes[0].bytesPerRow,
        ),
      );

      final List<Face> faces = await _faceDetector!.processImage(inputImage);

      if (faces.isNotEmpty) {
        Face face = faces.first;

        // 1. Hitung Jarak
        // 1. Deteksi otomatis posisi tablet (Portrait atau Landscape)
        bool isPortrait = Get.height > Get.width;

        // 2. Pilih Konstanta Ajaib berdasarkan posisi
        // Menggunakan 4860 untuk Portrait, dan 4240 hasil rasio untuk Landscape
        double konstanta = isPortrait ? 4860.0 : 4240.0;

        // 3. Hitung Jarak Jitu
        double faceWidth = face.boundingBox.width;
        int estimatedDistance = (konstanta / faceWidth).round();

        // 4. Batas wajar agar angka tidak lompat ekstrem saat wajah keluar frame
        if (estimatedDistance < 10) estimatedDistance = 10;
        if (estimatedDistance > 150) estimatedDistance = 150;

        distanceValue.value = estimatedDistance;

        // 2. Hitung Kedipan (Versi Kalibrasi)
        if (face.leftEyeOpenProbability != null &&
            face.rightEyeOpenProbability != null) {
          // 🔥 NYALAKAN PRINT INI SEMENTARA UNTUK MELIHAT ANGKA ASLI DI TERMINAL
          print(
              "👁️ Buka Mata -> Kiri: ${face.leftEyeOpenProbability!.toStringAsFixed(2)} | Kanan: ${face.rightEyeOpenProbability!.toStringAsFixed(2)}");

          // Longgarkan threshold ke 0.6 (60% tertutup sudah dihitung kedip)
          bool mataTertutup = face.leftEyeOpenProbability! < 0.6 &&
              face.rightEyeOpenProbability! < 0.6;

          if (mataTertutup) {
            if (!_isBlinkingState) {
              _jumlahKedipanMenitIni++;
              blinkRate.value++;
              _isBlinkingState = true;
              print(
                  "✅ KEDIPAN MASUK! Menit ini: $_jumlahKedipanMenitIni, Sesi: ${blinkRate.value}");
            }
          } else {
            _isBlinkingState = false;
          }
        } else {
          print("⚠️ AI Buta: Mata tidak terbaca oleh sensor");
        }

        int safeThreshold = box.read('safe_distance') ?? 35;
        if (estimatedDistance < (safeThreshold - 5)) {
          statusColor.value = Colors.red;
        } else if (estimatedDistance < safeThreshold) {
          statusColor.value = Colors.orange;
        } else {
          statusColor.value = Colors.green;
        }
      } else {
        distanceValue.value = 0;
        statusColor.value = Colors.grey;
      }
    } catch (e) {
      print("Error AI: $e");
    } finally {
      _isProcessingFrame = false;
    }
  }

  void _startPatrolLoop() {
    _patrolTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (isGuardActive.value) {
        // Kirim data jarak saat ini dan jumlah kedipan aktual dalam 1 menit terakhir
        _sendDataToFlaskBackend(distanceValue.value, _jumlahKedipanMenitIni);

        // Reset hitungan menit ini untuk memulai siklus baru
        _jumlahKedipanMenitIni = 0;
      }
    });
  }

  Future<void> _sendDataToFlaskBackend(int jarak, int rateKedipan) async {
    int userId = box.read('userId') ?? 0;
    if (userId == 0) {
      print("⚠️ [GUARD SYNC] Lewati: userId = 0 (belum login)");
      return;
    }

    try {
      print("📤 [GUARD SYNC] Kirim data → user_id=$userId, jarak=$jarak cm, kedipan=$rateKedipan bpm");
      var url = Uri.parse('$baseUrl/api/guard-mode/evaluate');
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "user_id": userId,
          "jarak_cm": jarak,
          "kedipan_per_menit": rateKedipan,
        }),
      );
      if (response.statusCode == 200) {
        print("✅ [GUARD SYNC] Data berhasil masuk ke Neon!");
      } else {
        print("🔴 [GUARD SYNC ERROR] Status ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      print("🔴 [GUARD SYNC] Gagal sync backend: $e");
    }
  }

  Future<void> toggleGuardMode() async {
    bool isOverlayGranted = await FlutterOverlayWindow.isPermissionGranted();
    if (!isOverlayGranted) {
      bool? reqOverlay = await FlutterOverlayWindow.requestPermission();
      if (reqOverlay != true) return;
    }

    if (await FlutterForegroundTask.checkNotificationPermission() !=
        NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    if (!isGuardActive.value) {
      isGuardActive.value = true;
      blinkRate.value = 0;
      _jumlahKedipanMenitIni = 0;

      await FlutterOverlayWindow.showOverlay(
        enableDrag: true,
        overlayTitle: "MyoGuard AI",
        overlayContent: "Memantau kesehatan mata...",
        flag: OverlayFlag.defaultFlag,
        alignment: OverlayAlignment.topRight,
        width: 300,
        height: 300,
      );

      await Future.delayed(const Duration(milliseconds: 500));
      await _initCamera();

      FlutterForegroundTask.startService(
        notificationTitle: 'MyoGuard Sedang Aktif',
        notificationText: 'Menjaga kesehatan mata Anda...',
      );

      _startSessionTimer();
      _startPatrolLoop();

      Get.snackbar("Mode Guard Aktif", "Kamera dan Pemantau AI berjalan.",
          backgroundColor: Colors.green, colorText: Colors.white);
    } else {
      isGuardActive.value = false;
      _stopSessionTimer();
      _patrolTimer?.cancel();

      await FlutterOverlayWindow.closeOverlay();

      if (cameraController != null) {
        try {
          await cameraController!.stopImageStream();
        } catch (_) {}

        await Future.delayed(const Duration(milliseconds: 200));
        await cameraController!.dispose();
        cameraController = null;
        isCameraInitialized.value = false;
      }

      await FlutterForegroundTask.stopService();

      distanceValue.value = 0;
      blinkRate.value = 0;
      statusColor.value = Colors.grey;

      Get.snackbar("Mode Guard Nonaktif", "Sistem pemantauan dihentikan.",
          backgroundColor: Colors.orange, colorText: Colors.white);
    }
  }

  // 🔥 FUNGSI SIKLUS HIDUP (Aplikasi di-minimize / dibuka kembali)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? cameraController =
        this.cameraController; // Ganti dengan nama variabel controllermu

    // Jika kamera belum terinisialisasi, abaikan
    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      // ⏸️ APLIKASI DI-MINIMIZE
      print(
          "⏸️ [LIFECYCLE] Aplikasi di-minimize, mematikan kamera sepenuhnya.");

      // 1. Hentikan stream jika sedang berjalan
      if (cameraController.value.isStreamingImages) {
        cameraController.stopImageStream();
      }

      // 2. WAJIB: Dispose kamera agar memori di Android benar-benar bersih
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      // ▶️ APLIKASI DIBUKA KEMBALI
      print("▶️ [LIFECYCLE] Aplikasi dibuka, inisialisasi ulang kamera...");

      // 3. Panggil ulang fungsi inisialisasi kamera dari awal
      // Ganti 'initCamera()' dengan nama fungsi yang kamu pakai untuk menyalakan kamera pertama kali
      _initCamera();
    }
  }

  // --- UTILITY & STOPWATCH LAYER ---
  void _initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'myoguard_service',
        channelName: 'MyoGuard Background Service',
        channelDescription: 'Melindungi mata Anda di latar belakang.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        iconData: const NotificationIconData(
          resType: ResourceType.mipmap,
          resPrefix: ResourcePrefix.ic,
          name: 'launcher',
        ),
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: const ForegroundTaskOptions(
        interval: 5000,
        isOnceEvent: false,
        autoRunOnBoot: true,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  void _startSessionTimer() {
    _secondsElapsed = 0;
    sessionTime.value = "00:00";
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _secondsElapsed++;
      int minutes = _secondsElapsed ~/ 60;
      int seconds = _secondsElapsed % 60;
      sessionTime.value =
          "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
    });
  }

  void _stopSessionTimer() {
    _sessionTimer?.cancel();
    sessionTime.value = "00:00";
  }

  Future<void> calibrateDistance() async {
    // 1. Set status kalibrasi aktif agar camera stream tidak return early
    isCalibrating.value = true;

    // 2. Reset nilai jarak saat ini agar mendapat nilai yang fresh
    distanceValue.value = 0;

    // 3. Tampilkan dialog loading untuk memberi feedback visual premium kepada user
    Get.dialog(
      const Center(
        child: Card(
          margin: EdgeInsets.symmetric(horizontal: 40),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2052D9)),
                ),
                SizedBox(height: 16),
                Text(
                  "Sedang Mendeteksi Wajah...",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87),
                ),
                SizedBox(height: 6),
                Text(
                  "Mohon posisikan wajah Anda di depan kamera dan tunggu sebentar.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false,
    );

    // 4. Tunggu maksimal 3 detik sampai wajah terdeteksi (distanceValue > 0)
    int retries = 30; // 30 kali loop * 100ms = 3000ms (3 detik)
    while (retries > 0 && distanceValue.value == 0) {
      await Future.delayed(const Duration(milliseconds: 100));
      retries--;
    }

    // 5. Tutup dialog loading
    if (Get.isDialogOpen ?? false) {
      Get.back();
    }

    // 6. Matikan status kalibrasi agar kembali ke siklus hemat baterai normal
    isCalibrating.value = false;

    // 7. Simpan nilai jika berhasil terdeteksi, atau tampilkan pesan gagal
    if (distanceValue.value > 0) {
      box.write('safe_distance', distanceValue.value);
      Get.snackbar(
        "Kalibrasi Berhasil",
        "Jarak aman Anda: ${distanceValue.value} cm",
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 3),
      );
    } else {
      Get.snackbar(
        "Kalibrasi Gagal",
        "Wajah tidak terdeteksi. Pastikan pencahayaan cukup dan wajah terlihat jelas di kamera.",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 4),
      );
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this); // 🔥 Hapus pemantau siklus
    _sessionTimer?.cancel();
    _patrolTimer?.cancel();
    _faceDetector?.close();
    cameraController?.dispose();
    super.onClose();
  }
}
