import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Layout layar Login, Register, dan "Where Do you Live?" di Figma:
/// header hijau bertuliskan "Sirkula." dan kartu krem membulat di bawahnya
/// berisi logo, judul, subjudul, lalu isi form.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.headerHeight = 200,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final double headerHeight;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SirkulaColors.primary,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              height: headerHeight,
              decoration: const BoxDecoration(
                gradient: SirkulaColors.primaryGradient,
              ),
              alignment: Alignment.center,
              child: const SafeArea(
                bottom: false,
                child: Text(
                  'Sirkula.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Container(
              decoration: const BoxDecoration(
                color: SirkulaColors.cream,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(SirkulaRadius.lg + 8),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(
                SirkulaSpacing.xl,
                SirkulaSpacing.xl,
                SirkulaSpacing.xl,
                SirkulaSpacing.xl,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: Image(
                        image: AssetImage('logo/sirkula.png'),
                        height: 40,
                        semanticLabel: 'Sirkula',
                      ),
                    ),
                    const SizedBox(height: SirkulaSpacing.lg),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: SirkulaColors.text,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: SirkulaSpacing.xs),
                      Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: SirkulaColors.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: SirkulaSpacing.xl),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
