import 'package:flutter/material.dart';

class BarterMouPage extends StatefulWidget {
  const BarterMouPage({
    super.key,
    required this.offerId,
    required this.offeredProductName,
    required this.requestedProductName,
    this.createdAt,
    this.initialAgreed = false,
  });

  final dynamic offerId;
  final String offeredProductName;
  final String requestedProductName;
  final dynamic createdAt;
  final bool initialAgreed;

  @override
  State<BarterMouPage> createState() => _BarterMouPageState();
}

class _BarterMouPageState extends State<BarterMouPage> {
  late bool _agreed;

  @override
  void initState() {
    super.initState();
    _agreed = widget.initialAgreed;
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';
    final date = DateTime.tryParse(value.toString())?.toLocal();
    if (date == null) return value.toString();
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3C2B),
        foregroundColor: Colors.white,
        title: const Text(
          'Surat Kesepakatan Barter (MoU)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_agreed)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F1EA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF1A3C2B)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          color: Color(0xFF1A3C2B),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Anda telah menyetujui ketentuan MoU untuk penawaran barter ini.',
                            style: TextStyle(
                              color: Color(0xFF1A3C2B),
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFD5E0D8)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(
                        child: Text(
                          'MEMORANDUM OF UNDERSTANDING (MoU)\nKESEPAKATAN PERTUKARAN BARANG (BARTER)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A3C2B),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: Color(0xFFE3EAE5)),
                      const SizedBox(height: 8),
                      _MetaRow(
                        label: 'Nomor Penawaran',
                        value: '#${widget.offerId}',
                      ),
                      _MetaRow(
                        label: 'Tanggal Penawaran',
                        value: _formatDate(widget.createdAt),
                      ),
                      _MetaRow(
                        label: 'Barang Pihak Pengaju',
                        value: widget.offeredProductName,
                      ),
                      _MetaRow(
                        label: 'Barang Pihak Penerima',
                        value: widget.requestedProductName,
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: Color(0xFFE3EAE5)),
                      const SizedBox(height: 12),
                      const _ClauseSection(
                        title: 'Pasal 1 — Objek Pertukaran',
                        body:
                            'Kedua belah pihak sepakat melakukan pertukaran barang (barter) tanpa transaksi uang tunai atas objek barang sebagaimana tercantum pada data penawaran di atas melalui platform Sirkula.',
                      ),
                      const _ClauseSection(
                        title: 'Pasal 2 — Kondisi & Keaslian Barang',
                        body:
                            'Masing-masing pihak menjamin bahwa barang yang dipertukarkan adalah milik sah pribadi, sesuai dengan foto, ukuran, merek, serta deskripsi kondisi yang dicantumkan pada katalog.',
                      ),
                      const _ClauseSection(
                        title: 'Pasal 3 — Pengemasan & Pengiriman',
                        body:
                            'Setelah penawaran disetujui, masing-masing pihak wajib mengemas barang secara aman dan mengirimkan barang melalui jasa ekspedisi serta mengunggah nomor resi pengiriman yang valid pada aplikasi.',
                      ),
                      const _ClauseSection(
                        title: 'Pasal 4 — Konfirmasi Penerimaan',
                        body:
                            'Pihak penerima wajib memeriksa kelayakan fisik barang setibanya paket dan menekan tombol konfirmasi penerimaan pada halaman detail penawaran untuk menyelesaikan transaksi.',
                      ),
                      const _ClauseSection(
                        title: 'Pasal 5 — Pembatalan & Wanprestasi',
                        body:
                            'Pembatalan sepihak tidak diperkenankan setelah status penawaran memasuki tahap pengiriman. Segala bentuk ketidaksesuaian barang wajib diselesaikan secara musyawarah melalui bukti dokumentasi pengiriman.',
                      ),
                      const _ClauseSection(
                        title: 'Pasal 6 — Penyelesaian Sengketa',
                        body:
                            'Apabila terjadi perbedaan penafsiran atau kendala selama proses barter berlangsung, kedua belah pihak sepakat mengutamakan penyelesaian secara kekeluargaan dengan berpedoman pada catatan sistem Sirkula.',
                      ),
                      const _ClauseSection(
                        title: 'Pasal 7 — Persetujuan Elektronik',
                        body:
                            'Dengan mencentang pernyataan persetujuan di bawah ini, pengguna menyatakan telah membaca, memahami, dan tunduk pada seluruh ketentuan MoU ini secara sah.',
                        isLast: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE3EAE5))),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CheckboxListTile(
                  value: _agreed,
                  activeColor: const Color(0xFF1A3C2B),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'SAYA SETUJU DENGAN MOU INI',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A3C2B),
                    ),
                  ),
                  onChanged: (val) => setState(() => _agreed = val ?? false),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _agreed
                        ? () => Navigator.of(context).pop(true)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A3C2B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Simpan & Konfirmasi Persetujuan',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF5A655E)),
            ),
          ),
          const Text(': ', style: TextStyle(fontSize: 12.5)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A3C2B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClauseSection extends StatelessWidget {
  const _ClauseSection({
    required this.title,
    required this.body,
    this.isLast = false,
  });

  final String title;
  final String body;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A3C2B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            textAlign: TextAlign.justify,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: Color(0xFF2E3832),
            ),
          ),
        ],
      ),
    );
  }
}