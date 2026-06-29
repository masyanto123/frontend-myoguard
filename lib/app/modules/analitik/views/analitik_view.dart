import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../controllers/analitik_controller.dart';


class AnalitikView extends GetView<AnalitikController> {
  const AnalitikView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Inisialisasi controller jika belum
    Get.put(AnalitikController());

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Analitik Kesehatan Mata', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTabFilter(),
            const SizedBox(height: 20),
            _buildAICard(),
            const SizedBox(height: 20),
            _buildQuickStats(),
            const SizedBox(height: 24),
            _buildLineChartSection(),
            const SizedBox(height: 24),
            _buildBarChartSection(),
            const SizedBox(height: 40), // Spasi bawah
          ],
        ),
      ),
    );
  }

  Widget _buildTabFilter() {
    return Obx(() => Container(
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => controller.switchTab(true),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: controller.isMingguan.value ? Colors.blue : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Text("Mingguan", style: TextStyle(
                    color: controller.isMingguan.value ? Colors.white : Colors.black54,
                    fontWeight: FontWeight.bold,
                  )),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => controller.switchTab(false),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: !controller.isMingguan.value ? Colors.blue : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Text("Bulanan", style: TextStyle(
                    color: !controller.isMingguan.value ? Colors.white : Colors.black54,
                    fontWeight: FontWeight.bold,
                  )),
                ),
              ),
            ),
          ),
        ],
      ),
    ));
  }

  Widget _buildAICard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE3F2FD), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.blue.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5)),
        ],
        border: Border.all(color: Colors.blue.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.smart_toy_rounded, color: Colors.blue, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(() => Text(
      "Prediksi AI: ${controller.riskStatus.value}",
      style: const TextStyle(
        fontWeight: FontWeight.bold, 
        fontSize: 16, 
        color: Colors.blue, // Gunakan Colors.blue atau Colors.blueAccent jika blue87 tidak terbaca
                ), // Kurung tutup TextStyle yang benar
              )), // Kurung tutup Text dan Obx yang benar
                const SizedBox(height: 4),
                Obx(() => Text(
                  controller.riskMessage.value,
                  style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.4),
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _statBox("Rata Jarak", controller.avgDistance, Icons.visibility),
        _statBox("Screen Time", controller.totalScreenTime, Icons.timer),
        _statBox("Skor Patuh", controller.complianceScore, Icons.verified_user),
      ],
    );
  }

  Widget _statBox(String title, RxString value, IconData icon) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5)],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.blueGrey, size: 24),
            const SizedBox(height: 8),
            Obx(() => Text(value.value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 11, color: Colors.black54), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildLineChartSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Tren Kepatuhan Jarak & Kedipan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: Obx(() {
              // 1. Buat Widget Grafiknya
              Widget chartWidget = LineChart(
                LineChartData(
                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (controller.isMingguan.value) {
                            const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
                            if (value.toInt() >= 0 && value.toInt() < days.length) {
                              return Padding(padding: const EdgeInsets.only(top: 8), child: Text(days[value.toInt()], style: const TextStyle(fontSize: 11)));
                            }
                          } else {
                            if (value.toInt() % 5 == 0) {
                              return Padding(padding: const EdgeInsets.only(top: 8), child: Text('${value.toInt() + 1}', style: const TextStyle(fontSize: 10)));
                            }
                          }
                          return const Text('');
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  // Sesuaikan batas maksimal grafik (6 untuk mingguan, sesuai jumlah data untuk bulanan)
                  maxX: controller.isMingguan.value ? 6 : (controller.lineSpots.length > 1 ? controller.lineSpots.length.toDouble() - 1 : 29),
                  minY: 0,
                  maxY: 100,
                  lineBarsData: [
                    LineChartBarData(
                      spots: controller.lineChartData,
                      isCurved: true,
                      color: Colors.blue,
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true), 
                      belowBarData: BarAreaData(show: true, color: Colors.blue.withOpacity(0.1)),
                    ),
                  ],
                ),
              );

              // 2. Tentukan Lebar Area (Fleksibel)
              double chartWidth = controller.isMingguan.value ? double.infinity : (controller.lineSpots.length * 30.0).clamp(400.0, 1500.0);

              // 3. Pasang Scroll Horizontal jika Bulanan
              return controller.isMingguan.value 
                ? chartWidget 
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(width: chartWidth, child: chartWidget),
                  );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Durasi Screen Time (Jam)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: Obx(() {
              Widget chartWidget = BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 12,
                  barTouchData: BarTouchData(enabled: true), 
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (controller.isMingguan.value) {
                            const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
                            if (value.toInt() >= 0 && value.toInt() < days.length) {
                              return Padding(padding: const EdgeInsets.only(top: 8), child: Text(days[value.toInt()], style: const TextStyle(fontSize: 11)));
                            }
                          } else {
                            if (value.toInt() % 5 == 0) {
                              return Padding(padding: const EdgeInsets.only(top: 8), child: Text('${value.toInt() + 1}', style: const TextStyle(fontSize: 10)));
                            }
                          }
                          return const Text('');
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: controller.barChartData,
                ),
              );

              // 2. Tentukan Lebar Area (Fleksibel berdasarkan jumlah data)
              double chartWidth = controller.isMingguan.value ? double.infinity : (controller.barGroups.length * 35.0).clamp(400.0, 1500.0);

              // 3. Pasang Scroll Horizontal jika Bulanan
              return controller.isMingguan.value 
                ? chartWidget 
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(width: chartWidth, child: chartWidget),
                  );
            }),
          ),
        ],
      ),
    );
  }
}