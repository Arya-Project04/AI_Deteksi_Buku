import 'package:flutter/material.dart';

// Halaman utama aplikasi.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Menyimpan indeks item bottom navigation yang dipilih.
  // 0 = Beranda, 1 = Scan, 2 = Tentang.
  int _selectedIndex = 0;

  // Fungsi yang dipanggil saat user menekan item di bottom navigation bar.
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index; // update indeks yang aktif
    });

    if (index == 1) {
      Navigator.pushNamed(context, '/scan');
    } else if (index == 2) {
      Navigator.pushNamed(context, '/about');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFBBD4FF),

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: null,
      ),

      // Body utama dengan scrolling vertikal
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.of(context).padding.top + 8,
          20,
          20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ========== HEADER KARTU SELAMAT DATANG ==========
            Container(
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3A5F), Color(0xFF2C5F8A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      size: 32,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Selamat Datang',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Aplikasi AI Deteksi Kerusakan Buku',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Scan buku & ketahui kondisinya secara instan',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // === PANDUAN PENGGUNAAN  ===
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lightbulb_outline, color: Color(0xFF1E3A5F)),
                      SizedBox(width: 8),
                      Text(
                        'Panduan Penggunaan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '1. Tekan tombol "Scan Buku" untuk mengambil foto sampul atau halaman buku.\n'
                    '2. AI akan menganalisis kondisi buku secara otomatis.\n'
                    '3. Hasil deteksi akan menampilkan apakah buku rusak atau tidak.\n'
                    '4. Kamu juga bisa melihat contoh gambar buku rusak / tidak rusak di bawah ini.',
                    style: TextStyle(fontSize: 14, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // === TOMBOL SCAN BUKU) ===
            SizedBox(
              width: double.infinity, 
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, '/scan');
                },
                icon: const Icon(Icons.camera_alt, size: 28),
                label: const Text(
                  'Scan Buku',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A5F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // === JENIS KERUSAKAN ===
            const Text(
              '📖 Jenis Kerusakan Buku',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C3E50),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Klik kategori di bawah untuk melihat contoh gambar buku rusak atau tidak rusak:',
              style: TextStyle(fontSize: 13, color: Color(0xFF8F7A66)),
            ),
            const SizedBox(height: 16),

            // ===== KATEGORI: BUKU TIDAK RUSAK =====
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ExpansionTile(
                leading: Icon(
                  Icons.check_circle_outline,
                  color: Colors.green[700],
                ),
                title: const Text(
                  'Buku Tidak Rusak',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                backgroundColor: Colors.white,
                collapsedBackgroundColor: Colors.white,
                childrenPadding: const EdgeInsets.all(12),
                children: [
                  Wrap(
                    spacing: 12, 
                    runSpacing: 12,
                    children: [
                      'assets/images/buku_tidak_rusak/book1.jpg',
                      'assets/images/buku_tidak_rusak/book2.jpg',
                      'assets/images/buku_tidak_rusak/book3.jpg',
                      'assets/images/buku_tidak_rusak/book4.jpg',
                    ].map((imagePath) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.grey[300],
                            child: const Icon(
                              Icons.broken_image,
                              size: 40,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  // Keterangan tambahan
                  const Text(
                    'Contoh buku dalam kondisi baik, tidak ada kerusakan.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===== KATEGORI: BUKU RUSAK =====
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ExpansionTile(
                leading: Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red[700],
                ),
                title: const Text(
                  'Buku Rusak',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                backgroundColor: Colors.white,
                collapsedBackgroundColor: Colors.white,
                childrenPadding: const EdgeInsets.all(12),
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      'assets/images/buku_rusak/book.2.1.jpg',
                      'assets/images/buku_rusak/book2.2.jpg',
                      'assets/images/buku_rusak/book2.3.jpg',
                      'assets/images/buku_rusak/book2.4.jpg',
                    ].map((imagePath) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.grey[300],
                            child: const Icon(
                              Icons.broken_image,
                              size: 40,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Contoh buku dengan kerusakan fisik seperti halaman sobek, cover rusak, dll.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),

      // ========== BOTTOM NAVIGATION BAR ==========
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,    
        onTap: _onItemTapped,            
        type: BottomNavigationBarType.fixed, 
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF1E3A5F),
        unselectedItemColor: Colors.grey,        
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt_rounded),
            label: 'Scan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.info_outline_rounded),
            label: 'Tentang',
          ),
        ],
      ),
    );
  }
}