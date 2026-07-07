import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/home_controller.dart';
import '../../edukasi/controllers/edukasi_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final edukasiC = Get.put(EdukasiController());

    return Obx(
      () => Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF2052D9),
                Color(0xFF6A11CB),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // HEADER
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hi, ${controller.userName.value}!',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight:
                                    FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),

                            const SizedBox(height: 4),

                            const Text(
                              'Jaga kesehatan matamu hari ini!',
                              style: TextStyle(
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        onPressed: () {},
                        icon: const Icon(
                          Icons.notifications_none_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),

                // CONTENT
                Expanded(
                  child: SingleChildScrollView(
                    physics:
                        const BouncingScrollPhysics(),

                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [

                        const SizedBox(
                          height: 20,
                        ),

                        _buildEdukasiCarousel(
                          edukasiC,
                        ),

                        const SizedBox(
                          height: 30,
                        ),

                        _buildDashboardDummy(),

                        const SizedBox(
                          height: 120,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =====================
  // CAROUSEL EDUKASI
  // =====================

  Widget _buildEdukasiCarousel(
    EdukasiController edukasiC,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        const Padding(
          padding:
              EdgeInsets.symmetric(
            horizontal: 24,
          ),

          child: Text(
            "Info Kesehatan Mata",

            style: TextStyle(
              fontSize: 18,
              fontWeight:
                  FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),

        const SizedBox(
          height: 16,
        ),

        SizedBox(
          height: 170,

          child: Obx(() {
            var data =
                edukasiC.listArtikel;

            if (data.isEmpty) {
              return const Center(
                child: Text(
                  "Belum ada artikel",
                  style: TextStyle(
                    color:
                        Colors.white,
                  ),
                ),
              );
            }

            return ListView.builder(
              scrollDirection:
                  Axis.horizontal,

              padding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
              ),

              itemCount:
                  data.length,

              itemBuilder:
                  (context, index) {
                final artikel =
                    data[index];

                return _buildCardEdukasi(
                  judul:
                      artikel[
                              'judul'] ??
                          '',

                  deskripsi:
                      artikel[
                              'deskripsi'] ??
                          '',

                  onTap: () {
                    _showDetailArtikel(
                      artikel[
                              'judul'] ??
                          '',

                      artikel[
                              'deskripsi'] ??
                          '',
                    );
                  },
                );
              },
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCardEdukasi({
    required String judul,
    required String deskripsi,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 8,
      ),

      child: SizedBox(
        width: 250,

        child: GestureDetector(
          behavior:
              HitTestBehavior.opaque,

          onTap: onTap,

          child: Container(
            padding:
                const EdgeInsets.all(
                    16),

            decoration:
                BoxDecoration(
              color:
                  Colors.white
                      .withAlpha(
                          20),

              borderRadius:
                  BorderRadius
                      .circular(
                          20),

              border: Border.all(
                color:
                    Colors.white
                        .withAlpha(
                            50),

                width: 1.5,
              ),
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,

              children: [

                Container(
                  padding:
                      const EdgeInsets
                          .all(
                              10),

                  decoration:
                      BoxDecoration(
                    color:
                        Colors
                            .white
                            .withAlpha(
                                40),

                    borderRadius:
                        BorderRadius
                            .circular(
                                12),
                  ),

                  child:
                      const Icon(
                    Icons
                        .menu_book_rounded,

                    color:
                        Colors
                            .white,
                  ),
                ),

                const Spacer(),

                Text(
                  judul,

                  maxLines: 2,

                  overflow:
                      TextOverflow
                          .ellipsis,

                  style:
                      const TextStyle(
                    fontSize: 14,

                    fontWeight:
                        FontWeight
                            .bold,

                    color:
                        Colors
                            .white,
                  ),
                ),

                const SizedBox(
                  height: 10,
                ),

                Row(
                  children: [

                    Text(
                      "Baca selengkapnya",

                      style:
                          TextStyle(
                        color:
                            Colors
                                    .blue[
                                100],

                        fontWeight:
                            FontWeight
                                .w600,
                      ),
                    ),

                    const SizedBox(
                      width: 6,
                    ),

                    Icon(
                      Icons
                          .arrow_forward_rounded,

                      color:
                          Colors
                                  .blue[
                              100],

                      size: 16,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =====================
  // DASHBOARD
  // =====================

  Widget _buildDashboardDummy() {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 24,
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          const Text(
            "Dashboard Interaktif",

            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 18,
          ),

          GridView.count(
            crossAxisCount: 2,

            shrinkWrap: true,

            physics:
                const NeverScrollableScrollPhysics(),

            crossAxisSpacing: 14,

            mainAxisSpacing: 14,

            childAspectRatio:
                1.25,

            children: [

              _dashboardCard(
                Icons.remove_red_eye,
                "Screen Time",
                "4 Jam",
              ),

              _dashboardCard(
                Icons.bedtime,
                "Istirahat",
                "3x",
              ),

              _dashboardCard(
                Icons.visibility,
                "Kesehatan",
                "92%",
              ),

              _dashboardCard(
                Icons.calendar_today,
                "Hari Ini",
                "Aktif",
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dashboardCard(
    IconData icon,
    String title,
    String value,
  ) {
    return Container(
      padding:
          const EdgeInsets.all(
              18),

      decoration:
          BoxDecoration(
        color:
            Colors.white
                .withAlpha(20),

        borderRadius:
            BorderRadius.circular(
                22),

        border: Border.all(
          color:
              Colors.white
                  .withAlpha(
                      40),
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,

        children: [

          Icon(
            icon,
            color: Colors.white,
          ),

          const Spacer(),

          Text(
            value,

            style:
                const TextStyle(
              color:
                  Colors.white,

              fontSize: 22,

              fontWeight:
                  FontWeight.bold,
            ),
          ),

          Text(
            title,

            style:
                const TextStyle(
              color:
                  Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  // =====================
  // DETAIL ARTIKEL
  // =====================

  void _showDetailArtikel(
    String judul,
    String deskripsi,
  ) {
    Get.bottomSheet(
      Container(
        height:
            Get.height * 0.6,

        padding:
            const EdgeInsets.all(
                24),

        decoration:
            const BoxDecoration(
          color: Colors.white,

          borderRadius:
              BorderRadius.vertical(
            top:
                Radius.circular(
                    30),
          ),
        ),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment
                  .start,

          children: [

            Center(
              child: Container(
                width: 40,
                height: 4,

                color:
                    Colors.grey[300],
              ),
            ),

            const SizedBox(
              height: 20,
            ),

            Text(
              judul,

              style:
                  const TextStyle(
                fontSize: 20,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 15,
            ),

            Expanded(
              child:
                  SingleChildScrollView(
                child: Text(
                  deskripsi,

                  style:
                      const TextStyle(
                    fontSize: 16,

                    color:
                        Colors
                            .black87,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      isScrollControlled:
          true,
    );
  }
}