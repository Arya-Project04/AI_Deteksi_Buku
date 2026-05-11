import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

// Halaman Scan menggunakan StatefulWidget karena ada banyak state: gambar, hasil deteksi, loading, animasi, dll.
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage>
    with SingleTickerProviderStateMixin {
  // Interpreter TensorFlow Lite untuk menjalankan model AI
  Interpreter? _interpreter;
  // File gambar yang diambil dari kamera/galeri
  File? _image;

  List<Detection> detections = [];
  List<String> labels = [];
  bool _isLoading = false;

  final int inputSize = 640;
  final int numClasses = 2; // Hanya 2 kelas: buku rusak & tidak rusak
  final double confThreshold = 0.1;
  final double iouThreshold = 0.1;

  int originalWidth = 0;
  int originalHeight = 0;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  // Warna kelas: coklat untuk rusak, biru tua untuk tidak rusak
  static const List<Color> _classColors = [
    Color.fromARGB(255, 21, 75, 145), // index 0 → (buku tidak rusak)
    Color.fromARGB(255, 173, 18, 18), // index 1 → (buku rusak)
  ];

  @override
  void initState() {
    super.initState();
    // Inisialisasi animasi
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    // Memuat model AI dari asset
    loadModel();
  }

  @override
  void dispose() {
    _animController.dispose();
    _interpreter?.close();
    super.dispose();
  }

  // ======================= LOAD MODEL & LABEL =======================
  Future<void> loadModel() async {
    _interpreter = await Interpreter.fromAsset('assets/best_int8.tflite');
    await loadLabels();
  }

  Future<void> loadLabels() async {
    // labels.txt berisi dua baris: Buku Rusak\nBuku Tidak Rusak
    final data = await DefaultAssetBundle.of(
      context,
    ).loadString("assets/labels.txt");
    labels = data.split('\n').where((e) => e.trim().isNotEmpty).toList();
    if (labels.length != 2) {
      // Fallback jika labels tidak sesuai
      labels = ['Buku Rusak', 'Buku Tidak Rusak'];
    }
  }

  // ======================= AMBIL GAMBAR (KAMERA / GALERI) =======================
  Future<void> pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 85,
      preferredCameraDevice: CameraDevice.rear,
    );

    if (picked != null) {
      setState(() {
        _image = File(picked.path);
        detections = [];
        _isLoading = true;
      });

      _animController.reset();

      img.Image decoded = img.decodeImage(_image!.readAsBytesSync())!;
      originalWidth = decoded.width;
      originalHeight = decoded.height;

      await Future.delayed(const Duration(milliseconds: 80));
      runModel(_image!);
    }
  }

  // ======================= PREPROSES GAMBAR =======================
  // Mengubah file gambar menjadi Float32List yang siap dimasukkan ke model
  Float32List preprocess(File imageFile) {
    img.Image image = img.decodeImage(imageFile.readAsBytesSync())!;
    img.Image resized = img.copyResize(
      image,
      width: inputSize,
      height: inputSize,
    );
    var input = Float32List(1 * inputSize * inputSize * 3);
    int index = 0;
    for (int y = 0; y < inputSize; y++) {
      for (int x = 0; x < inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        input[index++] = pixel.r / 255.0;
        input[index++] = pixel.g / 255.0;
        input[index++] = pixel.b / 255.0;
      }
    }
    return input;
  }

  // ======================= INFERENSI MODEL =======================
  void runModel(File imageFile) async {
    if (_interpreter == null) return;

    try {
      var input = preprocess(imageFile);
      var outputShape = _interpreter!.getOutputTensor(0).shape;
      print("Output shape: $outputShape");

      int numChannels = outputShape[1];
      int numPredictions = outputShape[2];
      var output = List.generate(
        outputShape[0],
        (_) =>
            List.generate(numChannels, (_) => List.filled(numPredictions, 0.0)),
      );

      _interpreter!.run(input.reshape([1, 640, 640, 3]), output);

      List<Detection> results = [];
      const double thresh = 0.3;

      for (int i = 0; i < numPredictions; i++) {
        double maxScore = 0;
        int classIndex = -1;
        for (int c = 0; c < numClasses; c++) {
          double classScore = output[0][4 + c][i];
          if (classScore > maxScore) {
            maxScore = classScore;
            classIndex = c;
          }
        }
        if (maxScore > thresh) {
          double x = output[0][0][i] * originalWidth;
          double y = output[0][1][i] * originalHeight;
          double w = output[0][2][i] * originalWidth;
          double h = output[0][3][i] * originalHeight;
          results.add(
            Detection(
              x: x,
              y: y,
              w: w,
              h: h,
              confidence: maxScore,
              classIndex: classIndex,
            ),
          );
        }
      }

      setState(() {
        detections = nonMaxSuppression(results);
        _isLoading = false;
      });
    } catch (e, stack) {
      print("Error in runModel: $e");
      print(stack);
      setState(() {
        _isLoading = false;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Gagal memproses gambar: $e")));
      });
    }
  }

  List<Detection> nonMaxSuppression(List<Detection> boxes) {
    boxes.sort((a, b) => b.confidence.compareTo(a.confidence));
    List<Detection> finalBoxes = [];
    for (var box in boxes) {
      bool keep = true;
      for (var selected in finalBoxes) {
        if (iou(box, selected) > iouThreshold) {
          keep = false;
          break;
        }
      }
      if (keep) finalBoxes.add(box);
    }
    return finalBoxes;
  }

  double iou(Detection a, Detection b) {
    double x1 = max(a.left, b.left);
    double y1 = max(a.top, b.top);
    double x2 = min(a.right, b.right);
    double y2 = min(a.bottom, b.bottom);
    double interArea = max(0, x2 - x1) * max(0, y2 - y1);
    double unionArea = a.area + b.area - interArea;
    return unionArea == 0 ? 0 : interArea / unionArea;
  }

  Color _colorForClass(int index) {
    if (index < 0 || index >= _classColors.length)
      return const Color.fromARGB(255, 103, 150, 232);
    return _classColors[index];
  }

  // ======================= BOTTOM SHEET PEMILIH SUMBER GAMBAR =======================
  void _showSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2C3E50).withOpacity(0.12),
              blurRadius: 24,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          20,
          24,
          20 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFBBD4FF),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 20),
            const Icon(
              Icons.auto_stories_rounded,
              size: 32,
              color: Color(0xFF8B5A2B),
            ),
            const SizedBox(height: 12),
            const Text(
              "Pilih Sumber Gambar",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2C3E50),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Ambil foto buku atau pilih dari galeri",
              style: TextStyle(fontSize: 13, color: const Color(0xFF8F7A66)),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _sourceButton(
                    icon: Icons.camera_alt_outlined,
                    label: "Kamera",
                    color: const Color(0xFF1E3A5F),
                    onTap: () {
                      Navigator.pop(context);
                      pickImage(ImageSource.camera);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _sourceButton(
                    icon: Icons.photo_library_outlined,
                    label: "Galeri",
                    color: const Color(0xFF8B5A2B),
                    onTap: () {
                      Navigator.pop(context);
                      pickImage(ImageSource.gallery);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // Tombol di dalam bottom sheet (Kamera / Galeri)
  Widget _sourceButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withOpacity(0.12), color.withOpacity(0.04)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withOpacity(0.4), width: 1.2),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tombol di dalam bottom sheet (Kamera / Galeri)
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmall = size.height < 700;

    return Scaffold(
      backgroundColor: const Color(0xFFBBD4FF),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [const Color(0xFFBBD4FF), const Color(0xFFF4EFE6)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ======================= HEADER =======================
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: isSmall ? 12 : 16,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1E3A5F).withOpacity(0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Color(0xFF1E3A5F),
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Scan Buku",
                          style: TextStyle(
                            fontSize: isSmall ? 22 : 24,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF2C3E50),
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B5A2B),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "AI Deteksi Kerusakan Buku",
                              style: TextStyle(
                                fontSize: 11,
                                color: const Color(0xFF8F7A66),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Area gambar
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _image == null
                      ? _emptyState()
                      : _imageWithDetections(size),
                ),
              ),

              // Panel bawah
              _bottomPanel(size, isSmall),
            ],
          ),
        ),
      ),
    );
  }

  // Tampilan ketika belum ada gambar yang dipilih
  Widget _emptyState() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A5F).withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF1E3A5F).withOpacity(0.1),
                  const Color(0xFF8B5A2B).withOpacity(0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.book_rounded,
              size: 56,
              color: Color(0xFF8B5A2B),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "Belum ada gambar buku",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF2C3E50),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Ambil foto atau pilih dari galeri\nuntuk mendeteksi kerusakan buku",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: const Color(0xFF8F7A66),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // Menampilkan gambar dengan overlay bounding box hasil deteksi
  Widget _imageWithDetections(Size size) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenW = constraints.maxWidth;
            final screenH = constraints.maxHeight;
            final scale = screenW / originalWidth;
            final imgH = originalHeight * scale;
            final offsetY = (screenH - imgH) / 2;

            return Stack(
              children: [
                Center(
                  child: Image.file(
                    _image!,
                    width: screenW,
                    height: screenH,
                    fit: BoxFit.contain,
                  ),
                ),
                if (_isLoading)
                  Container(
                    color: Colors.black.withOpacity(0.6),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 36,
                              height: 36,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Color(0xFF1E3A5F),
                                ),
                              ),
                            ),
                            SizedBox(height: 12),
                            Text(
                              "Menganalisis...",
                              style: TextStyle(
                                color: Color(0xFF2C3E50),
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (!_isLoading)
                  ...detections.map((det) {
                    final color = _colorForClass(det.classIndex);
                    final left = det.left * scale;
                    final top = offsetY + det.top * scale;
                    final w = det.w * scale;
                    final h = det.h * scale;

                    if (top < 0 || left < 0) return const SizedBox.shrink();

                    return FadeTransition(
                      opacity: _fadeAnim,
                      child: ScaleTransition(
                        scale: _scaleAnim,
                        child: Positioned(
                          left: left,
                          top: top,
                          width: w,
                          height: h,
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: color, width: 3),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: color.withOpacity(0.4),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Transform.translate(
                                offset: const Offset(0, -28),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [color, color.withOpacity(0.85)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withOpacity(0.4),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    labels.isNotEmpty &&
                                            det.classIndex < labels.length
                                        ? "${labels[det.classIndex]}  ${(det.confidence * 100).toStringAsFixed(1)}%"
                                        : "${(det.confidence * 100).toStringAsFixed(1)}%",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
              ],
            );
          },
        ),
      ),
    );
  }

  // Panel bawah berisi daftar hasil deteksi dan tombol besar "Ambil Gambar Buku"
  Widget _bottomPanel(Size size, bool isSmall) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        isSmall ? 12 : 16,
        20,
        isSmall ? 12 : 20 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A5F).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (detections.isNotEmpty) ...[
            Row(
              children: [
                Container(
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E3A5F), Color(0xFF8B5A2B)],
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  "HASIL DETEKSI",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFA89C8A),
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: detections.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final det = detections[i];
                  final color = _colorForClass(det.classIndex);
                  final label =
                      labels.isNotEmpty && det.classIndex < labels.length
                      ? labels[det.classIndex]
                      : "Kelas ${det.classIndex}";
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          color.withOpacity(0.12),
                          color.withOpacity(0.04),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: color.withOpacity(0.5),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "$label  ${(det.confidence * 100).toStringAsFixed(1)}%",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: color,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: isSmall ? 12 : 16),
          ],
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: _showSourceSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E3A5F), Color(0xFF2C4E6E)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E3A5F).withOpacity(0.4),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "Ambil Gambar Buku",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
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

// Kelas untuk menyimpan data hasil deteksi (bounding box + confidence + kelas)
class Detection {
  final double x, y, w, h, confidence;
  final int classIndex;

  Detection({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.confidence,
    required this.classIndex,
  });

  // Konversi dari format center (x,y) + width/height ke format left, top, right, bottom
  double get left => max(0, x - w / 2);
  double get top => max(0, y - h / 2);
  double get right => x + w / 2;
  double get bottom => y + h / 2;
  double get area => w * h;
}
