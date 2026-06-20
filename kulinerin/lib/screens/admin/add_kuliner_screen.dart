import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/cloudinary_service.dart';

class AddKulinerScreen extends StatefulWidget {
  const AddKulinerScreen({super.key});

  @override
  State<AddKulinerScreen> createState() => _AddKulinerScreenState();
}

class _AddKulinerScreenState extends State<AddKulinerScreen> {
  final namaController = TextEditingController();
  final alamatController = TextEditingController();
  final deskripsiController = TextEditingController();
  
  // 1. Controller Baru
  final hargaController = TextEditingController();
  final jamBukaController = TextEditingController();
  
  final latitudeController = TextEditingController();
  final longitudeController = TextEditingController();
  
  final picker = ImagePicker();
  final cloudinary = CloudinaryService();

  File? selectedImage;
  bool isLoading = false;
  String imageUrl = "";

  Future<void> pickImage() async {
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (image == null) return;

    setState(() {
      selectedImage = File(image.path);
    });
  }

  Future<void> simpanKuliner() async {
    // 2. Validasi Diperbarui
    if (namaController.text.isEmpty ||
        alamatController.text.isEmpty ||
        deskripsiController.text.isEmpty ||
        hargaController.text.isEmpty ||
        jamBukaController.text.isEmpty ||
        latitudeController.text.isEmpty ||
        longitudeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Semua data harus diisi"),
        ),
      );
      return;
    }

    if (selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Pilih gambar dulu"),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      /// Upload ke Cloudinary
      final url = await cloudinary.uploadImage(
        selectedImage!,
      );

      if (url == null) {
        throw Exception("Upload gambar gagal");
      }

      imageUrl = url;

      /// 4. Simpan Firestore Diperbarui
      await FirebaseFirestore.instance.collection("kuliner").add({
        "nama": namaController.text.trim(),
        "alamat": alamatController.text.trim(),
        "deskripsi": deskripsiController.text.trim(),
        "harga": hargaController.text.trim(),
        "jamBuka": jamBukaController.text.trim(),
        "latitude": double.parse(latitudeController.text),
        "longitude": double.parse(longitudeController.text),
        "gambar": imageUrl,
        "createdAt": FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Kuliner berhasil ditambahkan"),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );
    }

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });
  }

  Widget input(
    String label,
    TextEditingController controller, {
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tambah Kuliner"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.deepOrange,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Tambah Tempat Kuliner",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Lengkapi informasi tempat makan sebelum disimpan.",
                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // CARD FORM
            Card(
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    input(
                      "Nama Kuliner",
                      namaController,
                    ),

                    input(
                      "Alamat",
                      alamatController,
                    ),

                    input(
                      "Deskripsi",
                      deskripsiController,
                      maxLines: 4,
                    ),

                    // 3. Tambahkan Field pada Form
                    input(
                      "Harga",
                      hargaController,
                    ),

                    input(
                      "Jam Operasional",
                      jamBukaController,
                    ),

                    input(
                      "Latitude",
                      latitudeController,
                      keyboard: TextInputType.number,
                    ),

                    input(
                      "Longitude",
                      longitudeController,
                      keyboard: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),

            /// Preview gambar
            Container(
              width: double.infinity,
              height: 220,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: Colors.grey.shade200,
              ),
              child: selectedImage == null
                  ? const Icon(
                      Icons.image,
                      size: 80,
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.file(
                        selectedImage!,
                        fit: BoxFit.cover,
                      ),
                    ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: pickImage,
                icon: const Icon(Icons.photo),
                label: const Text("Pilih Gambar"),
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                ),
                onPressed: isLoading ? null : simpanKuliner,
                icon: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  isLoading ? "Menyimpan..." : "Simpan Kuliner",
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}