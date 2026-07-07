import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../controllers/onboarding_controller.dart';
import '../../../routes/app_pages.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF2052D9),
              Color(0xFF0F8FEA),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [

              /// PAGE CONTENT
              Expanded(
                child: PageView(
                  controller: controller.pageController,
                  onPageChanged: controller.onPageChanged,
                  children: [

                    _buildPageContent(
                      imagePath:
                          'assets/images/onboarding1.jpeg',
                      number: '01',
                      title: 'Risiko Miopia Digital',
                      description:
                          'Terlalu lama menatap layar dapat meningkatkan risiko miopia dan kelelahan mata jangka panjang.',
                    ),

                    _buildPageContent(
                      imagePath:
                          'assets/images/onboarding2.jpeg',
                      number: '02',
                      title: 'Pantau Kesehatan Mata',
                      description:
                          'MyoGuard memantau jarak layar, kedipan mata, pencahayaan, dan kebiasaan digital secara real-time.',
                    ),

                    _buildPageContent(
                      imagePath:
                          'assets/images/onboarding3.jpeg',
                      number: '03',
                      title: 'Dapatkan Saran Pintar',
                      description:
                          'Dapatkan rekomendasi personal berbasis AI untuk menjaga kesehatan mata setiap hari.',
                    ),
                  ],
                ),
              ),

              /// BOTTOM NAVIGATION
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(
                        24,
                        0,
                        24,
                        32,
                    ),

                child: Obx(() {

                  if (
                    controller.currentPage.value == 2
                  ) {

                    return SizedBox(
                      width: double.infinity,
                      height: 58,

                      child: ElevatedButton(
                        onPressed:
                            controller.startApp,

                        style:
                            ElevatedButton.styleFrom(
                          backgroundColor:
                              Colors.white,

                          foregroundColor:
                              const Color(
                                  0xFF2052D9),

                          elevation: 0,

                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                                        18),
                          ),
                        ),

                        child: const Text(
                          'Mulai Sekarang',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  }

                  return Row(
                    children: [

                      TextButton(
                        onPressed: () {

                          final box =
                              GetStorage();

                          box.write(
                            'sudah_onboarding',
                            true,
                          );

                          Get.offAllNamed(
                            Routes.LOGIN,
                          );
                        },

                        child: const Text(
                          'Lewati',

                          style: TextStyle(
                            color:
                                Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ),

                      const Spacer(),

                      Row(
                        children:
                            List.generate(
                          3,
                          (index) =>
                              _buildDot(
                                  index),
                        ),
                      ),

                      const Spacer(),

                      Container(
                        width: 56,
                        height: 56,

                        decoration:
                            BoxDecoration(
                          color:
                              Colors.white,

                          borderRadius:
                              BorderRadius
                                  .circular(
                                      18),
                        ),

                        child: IconButton(
                          onPressed:
                              controller
                                  .nextPage,

                          icon:
                              const Icon(
                            Icons
                                .arrow_forward_rounded,

                            color:
                                Color(
                                    0xFF2052D9),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageContent({
    String? imagePath,
    IconData? icon,
    required String number,
    required String title,
    required String description,
  }) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
              horizontal: 28),

      child: Column(
        mainAxisAlignment:
            MainAxisAlignment.center,

        children: [

          /// IMAGE
          Container(
            width: 280,
            height: 280,

            decoration: BoxDecoration(
              color:
                  Colors.white
                      .withOpacity(
                          0.12),

              borderRadius:
                  BorderRadius
                      .circular(32),

              border: Border.all(
                color:
                    Colors.white
                        .withOpacity(
                            0.25),
              ),
            ),

            child: ClipRRect(
              borderRadius:
                  BorderRadius
                      .circular(32),

              child: imagePath != null
                  ? Image.asset(
                      imagePath,
                      fit:
                          BoxFit.cover,
                    )
                  : Icon(
                      icon,
                      size: 120,
                      color:
                          Colors.white,
                    ),
            ),
          ),

          const SizedBox(
              height: 40),

          /// NUMBER
          Container(
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 18,
              vertical: 8,
            ),

            decoration:
                BoxDecoration(
              color:
                  Colors.white
                      .withOpacity(
                          0.12),

              borderRadius:
                  BorderRadius
                      .circular(
                          30),
            ),

            child: Text(
              number,

              style:
                  const TextStyle(
                color:
                    Colors.white,

                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(
              height: 24),

          /// TITLE
          Text(
            title,

            textAlign:
                TextAlign.center,

            style:
                const TextStyle(
              fontSize: 30,

              fontWeight:
                  FontWeight.bold,

              color:
                  Colors.white,

              height: 1.2,
            ),
          ),

          const SizedBox(
              height: 16),

          /// DESCRIPTION
          Padding(
            padding:
                const EdgeInsets
                    .symmetric(
                        horizontal:
                            12),

            child: Text(
              description,

              textAlign:
                  TextAlign.center,

              style: TextStyle(
                fontSize: 16,

                color:
                    Colors.white
                        .withOpacity(
                            0.92),

                height: 1.8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(
    int index,
  ) {

    final active =
        controller.currentPage
            .value ==
        index;

    return AnimatedContainer(
      duration:
          const Duration(
              milliseconds:
                  300),

      margin:
          const EdgeInsets
              .symmetric(
                  horizontal:
                      5),

      width:
          active
              ? 26
              : 8,

      height: 8,

      decoration:
          BoxDecoration(
        color:
            active
                ? Colors.white
                : Colors.white
                    .withOpacity(
                        0.35),

        borderRadius:
            BorderRadius
                .circular(
                    20),
      ),
    );
  }
}