import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/cloudinary_service.dart';

class EditKulinerScreen extends StatefulWidget {
  final String id;
  final Map<String, dynamic> data;

  const EditKulinerScreen({super.key, required this.id, required this.data});

  @override
  State<EditKulinerScreen> createState() => _EditKulinerScreenState();
}

class _EditKulinerScreenState extends State<EditKulinerScreen> {
  late TextEditingController namaController;
  late TextEditingController alamatController;
  late TextEditingController deskripsiController;
  
  // 1. Tambahkan controller baru (tanpa menuController)
  late TextEditingController hargaController;
  late TextEditingController jamBukaController;
  
  late TextEditingController latitudeController;
  late TextEditingController longitudeController;

  final ImagePicker picker = ImagePicker();
  final CloudinaryService cloudinary = CloudinaryService();

  File? selectedImage;

  late String imageUrl;

  bool isLoading = false;

  @override
  void initState() {
    super.initState();

    imageUrl = widget.data["gambar"] ?? "";

    namaController = TextEditingController(text: widget.data["nama"]);
    alamatController = TextEditingController(text: widget.data["alamat"]);
    deskripsiController = TextEditingController(text: widget.data["deskripsi"]);
    
    // 2. Inisialisasi controller baru dengan data dari Firestore
    hargaController = TextEditingController(text: widget.data["harga"] ?? "");
    jamBukaController = TextEditingController(text: widget.data["jamBuka"] ?? "");

    latitudeController = TextEditingController(
      text: widget.data["latitude"].toString(),
    );
    longitudeController = TextEditingController(
      text: widget.data["longitude"].toString(),
    );
  }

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

  Future<void> updateKuliner() async {
    setState(() {
      isLoading = true;
    });

    try {
      if (selectedImage != null) {
        final url = await cloudinary.uploadImage(selectedImage!);

        if (url != null) {
          imageUrl = url;
        }
      }

      // 3. Update Firestore dengan data baru (tanpa menu)
      await FirebaseFirestore.instance
          .collection("kuliner")
          .doc(widget.id)
          .update({
            "nama": namaController.text.trim(),
            "alamat": alamatController.text.trim(),
            "deskripsi": deskripsiController.text.trim(),
            "harga": hargaController.text.trim(),
            "jamBuka": jamBukaController.text.trim(),
            "latitude": double.parse(latitudeController.text),
            "longitude": double.parse(longitudeController.text),
            "gambar": imageUrl,
          });

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Data berhasil diperbarui")));

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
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
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Kuliner")),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            Container(
              width: double.infinity,
              height: 220,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: Colors.grey.shade200,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: selectedImage != null
                    ? Image.file(selectedImage!, fit: BoxFit.cover)
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.restaurant, size: 80),
                      ),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: pickImage,
                icon: const Icon(Icons.photo_camera),
                label: const Text("Ganti Gambar"),
              ),
            ),

            const SizedBox(height: 25),

            input("Nama", namaController),
            input("Alamat", alamatController),
            input("Deskripsi", deskripsiController, maxLines: 4),
            
            // 4. Tampilkan 2 field baru di Form (tanpa Menu Unggulan)
            input("Harga", hargaController),
            input("Jam Operasional", jamBukaController),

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

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : updateKuliner,

                icon: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),

                label: Text(isLoading ? "Menyimpan..." : "Update Kuliner"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}