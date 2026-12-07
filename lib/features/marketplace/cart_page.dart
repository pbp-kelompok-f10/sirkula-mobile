import 'package:flutter/material.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9FAF9),
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF1A3C2B)),
        title: const Text(
          'Keranjang (0)',
          style: TextStyle(
            color: Color(0xFF1A3C2B),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: const Center(
        child: Text(
          'Keranjangmu masih kosong.',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF7D8580),
          ),
        ),
      ),
    );
  }
}