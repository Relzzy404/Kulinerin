import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../../services/cloudinary_service.dart';

class DetailKulinerScreen extends StatefulWidget {
  final Map<String, dynamic> data;

  const DetailKulinerScreen({
    super.key,
    required this.data,
  });

  @override
  State<DetailKulinerScreen> createState() => _DetailKulinerScreenState();
}

class _DetailKulinerScreenState extends State<DetailKulinerScreen> {
  bool isFavorite = false;

  double rating = 0;
  final komentarController = TextEditingController();
  
  // Variabel untuk fitur kamera & cloudinary
  final picker = ImagePicker();
  final cloudinary = CloudinaryService();
  File? reviewImage;
  String reviewImageUrl = "";

  // ScrollController untuk auto-scroll
  final ScrollController _scrollController = ScrollController();

  late final String uid;

  @override
  void initState() {
    super.initState();
    uid = FirebaseAuth.instance.currentUser!.uid;
    checkFavorite();
  }

  @override
  void dispose() {
    komentarController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> checkFavorite() async {
    final doc = await FirebaseFirestore.instance
        .collection('favorites')
        .doc(uid)
        .collection('items')
        .doc(widget.data['id'])
        .get();

    if (!mounted) return;

    setState(() {
      isFavorite = doc.exists;
    });
  }

  Future<void> toggleFavorite() async {
    final ref = FirebaseFirestore.instance
        .collection('favorites')
        .doc(uid)
        .collection('items')
        .doc(widget.data['id']);

    String message;

    try {
      if (isFavorite) {
        await ref.delete();
        message = "Dihapus dari favorit";

        if (!mounted) return;
        setState(() {
          isFavorite = false;
        });
      } else {
        await ref.set({
          'kulinerId': widget.data['id'],
          'nama': widget.data['nama'],
          'alamat': widget.data['alamat'],
          'gambar': widget.data['gambar'],
          'deskripsi': widget.data['deskripsi'],
          'latitude': widget.data['latitude'],
          'longitude': widget.data['longitude'],
        });

        message = "Ditambahkan ke favorit";

        if (!mounted) return;
        setState(() {
          isFavorite = true;
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Gagal: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> ambilFoto() async {
    final XFile? image = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
    );

    if (image == null) return;

    setState(() {
      reviewImage = File(image.path);
    });
  }

  Future<void> kirimReview() async {
    if (rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Pilih rating terlebih dahulu"),
        ),
      );
      return;
    }

    if (komentarController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Komentar tidak boleh kosong"),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final user = FirebaseAuth.instance.currentUser!;

      if (reviewImage != null) {
        final url = await cloudinary.uploadImage(
          reviewImage!,
        );

        if (url != null) {
          reviewImageUrl = url;
        }
      }

      await FirebaseFirestore.instance
          .collection("kuliner")
          .doc(widget.data['id'])
          .collection("reviews")
          .add({ 
        "userId": user.uid,
        "namaUser": user.email?.split("@")[0] ?? "User",
        "komentar": komentarController.text.trim(),
        "rating": rating,
        "imageReview": reviewImageUrl,
        "createdAt": FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance
          .collection("reviews")
          .add({
        "userId": user.uid,
        "kulinerId": widget.data['id'],
        "namaKuliner": widget.data['nama'], 
        "komentar": komentarController.text.trim(),
        "rating": rating,
        "imageReview": reviewImageUrl,
        "timestamp": FieldValue.serverTimestamp(),
      });

      komentarController.clear();
      reviewImage = null; 
      reviewImageUrl = ""; 

      setState(() {
        rating = 0;
      });

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Review berhasil dikirim"),
        ),
      );

      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: ${e.toString()}"),
        ),
      );
    }
  }

  Future<void> bukaMaps() async {
    final double lat = widget.data['latitude'];
    final double lng = widget.data['longitude'];

    final Uri uri = Uri.parse(
      'http://maps.google.com/maps?q=loc:$lat,$lng',
    );

    if (!await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    )) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Tidak dapat membuka Google Maps"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;

    return Scaffold(
      appBar: AppBar(
        title: Text(data['nama'] ?? 'Detail Kuliner'),
        actions: [
          IconButton(
            onPressed: toggleFavorite,
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: Colors.red,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          children: [
            // GAMBAR KULINER
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(25),
                bottomRight: Radius.circular(25),
              ),
              child: Image.network(
                data['gambar'] ?? '',
                height: 250,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Container(
                    height: 250,
                    color: Colors.grey.shade300,
                    child: const Icon(
                      Icons.restaurant,
                      size: 80,
                    ),
                  );
                },
              ),
            ),
            
            // STREAM BUILDER DIPINDAH KE SINI AGAR RATING BISA DIGUNAKAN DI SEMUA BAGIAN
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("kuliner")
                  .doc(widget.data['id'])
                  .collection("reviews")
                  .orderBy("createdAt", descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                // Kalkulasi Rating Otomatis
                final reviews = snapshot.hasData ? snapshot.data!.docs : [];
                double totalRating = 0;

                for (var doc in reviews) {
                  totalRating += (doc['rating'] as num).toDouble();
                }

                double averageRating = reviews.isEmpty ? 0 : totalRating / reviews.length;

                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // NAMA
                      Text(
                        data['nama'] ?? 'Tanpa Nama',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      
                      const SizedBox(height: 15),

                      // INFO CARD LENGKAP
                      Card(
                        elevation: 0,
                        color: Colors.orange.shade50,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    averageRating.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "(${reviews.length} Review)",
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, color: Colors.red),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(data['alamat'] ?? '-'),
                                  )
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(Icons.attach_money, color: Colors.green),
                                  const SizedBox(width: 8),
                                  Text(data['harga'] ?? '-'),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(Icons.access_time),
                                  const SizedBox(width: 8),
                                  Text(data['jamBuka'] ?? '-'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // DESKRIPSI
                      const SizedBox(height: 25),
                      const Text(
                        "Deskripsi",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Text(
                            data['deskripsi'] ?? 'Tidak ada deskripsi',
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ),

                      // MAPS & FAVORIT
                      const SizedBox(height: 25),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              onPressed: bukaMaps,
                              icon: const Icon(Icons.map),
                              label: const Text("Maps"),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isFavorite ? Colors.red.shade50 : Colors.deepOrange,
                                foregroundColor: isFavorite ? Colors.red : Colors.white,
                                elevation: isFavorite ? 0 : 2,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  side: isFavorite 
                                      ? const BorderSide(color: Colors.red) 
                                      : BorderSide.none,
                                ),
                              ),
                              onPressed: toggleFavorite,
                              icon: Icon(
                                isFavorite ? Icons.favorite : Icons.favorite_border,
                              ),
                              label: const Text("Favorit"),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 35),
                      const Divider(),
                      const SizedBox(height: 10),

                      // REVIEW SUMMARY DENGAN DATA OTOMATIS
                      Card(
                        color: Colors.amber.shade50,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)
                        ),
                        child: ListTile(
                          leading: const Icon(
                            Icons.star,
                            color: Colors.amber,
                            size: 40,
                          ),
                          title: Text(
                            averageRating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                            ),
                          ),
                          subtitle: Text("${reviews.length} Review"),
                        ),
                      ),
                      const SizedBox(height: 20),

