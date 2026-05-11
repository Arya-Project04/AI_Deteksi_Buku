import 'package:flutter/material.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFBBD4FF),

      // ======================= APPBAR (Navbar Atas) =======================
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,

        // Tombol panah kiri & back
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF2C3E50),
          ),
          onPressed: () => Navigator.pop(context),
        ),

        // Judul halaman di AppBar
        title: const Text(
          'Tentang Kami',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Color(0xFF2C3E50),
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: false,
      ),

      // ======================= BODY  =======================
      // SingleChildScrollView agar halaman bisa di-scroll jika konten melebihi layar
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bagian "Tentang Aplikasi"
            _buildAboutAppSection(),
            const SizedBox(height: 24),
            // Bagian "Anggota Kelompok"
            _buildTeamSection(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ======================= BAGIAN "TENTANG APLIKASI" =======================
  Widget _buildAboutAppSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF1E3A5F), const Color(0xFF2C4E6E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A5F).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row untuk ikon + judul "Tentang Aplikasi"
          const Row(
            children: [
              Icon(Icons.psychology_rounded, color: Colors.white, size: 28),
              SizedBox(width: 10),
              Text(
                'Tentang Aplikasi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Deskripsi aplikasi AI deteksi buku rusak
          const Text(
            'Aplikasi ini menggunakan teknologi AI (Artificial Intelligence) untuk mendeteksi apakah sebuah buku dalam kondisi rusak atau tidak. '
            'Cukup ambil gambar sampul atau halaman buku, dan sistem akan menganalisisnya secara otomatis.',
            textAlign: TextAlign.justify,
            style: TextStyle(fontSize: 14, height: 1.4, color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF4A8C7E),
                  size: 18,
                ),
                SizedBox(width: 6),
                Text(
                  'Deteksi: Rusak / Tidak Rusak',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ======================= BAGIAN "ANGGOTA KELOMPOK" =======================
  Widget _buildTeamSection() {
    final members = [
      {"name": "Arya Ramadhani", "image": "assets/images/Anggota_Arya.jpg"},
      {"name": "Elvi Wulandari", "image": "assets/images/Anggota_Elvi.jpg"},
      {"name": "Lyra Ervina", "image": "assets/images/Anggota_Lyra.jpg"},
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A5F).withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '👥 Anggota Kelompok',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2C3E50),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 16),

          // Menampilkan list anggota kelompok
          // Setiap anggota ditampilkan dalam Row: foto (kiri) dan nama (kanan)
          ...members.map((member) {
            final name = member["name"]!;
            final imagePath = member["image"]!;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  // Container untuk foto
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        imagePath,
                        fit: BoxFit.cover,
                        // errorBuilder: jika gambar gagal dimuat (misal file tidak ada)
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey,
                          child: const Icon(
                            Icons.broken_image,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Nama anggota di sebelah kanan foto
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}
