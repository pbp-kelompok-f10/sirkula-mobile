import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_art.dart';
import 'auth_map_data.dart';

export 'auth_art.dart' show AuthIconKind;

// ---------------------------------------------------------------------------
// Design tokens (taken from the Figma frames)

const sirkulaGreen = Color(0xff1c472f);
const sirkulaGreenLight = Color(0xff44ad73);
const sirkulaCream = Color(0xfffefef6);
const sirkulaMint = Color(0xffe6f8ee);
const sirkulaField = Color(0xffeaebed);
const sirkulaMuted = Color(0xff808692);
const sirkulaHint = Color(0xff959aa4);
const sirkulaInk = Color(0xff181010);
const sirkulaBody = Color(0xff545964);
const sirkulaFocus = Color(0xff2d734c);
const sirkulaError = Color(0xffd32f2f);

/// Font family of the design. Declare it in pubspec.yaml (see the snippet that
/// ships with these files); without it Flutter silently falls back to the
/// default font.
const kAuthFont = 'Poppins';

/// Widest the auth layout gets; on tablets / desktop it stays phone-sized.
const double kAuthMaxWidth = 430;

TextStyle authStyle({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = sirkulaBody,
  TextDecoration? decoration,
}) =>
    TextStyle(
      fontFamily: kAuthFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.0,
      decoration: decoration,
      decorationColor: color,
    );

// ---------------------------------------------------------------------------
// Logo

/// Sirkula infinity logo. [size] is the width, height follows the artwork.
Widget sirkulaLogo({double size = 45.4, bool gradient = false}) => SizedBox(
      width: size,
      height: size * 30.216 / 45.421,
      child: CustomPaint(painter: SirkulaLogoPainter(gradient: gradient)),
    );

// ---------------------------------------------------------------------------
// Flow layout: places widgets at Figma y positions

class AuthItem {
  const AuthItem(this.y, this.height, this.child);

  /// Top of the element in the 402x874 Figma frame, measured from the frame top.
  final double y;

  /// Height of the element in the frame.
  final double height;
  final Widget child;
}

/// Turns Figma y positions into a plain Column child list (gaps are computed),
/// so validation messages and long text push content down instead of
/// overlapping it.
List<Widget> authFlow(double startY, List<AuthItem> items) {
  final out = <Widget>[];
  var cursor = startY;
  for (final it in items) {
    final gap = it.y - cursor;
    if (gap > 0) out.add(SizedBox(height: gap));
    out.add(it.child);
    cursor = it.y + it.height;
  }
  return out;
}

// ---------------------------------------------------------------------------
// Page scaffold used by Login / Register / Register Alamat

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.cardTop,
    required this.children,
    this.regularWordmark = false,
    this.showBack = true,
  });

  /// Top edge of the cream card in the Figma frame.
  final double cardTop;
  final List<Widget> children;
  final bool regularWordmark;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: sirkulaGreen,
        body: LayoutBuilder(
          builder: (context, c) {
            final w = math.min(c.maxWidth, kAuthMaxWidth);
            final k = w / kAuthDesignWidth;
            final top = cardTop * k;
            final minCard = math.max(0.0, c.maxHeight - top);
            final canPop = Navigator.of(context).canPop();
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: AuthGradientPainter(scale: k)),
                ),
                Align(
                  alignment: Alignment.topCenter,
                  child: CustomPaint(
                    size: Size(w, 300 * k),
                    painter: AuthHeaderArtPainter(regularWordmark: regularWordmark),
                  ),
                ),
                Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: w,
                    height: c.maxHeight,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(top: top),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      child: _AuthCard(minHeight: minCard, children: children),
                    ),
                  ),
                ),
                if (showBack && canPop)
                  Positioned(
                    top: MediaQuery.paddingOf(context).top,
                    left: 4,
                    child: IconButton(
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back, color: sirkulaCream),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({required this.minHeight, required this.children});
  final double minHeight;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(top: Radius.circular(20));
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: sirkulaCream,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(color: Color(0x26000000), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: AuthWavePainter())),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 84),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Text field (grey pill, 40px, radius 12, icon column + hint at x = 51)

