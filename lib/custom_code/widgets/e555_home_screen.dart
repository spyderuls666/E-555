// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart' hide RepeatMode;
import '/data/e555_contrast.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:async';
import '/app_state.dart';
import '/data/e555_preferences.dart';
import 'package:go_router/go_router.dart';

class E555HomeScreen extends StatefulWidget {
  const E555HomeScreen({
    super.key,
    this.width,
    this.height,
    this.startTutorial,
  });

  final double? width;
  final double? height;
  final bool? startTutorial;

  @override
  State<E555HomeScreen> createState() => _E555HomeScreenState();
}

class _E555HomeScreenState extends State<E555HomeScreen> {
  static Color get yellow => E555Contrast.background;
  static const turquoise = Color(0xFF20DCC0);
  static const blue = Color(0xFF123A98);
  static Color get grey => E555Contrast.mic;
  static Color get green => E555Contrast.green;

  final LayerLink manualLink = LayerLink();
  final LayerLink voiceLink = LayerLink();
  final LayerLink navLink = LayerLink();

  final GlobalKey manualKey = GlobalKey();
  final GlobalKey voiceKey = GlobalKey();

  int tutorialStep = 0;

  bool showSuccessNotification = false;
  Timer? notificationTimer;

  @override
  void initState() {
    super.initState();

    tutorialStep = widget.startTutorial == true ? 1 : 0;
    E555Preferences.instance.addListener(_profileChanged);

    WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        if (!mounted) return;

        scrollToTarget();
        checkSuccessNotification();
      },
    );
  }

  @override
  void didUpdateWidget(
    covariant E555HomeScreen oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (widget.startTutorial != oldWidget.startTutorial) {
      tutorialStep = widget.startTutorial == true ? 1 : 0;

      WidgetsBinding.instance.addPostFrameCallback(
        (_) {
          if (mounted) scrollToTarget();
        },
      );
    }
  }

  void _profileChanged() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    E555Preferences.instance.removeListener(_profileChanged);
    notificationTimer?.cancel();
    super.dispose();
  }

  // SUCCESS NOTIFICATION

  void checkSuccessNotification() {
    if (!mounted) return;

    if (FFAppState().showTransactionSuccess) {
      setState(() {
        showSuccessNotification = true;
      });

      // Reset supaya notifikasi tidak berulang.
      FFAppState().update(() {
        FFAppState().showTransactionSuccess = false;
      });

      notificationTimer?.cancel();

      notificationTimer = Timer(
        const Duration(seconds: 6),
        () {
          if (mounted) {
            setState(() {
              showSuccessNotification = false;
            });
          }
        },
      );
    }
  }

  void closeSuccessNotification() {
    notificationTimer?.cancel();

    setState(() {
      showSuccessNotification = false;
    });
  }

  Widget successNotification() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        12,
        4,
        12,
        10,
      ),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: E555Contrast.whiteSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: green,
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Icon(
            Icons.check_circle,
            color: green,
            size: 28,
          ),
          const SizedBox(width: 10),
           Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transaksi berjaya disimpan!',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: green,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Rekod boleh disemak atau diedit '
                  'di Sejarah.',
                  style: TextStyle(
                    fontSize: 12,
                    color: E555Contrast.secondaryText,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: closeSuccessNotification,
            tooltip: 'Tutup notifikasi',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 32,
              minHeight: 32,
            ),
            icon:  Icon(
              Icons.close,
              size: 20,
              color: E555Contrast.muted,
            ),
          ),
        ],
      ),
    );
  }

  // NAVIGATION

  void navigate(String route) {
    GoRouter.of(context).go(route);
  }

  void openGuide() {
    navigate('/panduanPage');
  }

  // INTERACTIVE TUTORIAL

  void finishGuide() {
    setState(() {
      tutorialStep = 0;
    });

    if (widget.startTutorial == true) {
      navigate('/homePage');
    }
  }

  void skipGuide() {
    finishGuide();
  }

  void nextGuide() {
    if (tutorialStep == 3) {
      finishGuide();
      return;
    }

    setState(() {
      tutorialStep++;
    });

    WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        if (mounted) scrollToTarget();
      },
    );
  }

  void scrollToTarget() {
    final targetContext = tutorialStep == 1
        ? manualKey.currentContext
        : tutorialStep == 2
            ? voiceKey.currentContext
            : null;

    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 200),
        alignment: 0.35,
      );
    }
  }

  // TARIKH AUTOMATIK

  String currentDate() {
    final now = DateTime.now();

    const months = [
      'Januari',
      'Februari',
      'Mac',
      'April',
      'Mei',
      'Jun',
      'Julai',
      'Ogos',
      'September',
      'Oktober',
      'November',
      'Disember',
    ];

    return '${now.day} '
        '${months[now.month - 1]} '
        '${now.year}';
  }

  // TURQUOISE HIGHLIGHT

  Widget highlighted({
    required Widget child,
    required bool active,
    double radius = 8,
  }) {
    return Stack(
      children: [
        child,
        if (active)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: turquoise,
                    width: 4,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // REKOD MANUAL BUTTON

  Widget manualButton() {
    return CompositedTransformTarget(
      key: manualKey,
      link: manualLink,
      child: highlighted(
        active: tutorialStep == 1,
        child: SizedBox(
          width: double.infinity,
          height: 58 + 36 * (MediaQuery.textScalerOf(context).scale(16) / 16 - 1).clamp(0.0, 4.0).toDouble(),
          child: OutlinedButton(
            onPressed: () {
              navigate('/rekodManualPage');
            },
            style: OutlinedButton.styleFrom(
              backgroundColor: E555Contrast.whiteSurface,
              foregroundColor: E555Contrast.text,
              side: BorderSide(
                color: E555Contrast.text,
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.edit_note,
                  size: 34,
                ),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Rekod Manual',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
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

  // REKOD SUARA BUTTON

  Widget voiceButton() {
    return Column(
      children: [
        CompositedTransformTarget(
          key: voiceKey,
          link: voiceLink,
          child: highlighted(
            active: tutorialStep == 2,
            radius: 100,
            child: Material(
              color: grey,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  navigate('/rekodSuaraPage');
                },
                child: const SizedBox(
                  width: 118,
                  height: 118,
                  child: Icon(
                    Icons.mic_none,
                    size: 62,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Rekod Suara',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: E555Contrast.text,
          ),
        ),
      ],
    );
  }

  // HELP BUTTON

  Widget helpButton() {
    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: grey,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: openGuide,
          child:  SizedBox(
            width: 62,
            height: 55,
            child: Icon(
              Icons.contact_support_outlined,
              color: E555Contrast.accent,
              size: 36,
            ),
          ),
        ),
      ),
    );
  }

  // BOTTOM NAVIGATION

  Widget navigationBar() {
    return CompositedTransformTarget(
      link: navLink,
      child: Stack(
        children: [
          const E555NavBar(
            width: double.infinity,
            height: 66,
            activeIndex: 0,
          ),
          if (tutorialStep == 3)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    heightFactor: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: turquoise,
                          width: 4,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // TUTORIAL TEXT

  String guideText() {
    switch (tutorialStep) {
      case 1:
        return 'Tekan sini untuk catat '
            'Jualan atau Modal secara manual.';

      case 2:
        return 'Tekan mikrofon dan sebut '
            'transaksi anda dengan mudah.';

      case 3:
        return 'Semak rekod harian dan '
            'jumlah untung anda di bawah.';

      default:
        return '';
    }
  }

  // TUTORIAL ARROW

  Widget pointer({
    required bool pointsUp,
  }) {
    return Center(
      child: ClipPath(
        clipper: E555GuideArrow(
          pointsUp: pointsUp,
        ),
        child: Container(
          width: 22,
          height: 11,
          color: turquoise,
        ),
      ),
    );
  }

  // TUTORIAL BOX

  Widget tutorialBox(double popupWidth) {
    final bool aboveTarget = tutorialStep == 3;

    return SizedBox(
      width: popupWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!aboveTarget) pointer(pointsUp: true),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              12,
              12,
              12,
              2,
            ),
            decoration: BoxDecoration(
              color: turquoise,
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guideText(),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.25,
                    color: Colors.black,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: skipGuide,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.black,
                        padding: EdgeInsets.zero,
                      ),
                      child: const Text(
                        'Langkau',
                        style: TextStyle(
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Flexible(
                      child: TextButton(
                        onPressed: nextGuide,
                        style: TextButton.styleFrom(
                          foregroundColor: blue,
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(
                          tutorialStep == 3
                              ? 'Selesai (3/3)'
                              : 'Seterusnya '
                                  '($tutorialStep/3)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (aboveTarget) pointer(pointsUp: false),
        ],
      ),
    );
  }

  // TUTORIAL OVERLAY

  Widget tutorialOverlay(double availableWidth) {
    final double popupWidth =
        (availableWidth - 40).clamp(200.0, 250.0).toDouble();

    final LayerLink targetLink = tutorialStep == 1
        ? manualLink
        : tutorialStep == 2
            ? voiceLink
            : navLink;

    return Positioned.fill(
      child: Align(
        alignment: Alignment.topLeft,
        child: CompositedTransformFollower(
          link: targetLink,
          showWhenUnlinked: false,
          targetAnchor: tutorialStep == 3
              ? Alignment.topCenter
              : tutorialStep == 1
                  ? Alignment.bottomLeft
                  : Alignment.bottomCenter,
          followerAnchor: tutorialStep == 3
              ? Alignment.bottomCenter
              : tutorialStep == 1
                  ? Alignment.topLeft
                  : Alignment.topCenter,
          offset: tutorialStep == 3
              ? const Offset(0, -6)
              : tutorialStep == 2
                  ? const Offset(0, 42)
                  : const Offset(0, 6),
          child: Material(
            type: MaterialType.transparency,
            child: tutorialBox(popupWidth),
          ),
        ),
      ),
    );
  }

  // HOMEPAGE CONTENT

  Widget homeContent() {
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final cardExtra = (E555Preferences.instance.textToSpeech ? 58.0 : 0.0);
              final minHeight = 590.0 + cardExtra + 180.0 * (textScale - 1).clamp(0.0, 4.0).toDouble();
              final double contentHeight = constraints.maxHeight < minHeight ? minHeight : constraints.maxHeight;

              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      20,
                      16,
                      20,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          E555Preferences.instance.greeting,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: E555Contrast.text,
                          ),
                        ),
                        Text(
                          currentDate(),
                          style: TextStyle(
                            fontSize: 15,
                            color: E555Contrast.text,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FinancialCard(
                          width: double.infinity,
                          height: (contentHeight < 650 + cardExtra ? 190.0 : 230.0) + cardExtra + 120 * (textScale - 1).clamp(0.0, 4.0).toDouble(),
                        ),
                        const SizedBox(height: 26),
                        manualButton(),
                        SizedBox(
                          height: contentHeight < 650 ? 22 : 44,
                        ),
                        voiceButton(),
                        const Spacer(),
                        helpButton(),
                      ],
                    ),
                  )),
                ),
              );
            },
          ),
        ),

        // NOTIFIKASI SELEPAS SIMPAN

        if (showSuccessNotification && tutorialStep == 0) successNotification(),

        navigationBar(),
      ],
    );
  }

  // BUILD

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Rebuild when high contrast changes.
    return Container(
      width: widget.width ?? double.infinity,
      height: widget.height,
      color: yellow,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              Positioned.fill(
                child: AbsorbPointer(
                  absorbing: tutorialStep > 0,
                  child: homeContent(),
                ),
              ),
              if (tutorialStep > 0)
                tutorialOverlay(
                  constraints.maxWidth,
                ),
            ],
          );
        },
      ),
    );
  }
}

// TUTORIAL POINTER SHAPE

class E555GuideArrow extends CustomClipper<Path> {
  const E555GuideArrow({
    required this.pointsUp,
  });

  final bool pointsUp;

  @override
  Path getClip(Size size) {
    final path = Path();

    if (pointsUp) {
      path.moveTo(size.width / 2, 0);
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width, 0);
      path.lineTo(size.width / 2, size.height);
    }

    path.close();

    return path;
  }

  @override
  bool shouldReclip(
    covariant E555GuideArrow oldClipper,
  ) {
    return oldClipper.pointsUp != pointsUp;
  }
}
