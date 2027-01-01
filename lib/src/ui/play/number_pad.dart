import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';

/// Thick number tiles in the order of a phone, with Delete and either
/// Clear, a minus or Done.
class NumberPad extends StatelessWidget {
  static const Size size = Size(354, 307);
  static const double _gap = 12;

  final ValueChanged<String> onDigit;
  final VoidCallback? onClear;
  final VoidCallback? onMinus;
  final VoidCallback? onDone;

  /// Done is faded until there is something to hand in.
  final bool isDoneReady;
  final VoidCallback onDelete;

  const NumberPad({
    Key? key,
    required this.onDigit,
    this.onClear,
    this.onMinus,
    this.onDone,
    this.isDoneReady = false,
    required this.onDelete,
  })  : assert(onClear != null || onMinus != null || onDone != null),
        super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget digit(String value) => _PadKey(
          label: value,
          onTap: () => onDigit(value),
          child: Text(value, style: WorldStyle.text(40, color: WorldStyle.ink)),
        );

    final keys = [
      for (int i = 1; i <= 9; i++) digit("$i"),
      if (onMinus != null)
        _PadKey(
          label: "Minus",
          face: WorldStyle.coral,
          shade: WorldStyle.coralShade,
          onTap: onMinus!,
          child: Text("−", style: WorldStyle.text(44, color: WorldStyle.ink)),
        )
      else if (onDone != null)
        Opacity(
          opacity: isDoneReady ? 1 : .35,
          child: _PadKey(
            label: "Done",
            face: WorldStyle.mint,
            shade: WorldStyle.mintShade,
            onTap: onDone!,
            child:
                Text("Done", style: WorldStyle.text(24, color: WorldStyle.ink)),
          ),
        )
      else
        _PadKey(
          label: "Clear",
          face: WorldStyle.coral,
          shade: WorldStyle.coralShade,
          onTap: onClear!,
          child:
              Text("Clear", style: WorldStyle.text(24, color: WorldStyle.ink)),
        ),
      digit("0"),
      _PadKey(
        label: "Delete",
        face: WorldStyle.coral,
        shade: WorldStyle.coralShade,
        onTap: onDelete,
        child: const Icon(Icons.backspace_rounded,
            size: 38, color: WorldStyle.ink),
      ),
    ];

    return SizedBox.fromSize(
      size: size,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (int row = 0; row < 4; row++)
            Row(
              children: [
                for (int i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  Expanded(child: keys[row * 3 + i]),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

/// Reacts the moment a finger lands, so fast typing feels direct.
class _PadKey extends StatefulWidget {
  final String label;
  final Color face;
  final Color shade;
  final VoidCallback onTap;
  final Widget child;

  const _PadKey({
    required this.label,
    required this.onTap,
    required this.child,
    this.face = WorldStyle.white,
    this.shade = WorldStyle.whiteShade,
  });

  @override
  State<_PadKey> createState() => _PadKeyState();
}

class _PadKeyState extends State<_PadKey> {
  static const double _lip = 9;
  static const double _pressedLip = 2;

  bool _isDown = false;
  Timer? _release;

  @override
  void dispose() {
    _release?.cancel();
    super.dispose();
  }

  void _press() {
    _release?.cancel();
    HapticFeedback.selectionClick();
    GameSound.instance.play(GameEffect.tap);
    setState(() => _isDown = true);
    widget.onTap();
  }

  /// Even a very quick tap is seen for a moment.
  void _lift() {
    _release?.cancel();
    _release = Timer(const Duration(milliseconds: 90), () {
      setState(() => _isDown = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final lip = _isDown ? _pressedLip : _lip;
    final face = _isDown ? WorldStyle.yellow : widget.face;
    final shade = _isDown ? WorldStyle.yellowShade : widget.shade;

    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(),
        onTapUp: (_) => _lift(),
        onTapCancel: _lift,
        child: Padding(
          padding: EdgeInsets.only(top: _lip - lip, bottom: lip),
          child: Container(
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: face,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: shade, offset: Offset(0, lip))],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
