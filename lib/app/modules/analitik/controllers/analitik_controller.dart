import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:get_storage/get_storage.dart';
import '../../../config/api_config.dart';

class AnalitikController extends GetxController {
  final String baseUrl = ApiConfig.baseUrl;
  final box = GetStorage();

  var isMingguan = true.obs;
  var isLoading = false.obs;

  // --- Ringkasan Stats ---
  var avgDistance = "-- cm".obs;
  var totalScreenTime = "--".obs;
  var complianceScore = "--%".obs;
  var riskStatus = "Memuat...".obs;
  var riskMessage = "Mengambil data analitik...".obs;

  // --- Data Chart ---
  // Line chart: tren skor kepatuhan per hari
  var lineSpots = <FlSpot>[].obs;
  // Line chart kedua: tren kedipan per hari
  var kedipanSpots = <FlSpot>[].obs;
  // Bar chart: durasi screen time per hari (dalam menit)
  var barGroups = <BarChartGroupData>[].obs;

  // Label tanggal untuk sumbu X
  var labelHari = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchDataDariBackend();
  }

  void switchTab(bool mingguan) {
    isMingguan.value = mingguan;
    fetchDataDariBackend();
  }

  // --- GETTER untuk view ---
  List<FlSpot> get lineChartData =>
      lineSpots.isEmpty ? [const FlSpot(0, 0)] : lineSpots;

  List<FlSpot> get kedipanChartData =>
      kedipanSpots.isEmpty ? [const FlSpot(0, 0)] : kedipanSpots;

  List<BarChartGroupData> get barChartData =>
      barGroups.isEmpty ? [_makeBarData(0, 0, false)] : barGroups;

  double get maxBarY {
    if (barGroups.isEmpty) return 120;
    double max = barGroups
        .map((g) => g.barRods.first.toY)
        .fold(0.0, (a, b) => a > b ? a : b);
    return (max * 1.3).clamp(30, 600); // min 30 menit, max 600 menit (10 jam)
  }

  double get maxLineX => lineSpots.isEmpty ? 6 : (lineSpots.length - 1).toDouble();

  BarChartGroupData _makeBarData(int x, double y, bool melebihi) {
    return BarChartGroupData(x: x, barRods: [
      BarChartRodData(
        toY: y,
        gradient: LinearGradient(
          colors: melebihi
              ? [Colors.redAccent, Colors.red.shade700]
              : [Colors.blue.shade300, Colors.blue.shade700],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        width: 18,
        borderRadius: BorderRadius.circular(6),
      )
    ]);
  }

  Future<void> fetchDataDariBackend() async {
    isLoading.value = true;

    final savedUserId = box.read('userId');
    int userId = (savedUserId != null) ? int.tryParse(savedUserId.toString()) ?? 0 : 0;

    if (userId == 0) {
      isLoading.value = false;
      riskStatus.value = "Belum Login";
      riskMessage.value = "Silakan logout dan login ulang.";
      avgDistance.value = "-- cm";
      totalScreenTime.value = "--";
      complianceScore.value = "--%";
      return;
    }

    final period = isMingguan.value ? 'mingguan' : 'bulanan';

    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/analitik/$userId?period=$period'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        var jsonResponse = json.decode(response.body);

        if (jsonResponse['status'] == 'error') {
          _setErrorState(jsonResponse['pesan'] ?? "Gagal mengambil data SQL");
          return;
        }

        List dataSQL = jsonResponse['data'] ?? [];

        if (dataSQL.isEmpty) {
          _setEmptyState();
          return;
        }

        _prosesDataDanUpdateUI(dataSQL, userId);
      } else {
        _setErrorState("Server error: ${response.statusCode}");
      }
    } catch (e) {
      _setErrorState("Koneksi gagal: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void _setEmptyState() {
    lineSpots.value = [];
    kedipanSpots.value = [];
    barGroups.value = [];
    labelHari.value = [];
    avgDistance.value = "0 cm";
    totalScreenTime.value = "0j 0m";
    complianceScore.value = "0%";
    riskStatus.value = "Belum Ada Data";
    riskMessage.value = "Belum ada aktivitas Guard Mode yang terekam. Aktifkan Guard Mode minimal 1 menit.";
  }

  void _setErrorState(String pesan) {
    riskStatus.value = "Error";
    riskMessage.value = pesan;
  }

  Future<void> _prosesDataDanUpdateUI(List dataSQL, int userId) async {
    List<FlSpot> newLineSpots = [];
    List<FlSpot> newKedipanSpots = [];
    List<BarChartGroupData> newBarGroups = [];
    List<String> newLabels = [];

    double totalJarak = 0;
    double totalKedipan = 0;
    int totalMenitScreenTime = 0;
    double totalSkorKepatuhan = 0;

    for (int i = 0; i < dataSQL.length; i++) {
      var item = dataSQL[i];

      double rataJarak = (item['rata_jarak'] as num).toDouble();
      double rataKedipan = (item['rata_kedipan'] as num).toDouble();
      int totalMenit = (item['total_menit_screen_time'] as num).toInt();
      double skorKepatuhan = (item['skor_kepatuhan'] as num).toDouble();

      totalJarak += rataJarak;
      totalKedipan += rataKedipan;
      totalMenitScreenTime += totalMenit;
      totalSkorKepatuhan += skorKepatuhan;

      // Skor kepatuhan 0–100
      newLineSpots.add(FlSpot(i.toDouble(), skorKepatuhan.clamp(0, 100)));

      // Kedipan normal = 15-20 bpm, normalize ke 0-100
      double kedipanNorm = (rataKedipan / 20.0 * 100).clamp(0, 100);
      newKedipanSpots.add(FlSpot(i.toDouble(), kedipanNorm));

      // Bar: total menit screen time per hari
      // Batas 4 jam (240 menit) per hari dianggap berlebih
      bool melebihi = totalMenit > 240;
      newBarGroups.add(_makeBarData(i, totalMenit.toDouble(), melebihi));

      // Label hari singkat dari tanggal
      String tanggal = item['tanggal'] ?? '';
      newLabels.add(_formatTanggalSingkat(tanggal, i));
    }

    lineSpots.value = newLineSpots;
    kedipanSpots.value = newKedipanSpots;
    barGroups.value = newBarGroups;
    labelHari.value = newLabels;

    // --- Hitung Rata-rata ---
    int n = dataSQL.length;
    int avgJarak = n > 0 ? (totalJarak / n).round() : 0;
    double avgSkor = n > 0 ? totalSkorKepatuhan / n : 0;

    int totalJam = totalMenitScreenTime ~/ 60;
    int sisaMenit = totalMenitScreenTime % 60;

    avgDistance.value = "$avgJarak cm";
    totalScreenTime.value = "${totalJam}j ${sisaMenit}m";
    complianceScore.value = "${avgSkor.round()}%";

    // --- Panggil AI Predict Risk ---
    int avgKedipan = n > 0 ? (totalKedipan / n).round() : 0;
    await _fetchPrediksiAI(
      durasiMenit: totalMenitScreenTime,
      avgJarak: avgJarak,
      avgKedipan: avgKedipan,
    );
  }

  String _formatTanggalSingkat(String tanggal, int fallbackIndex) {
    try {
      final dt = DateTime.parse(tanggal);
      const namaHari = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
      return namaHari[dt.weekday % 7];
    } catch (_) {
      const fallback = ['S1', 'S2', 'S3', 'S4', 'S5', 'S6', 'S7',
        'M1', 'M2', 'M3', 'M4', 'M5', 'M6', 'M7', 'M8', 'M9',
        'M10', 'M11', 'M12', 'M13', 'M14', 'M15', 'M16', 'M17',
        'M18', 'M19', 'M20', 'M21', 'M22', 'M23', 'M24', 'M25'];
      return fallbackIndex < fallback.length ? fallback[fallbackIndex] : '$fallbackIndex';
    }
  }

  Future<void> _fetchPrediksiAI({
    required int durasiMenit,
    required int avgJarak,
    required int avgKedipan,
  }) async {
    try {
      final predictResponse = await http.post(
        Uri.parse('$baseUrl/api/predict-risk'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "durasi_layar_menit": durasiMenit,
          "waktu_penggunaan": "Siang",
          "rata_rata_jarak_cm": avgJarak,
          "rata_rata_kedipan_bpm": avgKedipan,
          "total_pelanggaran_jarak": avgJarak < 30 ? 10 : 0,
        }),
      ).timeout(const Duration(seconds: 10));

      if (predictResponse.statusCode == 200) {
        var aiData = json.decode(predictResponse.body);
        riskStatus.value = aiData['prediksi_risiko'] ?? "Aman";
        riskMessage.value = aiData['rekomendasi'] ?? "Pola penggunaan dalam batas wajar.";
      } else {
        riskStatus.value = "Tidak Terbaca";
        riskMessage.value = "Server AI tidak merespons (${predictResponse.statusCode}).";
      }
    } catch (e) {
      riskStatus.value = "Offline";
      riskMessage.value = "Model AI tidak merespons. Periksa koneksi.";
    }
  }
}
