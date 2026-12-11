// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart' hide RepeatMode;
import '/data/e555_contrast.dart';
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

  static Color get yellow => E555Contrast.background;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Rebuild when high contrast changes.
    return Container(
      width: width ?? double.infinity,
      height: (height ?? 66) + 30 * (MediaQuery.textScalerOf(context).scale(16) / 16 - 1).clamp(0.0, 4.0).toDouble(),
      color: E555Contrast.whiteSurface,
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
          color: isActive ? E555Contrast.accent : E555Contrast.whiteSurface,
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
                    color: isActive && E555Contrast.dark ? const Color(0xFF171717) : E555Contrast.text,
                  ),
                  const SizedBox(height: 4),
                  Flexible(child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: E555Contrast.enabled && isActive ? FontWeight.w800 : FontWeight.w500,
                      color: isActive && E555Contrast.dark ? const Color(0xFF171717) : E555Contrast.text,
                    ),
                  )),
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
