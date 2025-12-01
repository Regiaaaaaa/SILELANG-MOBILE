import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // Tambahkan ini untuk kIsWeb
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class TambahDataPage extends StatefulWidget {
  const TambahDataPage({super.key});

  @override
  State<TambahDataPage> createState() => _TambahDataPageState();
}

class _TambahDataPageState extends State<TambahDataPage> {
  final _formKey = GlobalKey<FormState>();

  // Controller untuk input form
  final TextEditingController namaCtrl = TextEditingController();
  final TextEditingController hargaCtrl = TextEditingController();
  final TextEditingController deskripsiCtrl = TextEditingController();
  final TextEditingController lokasiCtrl = TextEditingController();
  final TextEditingController waktuCtrl = TextEditingController();
  final TextEditingController waktuSelesaiCtrl = TextEditingController();

  // PERUBAHAN: Gunakan XFile untuk cross-platform
  XFile? _imageFile;
  Uint8List? _webImage; // Untuk menyimpan bytes gambar di web
  
  List<Map<String, dynamic>> _categories = [];
  String? _selectedCategory;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  /// Ambil kategori dari API
  Future<void> _loadCategories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/kategori'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("Kategori response: $data");

        if (data['success'] == true) {
          setState(() {
            _categories = List<Map<String, dynamic>>.from(
              data['data'] ?? data['kategori'] ?? [],
            );
            _isLoading = false;
          });
        }
      } else {
        throw Exception('Failed to load categories');
      }
    } catch (e) {
      print('Error loading categories: $e');
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackbar('Gagal memuat kategori');
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  /// PERUBAHAN: Ambil gambar dengan support web
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _imageFile = pickedFile;
      });

      // Jika web, baca bytes untuk preview
      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _webImage = bytes;
        });
      }
    }
  }

  Future<void> _pickDateTime() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (pickedTime != null) {
        final dateTime = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
        setState(() {
          waktuCtrl.text = DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime);
        });
      }
    }
  }

  Future<void> _pickDateTimeSelesai() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (pickedTime != null) {
        final dateTime = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
        setState(() {
          waktuSelesaiCtrl.text =
              DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime);
        });
      }
    }
  }

  /// PERUBAHAN: Simpan data dengan support web
  Future<void> _simpanData() async {
    if (_formKey.currentState!.validate() && _selectedCategory != null) {
      if (_imageFile == null) {
        _showErrorSnackbar('Harap pilih gambar');
        return;
      }

      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');
        final userId = prefs.getInt('user_id');

        var request = http.MultipartRequest(
          'POST',
          Uri.parse('http://127.0.0.1:8000/api/barang'),
        );

        request.headers['Authorization'] = 'Bearer $token';
        request.headers['Accept'] = 'application/json';

        request.fields['nama_barang'] = namaCtrl.text;
        request.fields['harga_awal'] = hargaCtrl.text;
        request.fields['deskripsi'] = deskripsiCtrl.text;
        request.fields['lokasi'] = lokasiCtrl.text;
        request.fields['tgl_mulai'] = waktuCtrl.text;
        request.fields['kategori_id'] = _selectedCategory!;
        request.fields['user_id'] = userId.toString();
        request.fields['tgl_selesai'] = waktuSelesaiCtrl.text;

        // PERUBAHAN: Upload file support web dan mobile
        if (kIsWeb) {
          // Untuk web, gunakan bytes
          final bytes = await _imageFile!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes(
            'gambar',
            bytes,
            filename: _imageFile!.name,
          ));
        } else {
          // Untuk mobile, gunakan path
          var imageFile = await http.MultipartFile.fromPath(
            'gambar',
            _imageFile!.path,
          );
          request.files.add(imageFile);
        }

        var response = await request.send();
        var responseData = await response.stream.toBytes();
        var responseString = String.fromCharCodes(responseData);
        var result = json.decode(responseString);

        if (response.statusCode == 200 && result['success']) {
          Navigator.pop(context, true);
        } else {
          _showErrorSnackbar(result['message'] ?? 'Gagal menambah data');
        }
      } catch (e) {
        print('Error saving data: $e');
        _showErrorSnackbar('Terjadi kesalahan: $e');
      }
    } else if (_selectedCategory == null) {
      _showErrorSnackbar('Harap pilih kategori');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text(
          "Tambah Barang",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    _buildTextField(namaCtrl, "Nama Barang", "Nama Product"),
                    _buildTextField(hargaCtrl, "Harga Awal", "Harga Awal",
                        keyboard: TextInputType.number),

                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Kategori",
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: _selectedCategory,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            items: _categories.map((category) {
                              return DropdownMenuItem<String>(
                                value: category['id'].toString(),
                                child: Text(
                                  category['nama_kategori'] ??
                                      category['nama'] ??
                                      category['name'] ??
                                      'Unknown',
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedCategory = value;
                              });
                            },
                            validator: (value) {
                              if (value == null) {
                                return "Kategori wajib dipilih";
                              }
                              return null;
                            },
                            hint: const Text("Pilih Kategori"),
                          ),
                        ],
                      ),
                    ),

                    _buildTextField(
                        deskripsiCtrl, "Deskripsi", "Keterangan Product",
                        maxLines: 3),
                    _buildTextField(lokasiCtrl, "Lokasi", "Lokasi Product"),

                    GestureDetector(
                      onTap: _pickDateTime,
                      child: AbsorbPointer(
                        child: _buildTextField(
                            waktuCtrl, "Waktu Mulai", "Pilih tanggal & waktu"),
                      ),
                    ),
                    const SizedBox(height: 16),

                    GestureDetector(
                      onTap: _pickDateTimeSelesai,
                      child: AbsorbPointer(
                        child: _buildTextField(waktuSelesaiCtrl,
                            "Waktu Selesai", "Pilih tanggal & waktu selesai"),
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// PERUBAHAN: Upload gambar dengan support web
                    const Text("Upload Gambar",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 150,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _imageFile == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.camera_alt_outlined,
                                      size: 40, color: Colors.grey),
                                  SizedBox(height: 8),
                                  Text("Browse to upload"),
                                  Text("Choose File",
                                      style: TextStyle(
                                          color: Colors.blue,
                                          fontWeight: FontWeight.bold)),
                                ],
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: kIsWeb
                                    ? Image.memory(
                                        _webImage!,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      )
                                    : Image.file(
                                        File(_imageFile!.path),
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _simpanData,
                      child:
                          const Text("Kirim", style: TextStyle(fontSize: 16)),
                    )
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTextField(
      TextEditingController controller, String label, String hint,
      {TextInputType keyboard = TextInputType.text, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            keyboardType: keyboard,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hint,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            validator: (val) {
              if (val == null || val.isEmpty) return "$label wajib diisi";
              if (keyboard == TextInputType.number &&
                  int.tryParse(val) == null) {
                return "$label harus berupa angka";
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}