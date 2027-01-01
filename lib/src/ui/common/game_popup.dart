import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';

/// Shows [popup] in the middle of the screen, over the darkened page. A tap
/// next to it closes it.
Future<void> showGamePopup(BuildContext context, Widget popup) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: "Close",
    barrierColor: const Color(0xB8101842),
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (_, __, ___) => popup,
    transitionBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

/// A white card with a coloured sign on top, scaled to the screen.
class GamePopup extends StatelessWidget {
  static const double _side = 30;
  static const double _signTop = 6;
  static const double _cardTop = 46;

  final String title;
  final Color color;
  final Color shade;
  final EdgeInsets padding;

  /// Shows a back button when given.
  final VoidCallback? onBack;
  final bool hasClose;
  final Widget child;

  const GamePopup({
    Key? key,
    required this.title,
    required this.color,
    required this.shade,
    required this.padding,
    required this.child,
    this.onBack,
    this.hasClose = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isStill = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: FittedBox(
          child: MediaQuery.withNoTextScaling(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: isStill ? 1 : .6, end: 1),
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Material(
                type: MaterialType.transparency,
                child: SizedBox(width: 390, child: _buildCard(context)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(_side, _cardTop, _side, 14),
            padding: padding,
            decoration: BoxDecoration(
              color: WorldStyle.white,
              borderRadius: BorderRadius.circular(44),
              boxShadow: const [
                BoxShadow(color: WorldStyle.whiteShade, offset: Offset(0, 14)),
              ],
            ),
            child: child,
          ),
          Positioned(
            // Without corner buttons there is room for a wider sign.
            left: hasClose ? 77 : 50,
            right: hasClose ? 77 : 50,
            top: _signTop,
            child: Transform.rotate(
              angle: -2 * pi / 180,
              child: Container(
                height: 70,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(color: shade, offset: const Offset(0, 10)),
                  ],
                ),
                child: FittedBox(
                  child: Text(title,
                      style: WorldStyle.text(34, color: WorldStyle.ink)),
                ),
              ),
            ),
          ),
          if (onBack != null)
            Positioned(
              left: 20,
              top: 24,
              child: _buildCorner("Back to settings",
                  Icons.arrow_back_ios_new_rounded, onBack!),
            ),
          if (hasClose)
            Positioned(
              right: 20,
              top: 24,
              child: _buildCorner(
                  "Close", Icons.close_rounded, () => Navigator.pop(context)),
            ),
        ],
      ),
    );
  }

  Widget _buildCorner(String label, IconData icon, VoidCallback onTap) {
    return PopupTile(
      label: label,
      color: WorldStyle.coral,
      shade: WorldStyle.coralShade,
      size: const Size(54, 54),
      radius: 20,
      lip: 7,
      onTap: () {
        GameSound.instance.play(GameEffect.tap);
        onTap();
      },
      child: Icon(icon, size: 34, color: WorldStyle.ink),
    );
  }
}

/// A chunky button of a pop-up. It goes down while touched, and stays a little
/// down while [isDown].
class PopupTile extends StatefulWidget {
  final String label;
  final Color color;
  final Color shade;
  final Size size;
  final double radius;
  final double lip;
  final bool isDown;

  /// Whether this one of a group is chosen, for screen readers.
  final bool? isSelected;

  /// Whether this switch is on, for screen readers.
  final bool? isToggled;
  final VoidCallback onTap;
  final Widget child;

  const PopupTile({
    Key? key,
    required this.label,
    required this.color,
    required this.shade,
    required this.size,
    required this.onTap,
    required this.child,
    this.radius = 26,
    this.lip = 9,
    this.isDown = false,
    this.isSelected,
    this.isToggled,
  }) : super(key: key);

  @override
  State<PopupTile> createState() => _PopupTileState();
}

class _PopupTileState extends State<PopupTile> {
  bool _isTouched = false;

  void _setTouched(bool value) => setState(() => _isTouched = value);

  void _tap() {
    HapticFeedback.lightImpact();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final lip = _isTouched ? 2.0 : (widget.isDown ? 4.0 : widget.lip);

    return Semantics(
      button: true,
      label: widget.label,
      selected: widget.isSelected,
      toggled: widget.isToggled,
      excludeSemantics: true,
      onTap: _tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setTouched(true),
        onTapCancel: () => _setTouched(false),
        onTapUp: (_) => _setTouched(false),
        onTap: _tap,
        child: AnimatedContainer(
          duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 90),
          width: widget.size.width,
          height: widget.size.height,
          margin: EdgeInsets.only(top: widget.lip - lip, bottom: lip),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: [
              BoxShadow(color: widget.shade, offset: Offset(0, lip)),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
