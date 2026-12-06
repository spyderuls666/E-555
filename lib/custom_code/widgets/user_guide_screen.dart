// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/app_state.dart';
import 'package:go_router/go_router.dart';

class UserGuideScreen extends StatelessWidget {
  const UserGuideScreen({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  static const yellow = Color(0xFFFFE655);
  static const teal = Color(0xFF168575);
  static const lightTeal = Color(0xFFC5E9DF);
  static const cardColor = Color(0xFFF5F5F5);

  // SIMPAN STATUS ONBOARDING
  void markOnboardingSeen() {
    FFAppState().update(() {
      FFAppState().hasSeenOnboarding = true;
    });
  }

  // MULA TUTORIAL
  void startGuide(BuildContext context) {
    markOnboardingSeen();

    GoRouter.of(context).go(
      '/homePage?showTutorial=true',
    );
  }

  // LANGKAU TUTORIAL
  void skipGuide(BuildContext context) {
    markOnboardingSeen();

    GoRouter.of(context).go('/homePage');
  }

  // FEATURE CARD
  Widget featureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(9),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 5,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: lightTeal,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: teal,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.25,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      color: yellow,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20,
          10,
          20,
          20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'E-555',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                TextButton(
                  onPressed: () => skipGuide(context),
                  child: const Text(
                    'Langkau',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // WELCOME ICON
            const Icon(
              Icons.menu_book,
              size: 48,
              color: Colors.black,
            ),

            const SizedBox(height: 14),

            // WELCOME TITLE
            const Text(
              'Selamat Datang E-555!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Urus jualan dan perbelanjaan harian '
              'anda dengan mudah.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.3,
                color: Colors.black,
              ),
            ),

            const SizedBox(height: 18),

            // REKOD SUARA
            featureCard(
              icon: Icons.mic,
              title: 'Rekod Suara',
              description: 'Sebut transaksi anda untuk merekod '
                  'jualan dan modal dengan mudah.',
            ),

            // REKOD MANUAL
            featureCard(
              icon: Icons.assignment_outlined,
              title: 'Rekod Manual',
              description: 'Masukkan maklumat jualan dan modal '
                  'secara manual.',
            ),

            // SEJARAH TRANSAKSI
            featureCard(
              icon: Icons.history,
              title: 'Sejarah Transaksi',
              description: 'Semak dan edit rekod transaksi '
                  'yang telah disimpan.',
            ),

            // LAPORAN KEWANGAN
            featureCard(
              icon: Icons.show_chart,
              title: 'Laporan Kewangan',
              description: 'Lihat jumlah jualan, modal dan '
                  'untung bersih anda.',
            ),

            // TETAPAN PAPARAN
            featureCard(
              icon: Icons.settings,
              title: 'Tetapan Paparan',
              description: 'Laraskan tetapan paparan mengikut '
                  'keselesaan anda.',
            ),

            const SizedBox(height: 8),

            // MULA SEKARANG
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: () => startGuide(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: teal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Mula Sekarang',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