                      const Text(
                        "Ulasan Pengguna",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),

                      // LIST REVIEW
                      if (reviews.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.rate_review, color: Colors.orange),
                              SizedBox(width: 10),
                              Text(
                                "Belum ada ulasan",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          children: reviews.map((doc) {
                            final review = doc.data() as Map<String, dynamic>;
                            final time = review['createdAt'] as Timestamp?;

                            return Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(15),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const CircleAvatar(
                                          radius: 16,
                                          child: Icon(Icons.person, size: 18),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            review['namaUser'] ?? 'User',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Row(
                                          children: List.generate(
                                            (review['rating'] ?? 0).toInt(),
                                            (index) => const Icon(
                                              Icons.star,
                                              color: Colors.amber,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          time == null
                                              ? "Baru saja"
                                              : "${time.toDate().day}/${time.toDate().month}/${time.toDate().year}",
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      review['komentar'] ?? '',
                                      style: const TextStyle(fontSize: 15),
                                    ),
                                    if ((review['imageReview'] ?? "").toString().isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: Image.network(
                                            review['imageReview'],
                                            height: 180,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                      // ==========================================
                      // --- FORM REVIEW ---
                      // ==========================================
                      const SizedBox(height: 30),
                      const Text(
                        "Tulis Ulasan",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),
                      
                      const Text(
                        "Bagaimana pengalamanmu?",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: List.generate(5, (index) {
                          return IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              setState(() {
                                rating = index + 1.0;
                              });
                            },
                            icon: Icon(
                              Icons.star,
                              size: 40,
                              color: index < rating ? Colors.amber : Colors.grey.shade300,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: komentarController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: "Ceritakan pengalamanmu...",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),

                      // TOMBOL KAMERA
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: ambilFoto,
                          icon: const Icon(Icons.camera_alt),
                          label: const Text("Tambahkan Foto (Opsional)"),
                        ),
                      ),

                  
                      if (reviewImage != null) ...[
                        const SizedBox(height: 20),
                        const Text(
                          "Preview Foto",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.file(
                            reviewImage!,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],

                      const SizedBox(height: 25),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(55),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: kirimReview,
                          icon: const Icon(Icons.send),
                          label: const Text(
                            "Kirim Review",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}