import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:get_storage/get_storage.dart';
import '../../../routes/app_pages.dart';
import '../../profil/controllers/profil_controller.dart';
import '../../home/controllers/home_controller.dart';
import '../../../config/api_config.dart';

class OtpController extends GetxController {
  final String baseUrl = ApiConfig.baseUrl;
  final box = GetStorage();

  final email = ''.obs;
  var isLoading = false.obs;
  var secondsRemaining = 60.obs;
  var canResend = false.obs;
  Timer? _timer;

  final List<TextEditingController> otpControllers =
      List.generate(6, (index) => TextEditingController());
  final List<FocusNode> focusNodes = List.generate(6, (index) => FocusNode());

  @override
  void onInit() {
    super.onInit();
    email.value = Get.arguments?['email'] ?? '';
    startTimer();
  }

  void startTimer() {
    secondsRemaining.value = 60;
    canResend.value = false;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsRemaining.value > 0) {
        secondsRemaining.value--;
      } else {
        canResend.value = true;
        _timer?.cancel();
      }
    });
  }

  Future<void> resendOtp() async {
    if (!canResend.value) return;

    isLoading.value = true;
    try {
      var url = Uri.parse('$baseUrl/api/resend-otp');
      var response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email.value}),
      );

      var data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        Get.snackbar(
          "Sukses",
          "Kode OTP baru telah dikirim ke email kamu",
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
        startTimer();
      } else {
        Get.snackbar(
          "Gagal",
          data['message'] ?? "Gagal mengirim ulang OTP",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      Get.snackbar(
        "Error",
        "Tidak dapat terhubung ke server",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> verifyOtp() async {
    String code = otpControllers.map((c) => c.text.trim()).join();
    if (code.length < 6) {
      Get.snackbar(
        "Peringatan",
        "Silakan masukkan 6 digit kode OTP secara lengkap",
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    isLoading.value = true;
    try {
      var url = Uri.parse('$baseUrl/api/verify-otp');
      var response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email.value, "otp": code}),
      );

      var data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['status'] == 'success') {
        // Simpan data ke GetStorage
        box.write('userId', data['user_id']);
        box.write('nama', data['nama']);
        box.write('email', data['email']);
        box.write('token', data['token']);
        box.write('login_method', 'email');

        // Masukkan data dari database jika ada
        box.write('tanggal_lahir', data['tanggal_lahir'] ?? '');
        box.write('umur', data['umur'] ?? 0);
        box.write('pekerjaan', data['pekerjaan'] ?? '');
        box.write('status_kacamata', data['status_kacamata'] ?? false);
        box.write('lama_berkacamata', data['lama_berkacamata'] ?? '');
        box.write('sph', data['sph'] ?? 0.0);
        box.write('cyl', data['cyl'] ?? 0.0);

        // Pasang pemicu refresh data ProfilView utama secara realtime
        if (Get.isRegistered<ProfilController>()) {
          Get.find<ProfilController>().loadUserData();
        } else {
          final profilController = Get.put(ProfilController());
          profilController.loadUserData();
        }

        // Pasang pemicu refresh sapaan nama di Beranda secara realtime
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().loadHomeData();
        } else {
          final homeController = Get.put(HomeController());
          homeController.loadHomeData();
        }

        Get.snackbar(
          "Sukses",
          "Verifikasi OTP berhasil, selamat datang!",
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );

        Get.offAllNamed(Routes.MAIN);
      } else {
        Get.snackbar(
          "Gagal",
          data['message'] ?? "Kode OTP salah atau kadaluarsa",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      Get.snackbar(
        "Error",
        "Tidak dapat terhubung ke server",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    for (var c in otpControllers) {
      c.dispose();
    }
    for (var node in focusNodes) {
      node.dispose();
    }
    super.onClose();
  }
}
