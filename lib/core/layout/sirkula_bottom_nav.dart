import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';

class SirkulaNavItem {
  const SirkulaNavItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Navbar bawah sesuai komponen "Navbar Fix" di Figma.
///
/// Tab aktif ditandai lingkaran hijau muda yang menonjol di atas bar, dengan
/// lekukan melengkung di bar tepat di bawahnya dan label di dalam bar.
/// Saat tab berganti, lingkaran dan lekukan bergeser mulus ke samping.
class SirkulaBottomNav extends StatefulWidget {
  const SirkulaBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.duration = const Duration(milliseconds: 380),
  });

  final List<SirkulaNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Duration duration;

  /// Tinggi bagian bar hijau.
  static const barHeight = 56.0;

  /// Jari-jari lingkaran tab aktif.
  static const bubbleRadius = 26.0;

  /// Seberapa jauh pusat lingkaran berada di atas tepi bar.
  static const bubbleLift = 4.0;

  @override
  State<SirkulaBottomNav> createState() => _SirkulaBottomNavState();
}

class _SirkulaBottomNavState extends State<SirkulaBottomNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late Animation<double> _position = AlwaysStoppedAnimation(
    widget.currentIndex.toDouble(),
  );

  @override
  void didUpdateWidget(covariant SirkulaBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      // Mulai dari posisi saat ini, supaya tetap mulus walau ditekan cepat.
      _position =
          Tween<double>(
            begin: _position.value,
            end: widget.currentIndex.toDouble(),
          ).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
          );
      _controller
        ..duration = widget.duration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const r = SirkulaBottomNav.bubbleRadius;
    const top = r + SirkulaBottomNav.bubbleLift; // tepi atas bar hijau
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final background = Theme.of(context).scaffoldBackgroundColor;
    final count = widget.items.length;

    return SizedBox(
      height: top + SirkulaBottomNav.barHeight + bottomInset,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = constraints.maxWidth / count;
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _position.value;
              final cx = (t + .5) * slot;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Bar hijau + lekukan.
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _NotchedBarPainter(
                        centerX: cx,
                        barTop: top,
                        radius: r,
                        barColor: SirkulaColors.navbar,
                        notchColor: background,
                      ),
                    ),
                  ),
                  // Ikon dan label tiap tab.
                  for (var i = 0; i < count; i++)
                    Positioned(
                      left: i * slot,
                      width: slot,
                      top: 0,
                      bottom: bottomInset,
                      child: _NavSlot(
                        item: widget.items[i],
                        // 0 = tepat di bawah lingkaran, 1 = jauh.
                        distance: (t - i).abs().clamp(0.0, 1.0),
                        selected: i == widget.currentIndex,
                        barTop: top,
                        onTap: () => widget.onTap(i),
                      ),
                    ),
                  // Lingkaran tab aktif.
                  Positioned(
                    left: cx - r,
                    top: top - SirkulaBottomNav.bubbleLift - r,
                    child: IgnorePointer(
                      child: _Bubble(
                        items: widget.items,
                        position: t,
                        radius: r,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Menggambar bar hijau dengan lekukan berbentuk mangkuk di bawah lingkaran.
class _NotchedBarPainter extends CustomPainter {
  const _NotchedBarPainter({
    required this.centerX,
    required this.barTop,
    required this.radius,
    required this.barColor,
    required this.notchColor,
  });

  final double centerX;
  final double barTop;
  final double radius;
  final Color barColor;
  final Color notchColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTRB(0, barTop, size.width, size.height),
      Paint()..color = barColor,
    );
    final halfWidth = radius * 1.75;
    final depth = radius + 2;
    final cx = centerX;
    final notch = Path()
      ..moveTo(cx - halfWidth, barTop)
      ..cubicTo(
        cx - radius * 1.1,
        barTop,
        cx - radius * 1.15,
        barTop + depth,
        cx,
        barTop + depth,
      )
      ..cubicTo(
        cx + radius * 1.15,
        barTop + depth,
        cx + radius * 1.1,
        barTop,
        cx + halfWidth,
        barTop,
      )
      ..close();
    canvas.drawPath(notch, Paint()..color = notchColor);
  }

  @override
  bool shouldRepaint(_NotchedBarPainter old) =>
      old.centerX != centerX ||
      old.barColor != barColor ||
      old.notchColor != notchColor;
}

/// Lingkaran hijau muda berbayang. Ikonnya berganti dengan memudar sesuai
/// posisi animasi, jadi tidak berkedip saat berpindah tab.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.items,
    required this.position,
    required this.radius,
  });

  final List<SirkulaNavItem> items;
  final double position;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: const BoxDecoration(
        color: SirkulaColors.accentSoft,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var i = 0; i < items.length; i++)
            if ((position - i).abs() < 1)
              Opacity(
                opacity: 1 - (position - i).abs(),
                child: Icon(
                  items[i].icon,
                  color: SirkulaColors.primary,
                  size: 22,
                ),
              ),
        ],
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.item,
    required this.distance,
    required this.selected,
    required this.barTop,
    required this.onTap,
  });

  final SirkulaNavItem item;
  final double distance;
  final bool selected;
  final double barTop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.only(top: barTop),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Ikon putih di bar; menghilang saat lingkaran ada di atasnya.
                Opacity(
                  opacity: distance,
                  child: Icon(item.icon, color: Colors.white, size: 24),
                ),
                // Label hanya untuk tab yang aktif.
                Positioned(
                  bottom: 6,
                  child: Opacity(
                    opacity: (1 - distance * 2).clamp(0.0, 1.0),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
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
}