class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.icon,
    this.obscure = false,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.maxLines = 1,
    this.focusNode,
    this.onChanged,
  });

  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final TextEditingController controller;
  final String hint;
  final AuthIconKind? icon;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final int maxLines;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();

  void _onFocus() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: (_) => widget.validator?.call(widget.controller.text),
      builder: (state) {
        final hasError = state.hasError;
        final borderColor = hasError
            ? sirkulaError
            : _focus.hasFocus
                ? sirkulaFocus
                : Colors.transparent;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 40),
              decoration: BoxDecoration(
                color: sirkulaField,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    const SizedBox(width: 17),
                    SizedBox(
                      width: 20,
                      child: Center(
                        child: CustomPaint(
                          size: AuthIconPainter.sizeOf(widget.icon!),
                          painter: AuthIconPainter(widget.icon!),
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                  ] else
                    const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      // 1px border + 12.6 + 16 line + 9.4 + 1px border = 40px.
                      // Text is nudged ~1.6px down so caps sit centred like
                      // in the design.
                      padding: const EdgeInsets.fromLTRB(0, 12.6, 0, 9.4),
                      child: TextField(
                        controller: widget.controller,
                        focusNode: _focus,
                        obscureText: widget.obscure,
                        keyboardType: widget.keyboardType,
                        textInputAction: widget.textInputAction,
                        minLines: 1,
                        maxLines: widget.obscure ? 1 : widget.maxLines,
                        cursorColor: sirkulaGreen,
                        style: authStyle(size: 16, color: sirkulaInk),
                        onChanged: (v) {
                          widget.onChanged?.call(v);
                          if (state.hasError) state.validate();
                        },
                        decoration: InputDecoration.collapsed(
                          hintText: widget.hint,
                          hintStyle: authStyle(size: 16, color: sirkulaHint),
                        ),
                      ),
                    ),
                  ),
                  if (widget.suffix != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: widget.suffix,
                    )
                  else
                    const SizedBox(width: 12),
                ],
              ),
            ),
            if (hasError)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                child: Text(
                  state.errorText!,
                  style: authStyle(size: 11, color: sirkulaError),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Kept for compatibility with the previous API; `icon` is now an [AuthIconKind].
Widget authTextField({
  required TextEditingController controller,
  required String hint,
  AuthIconKind? icon,
  bool obscure = false,
  Widget? suffix,
  TextInputType? keyboardType,
  TextInputAction? textInputAction,
  String? Function(String?)? validator,
  int maxLines = 1,
}) =>
    AuthTextField(
      controller: controller,
      hint: hint,
      icon: icon,
      obscure: obscure,
      suffix: suffix,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      maxLines: maxLines,
    );

/// Eye icon used to show / hide a password. Hit area is 48 wide.
Widget authEyeToggle({required bool hidden, required VoidCallback onTap}) {
  final kind = hidden ? AuthIconKind.eyeOff : AuthIconKind.eyeOn;
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: SizedBox(
      width: 48,
      height: 40,
      child: Center(
        child: CustomPaint(
          size: AuthIconPainter.sizeOf(kind),
          painter: AuthIconPainter(kind),
        ),
      ),
    ),
  );
}

/// Decorative icon (no tap), e.g. the chevron of the address field.
Widget authStaticIcon(AuthIconKind kind) => SizedBox(
      width: 48,
      height: 40,
      child: Center(
        child: CustomPaint(
          size: AuthIconPainter.sizeOf(kind),
          painter: AuthIconPainter(kind),
        ),
      ),
    );

// ---------------------------------------------------------------------------
// Buttons

const _buttonGradient = LinearGradient(
  begin: Alignment(0.195, 0.5),
  end: Alignment(0.318, -5.875),
  colors: [sirkulaGreen, sirkulaGreenLight],
);

Widget primaryAuthButton({
  required String label,
  required VoidCallback? onPressed,
  bool busy = false,
  AuthIconKind? trailing,
}) {
  const radius = BorderRadius.all(Radius.circular(12));
  final enabled = onPressed != null;
  return Opacity(
    opacity: enabled ? 1 : .65,
    child: SizedBox(
      width: double.infinity,
      height: 40,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: _buttonGradient, borderRadius: radius),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: sirkulaCream),
                    )
                  : Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label, style: authStyle(size: 16, color: sirkulaCream)),
                          if (trailing != null) ...[
                            const SizedBox(width: 12),
                            Opacity(
                              opacity: .9,
                              child: CustomPaint(
                                size: AuthIconPainter.sizeOf(trailing),
                                painter: AuthIconPainter(trailing, color: sirkulaCream),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Outlined secondary button of the Welcome screen (outer size 364 x 42).
Widget outlineAuthButton({required String label, required VoidCallback onPressed}) {
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    side: BorderSide(color: sirkulaGreen, width: 2),
  );
  return SizedBox(
    width: double.infinity,
    height: 42,
    child: Material(
      color: sirkulaCream,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onPressed,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(label, style: authStyle(size: 16, color: sirkulaGreen)),
          ),
        ),
      ),
    ),
  );
}

