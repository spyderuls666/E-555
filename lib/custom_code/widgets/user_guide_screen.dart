// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart' hide RepeatMode;
import '/data/e555_contrast.dart';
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

  static Color get yellow => E555Contrast.background;
  static Color get teal => E555Contrast.resolve(const Color(0xFF168575), const Color(0xFF00574C), const Color(0xFF99F6E4));
  static Color get lightTeal => E555Contrast.dark ? const Color(0xFF164E45) : const Color(0xFFC5E9DF);
  static Color get cardColor => E555Contrast.surface;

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
        border: E555Contrast.cardBorder,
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
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: E555Contrast.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.25,
                    color: E555Contrast.secondaryText,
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
    Theme.of(context); // Rebuild when high contrast changes.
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
                Text(
                  'E-555',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: E555Contrast.text,
                  ),
                ),
                TextButton(
                  onPressed: () => skipGuide(context),
                  child:  Text(
                    'Langkau',
                    style: TextStyle(
                      fontSize: 14,
                      color: E555Contrast.muted,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // WELCOME ICON
            Icon(
              Icons.menu_book,
              size: 48,
              color: E555Contrast.text,
            ),

            const SizedBox(height: 14),

            // WELCOME TITLE
            Text(
              'Selamat Datang E-555!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: E555Contrast.text,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Urus jualan dan perbelanjaan harian '
              'anda dengan mudah.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.3,
                color: E555Contrast.text,
              ),
            ),

            const SizedBox(height: 18),

            // REKOD SUARA
            featureCard(
              icon: Icons.mic,
              title: 'Rekod Suara',
              description: 'Sebut transaksi anda untuk merekod '
                  'jualan dan modal. Contoh: Jual nasi lemak tiga bungkus sembilan ringgit tunai. Semak nama, kuantiti, jumlah dan bayaran sebelum SIMPAN. Jika tersalah, tekan Edit.',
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

            featureCard(icon: Icons.person_outline, title: 'Profil Pengguna', description: 'Nama panggilan adalah pilihan. Tambah, tukar atau padam nama di Tetapan > Profil Pengguna tanpa mengubah rekod kewangan. Jika tiada nama, halaman Utama memaparkan Selamat Datang!'),
            featureCard(icon: Icons.notifications_active_outlined, title: 'Peringatan Tutup Kedai', description: 'Pilih masa harian dan benarkan notifikasi serta peringatan tepat masa dalam Android. Jika tidak dibenarkan, peringatan biasa mungkin lewat.'),
            featureCard(icon: Icons.save_outlined, title: 'Simpan Draf Automatik', description: 'Aktifkan di Tetapan untuk pulihkan borang manual dan draf suara yang sudah diproses. Draf tidak dikira sebagai jualan atau modal sehingga disahkan.'),
            featureCard(icon: Icons.folder_open, title: 'Sandaran & Pemulihan', description: 'Eksport JSON untuk sandaran rekod. Pemulihan menggantikan rekod semasa, bukan menggabungkan. Simpan sandaran di tempat selamat.'),
            featureCard(icon: Icons.picture_as_pdf, title: 'Export PDF', description: 'Pilih laporan Harian, Mingguan atau Bulanan dan tekan muat turun PDF. Semua fungsi rekod utama boleh digunakan tanpa internet.'),
            const SizedBox(height: 8),

            // MULA SEKARANG
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: () => startGuide(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: E555Contrast.dark ? const Color(0xFF115E59) : teal,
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
