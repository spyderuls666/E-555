// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:go_router/go_router.dart';

class E555NavBar extends StatelessWidget {
  const E555NavBar({
    super.key,
    this.width,
    this.height,
    required this.activeIndex,
  });

  final double? width;
  final double? height;
  final int activeIndex;

  static const Color yellow = Color(0xFFFFE655);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height ?? 66,
      color: Colors.white,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _navItem(
            context,
            index: 0,
            label: 'Utama',
            icon: Icons.home_outlined,
            route: '/homePage',
          ),
          _navItem(
            context,
            index: 1,
            label: 'Laporan',
            icon: Icons.ssid_chart,
            route: '/laporanPage',
          ),
          _navItem(
            context,
            index: 2,
            label: 'Sejarah',
            icon: Icons.history_edu,
            route: '/sejarahPage',
          ),
          _navItem(
            context,
            index: 3,
            label: 'Tetapan',
            icon: Icons.settings_outlined,
            route: '/tetapanPage',
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    BuildContext context, {
    required int index,
    required String label,
    required IconData icon,
    required String route,
  }) {
    final bool isActive = activeIndex == index;

    return Expanded(
      child: Semantics(
        selected: isActive,
        button: true,
        child: Material(
          color: isActive ? yellow : Colors.white,
          child: InkWell(
            onTap: () {
              if (!isActive) {
                GoRouter.of(context).go(route);
              }
            },
            child: Padding(
              padding: const EdgeInsets.only(
                top: 6,
                bottom: 2,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 26,
                    color: Colors.black,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Set your widget name, define your parameter, and then add the
// boilerplate code using the `</>` button on the right!