/// Pemisah horizontal "atau" di antara tombol email/password dan tombol OAuth.
Widget authOrDivider({String label = 'atau'}) {
  return SizedBox(
    height: 20,
    child: Row(
      children: [
        const Expanded(child: Divider(color: Color(0xffd5d8de), thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label, style: authStyle(size: 12, color: sirkulaMuted)),
        ),
        const Expanded(child: Divider(color: Color(0xffd5d8de), thickness: 1)),
      ],
    ),
  );
}

/// Tombol OAuth Google yang serasi dengan tinggi & radius tombol auth Sirkula.
Widget googleAuthButton({
  required String label,
  required VoidCallback? onPressed,
  bool busy = false,
}) {
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    side: BorderSide(color: Color(0xffd5d8de), width: 1),
  );
  final enabled = onPressed != null;
  return Opacity(
    opacity: enabled ? 1 : .65,
    child: SizedBox(
      width: double.infinity,
      height: 40,
      child: Material(
        color: Colors.white,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onPressed,
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: sirkulaGreen,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CustomPaint(painter: _GoogleLogoPainter()),
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(top: 1.5),
                        child: Text(
                          label,
                          style: authStyle(
                            size: 14,
                            weight: FontWeight.w500,
                            color: sirkulaInk,
                          ),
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

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.19;
    final rect = Rect.fromCircle(
      center: Offset(s / 2, s / 2),
      radius: (s - stroke) / 2,
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Merah (atas)
    paint.color = const Color(0xffea4335);
    canvas.drawArc(rect, -math.pi * 0.78, math.pi * 0.56, false, paint);

    // Kuning (kiri)
    paint.color = const Color(0xfffbbc05);
    canvas.drawArc(rect, math.pi * 0.78, math.pi * 0.44, false, paint);

    // Hijau (bawah)
    paint.color = const Color(0xff34a853);
    canvas.drawArc(rect, math.pi * 0.16, math.pi * 0.62, false, paint);

    // Biru (kanan)
    paint.color = const Color(0xff4285f4);
    canvas.drawArc(rect, -math.pi * 0.06, math.pi * 0.25, false, paint);

    // Garis horizontal huruf G
    final barPaint = Paint()
      ..color = const Color(0xff4285f4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(s * 0.50, s * 0.50 - stroke / 2, s * 0.48, stroke),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Small pieces

/// "Belum punya akun? Register." row. 32px tall tap target, text line sits at
/// the top + 10px so it can be positioned with [AuthItem] at (textTop - 10).
Widget authLinkRow({
  required String prefix,
  required String link,
  required VoidCallback onTap,
}) {
  return SizedBox(
    height: 32,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(prefix, style: authStyle(size: 12, color: sirkulaBody)),
        const SizedBox(width: 5),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: 32,
            child: Center(
              child: Text(
                link,
                style: authStyle(
                  size: 12,
                  color: sirkulaGreen,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Checkbox + label ("Ingat Saya"). 32px tall tap target.
class AuthCheckbox extends StatelessWidget {
  const AuthCheckbox({super.key, required this.value, required this.onChanged, required this.label});
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Semantics(
          checked: value,
          label: label,
          child: SizedBox(
            height: 32,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: const Size(15, 15),
                  painter: AuthCheckboxPainter(checked: value),
                ),
                const SizedBox(width: 9.5),
                Padding(
                  padding: const EdgeInsets.only(top: 2.4),
                  child: Text(label, style: authStyle(size: 12, color: sirkulaMuted)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Inline error under a form (API errors).
Widget authErrorText(String message) => Padding(
      padding: const EdgeInsets.only(left: 2, top: 6, bottom: 2),
      child: Text(message, style: authStyle(size: 12, color: sirkulaError)),
    );

/// Static map preview of the address screen: 360 x 191, radius 12, blue pin.
class AuthMapPreview extends StatelessWidget {
  const AuthMapPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 191,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xffd9d9d9)),
            Image.memory(
              kAuthMapJpeg,
              fit: BoxFit.fill,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            Align(
              alignment: const Alignment(0, 0.129),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xff0084ff),
                  border: Border.all(color: sirkulaCream, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0x990084ff), blurRadius: 13.1),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Backwards-compatible helpers from the previous version

Widget authBrandHeader({double height = 265, bool showCycle = true}) => SizedBox(
      height: height,
      width: double.infinity,
      child: ColoredBox(
        color: sirkulaGreen,
        child: showCycle
            ? CustomPaint(painter: const AuthHeaderArtPainter())
            : const SizedBox.shrink(),
      ),
    );

Widget authBottomWave() => const SizedBox(
      height: 45,
      width: double.infinity,
      child: CustomPaint(painter: AuthWavePainter()),
    );
