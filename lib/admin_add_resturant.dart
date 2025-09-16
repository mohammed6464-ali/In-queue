// ignore_for_file: unused_local_variable

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class AddRestaurantPage extends StatefulWidget {
  final String? restaurantId; // 👈 لو موجود معناها تعديل

  const AddRestaurantPage({super.key, this.restaurantId});

  @override
  State<AddRestaurantPage> createState() => _AddRestaurantPageState();
}

class _AddRestaurantPageState extends State<AddRestaurantPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController mapsUrlController = TextEditingController();
  final TextEditingController instagramController = TextEditingController(); // 👈 رابط إنستجرام

  File? _selectedImage;
  String? _currentImageUrl;
  bool _isLoading = false;

  final picker = ImagePicker();
  final firestore = FirebaseFirestore.instance;
  final storage = FirebaseStorage.instance;

  @override
  void initState() {
    super.initState();
    if (widget.restaurantId != null) {
      _loadRestaurantData();
    }
  }

  Future<void> _loadRestaurantData() async {
    try {
      final doc =
          await firestore.collection('restaurants').doc(widget.restaurantId).get();
      if (doc.exists) {
        final data = doc.data()!;
        nameController.text = data['name'] ?? '';
        emailController.text = data['email'] ?? '';
        passwordController.text = data['password'] ?? '';
        addressController.text = data['address'] ?? '';
        mapsUrlController.text = data['mapsUrl'] ?? '';
        instagramController.text = data['instagram'] ?? ''; // 👈 تحميل الرابط
        _currentImageUrl = data['image_url'] ?? '';
        setState(() {});
      }
    } catch (e) {
      debugPrint('Error loading restaurant: $e');
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }
Future<void> _saveRestaurant() async {
  if (nameController.text.trim().isEmpty ||
      emailController.text.trim().isEmpty ||
      addressController.text.trim().isEmpty ||
      mapsUrlController.text.trim().isEmpty ||
      instagramController.text.trim().isEmpty ||
      passwordController.text.trim().isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('يرجى ملء جميع الحقول المطلوبة')),
    );
    return;
  }

  setState(() => _isLoading = true);

  try {
    // ✅ check for duplicate password
    final pass = passwordController.text.trim();

    final existing = await firestore
        .collection('restaurants')
        .where('password', isEqualTo: pass)
        .get();

    // لو بيضيف جديد
    if (widget.restaurantId == null) {
      if (existing.docs.isNotEmpty) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ كلمة المرور مستخدمة بالفعل لمطعم آخر')),
        );
        return;
      }
    } else {
      // لو بيعدل → لازم نتأكد إن الباسورد مش بتاع مطعم تاني غيره
      if (existing.docs.any((doc) => doc.id != widget.restaurantId)) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ كلمة المرور مستخدمة بالفعل لمطعم آخر')),
        );
        return;
      }
    }

    String imageUrl = _currentImageUrl ?? '';

    if (_selectedImage != null) {
      String fileName =
          "restaurants/${DateTime.now().millisecondsSinceEpoch}.jpg";
      final uploadTask = await storage.ref(fileName).putFile(_selectedImage!);
      imageUrl = await uploadTask.ref.getDownloadURL();
    }

    if (widget.restaurantId == null) {
      // إضافة مطعم جديد
      await firestore.collection('restaurants').add({
        'name': nameController.text.trim(),
        'email': emailController.text.trim(),
        'password': pass,
        'address': addressController.text.trim(),
        'mapsUrl': mapsUrlController.text.trim(),
        'instagram': instagramController.text.trim(),
        'image_url': imageUrl,
        'created_at': FieldValue.serverTimestamp(),
      });

      await firestore.collection('activation_codes').doc('restaurant').set({
        'code': pass,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ تم إضافة المطعم بنجاح')),
      );
    } else {
      // تعديل مطعم موجود
      await firestore.collection('restaurants').doc(widget.restaurantId).update({
        'name': nameController.text.trim(),
        'email': emailController.text.trim(),
        'password': pass,
        'address': addressController.text.trim(),
        'mapsUrl': mapsUrlController.text.trim(),
        'instagram': instagramController.text.trim(),
        'image_url': imageUrl,
        'updated_at': FieldValue.serverTimestamp(),
      });

      await firestore.collection('activation_codes').doc('restaurant').set({
        'code': pass,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ تم تعديل المطعم بنجاح')),
      );
    }

    Navigator.pop(context);
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('حدث خطأ: $e')),
    );
  } finally {
    setState(() => _isLoading = false);
  }
}


  @override
  Widget build(BuildContext context) {
    const primaryColor =  Color(0xFF0E3B2E);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: primaryColor,
          title: Text(
            widget.restaurantId == null
                ? 'إضافة مطعم/كافيه'
                : 'تعديل مطعم/كافيه',
            style: const TextStyle(fontFamily: 'Tajawal'),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: _selectedImage != null
                      ? FileImage(_selectedImage!)
                      : (_currentImageUrl != null &&
                              _currentImageUrl!.isNotEmpty
                          ? NetworkImage(_currentImageUrl!)
                          : null),
                  child: (_selectedImage == null &&
                          (_currentImageUrl == null ||
                              _currentImageUrl!.isEmpty))
                      ? const Icon(Icons.camera_alt,
                          size: 40, color: Colors.white)
                      : null,
                ),
              ),
              const SizedBox(height: 20),
              _buildTextField(nameController, 'اسم المطعم/كافيه'),
              const SizedBox(height: 15),
              _buildTextField(emailController, 'البريد الإلكتروني'),
              const SizedBox(height: 15),
              _buildTextField(passwordController, 'كلمة المرور',
                  isPassword: true),
              const SizedBox(height: 15),
              _buildTextField(addressController, 'العنوان / الحي'),
              const SizedBox(height: 15),
              _buildTextField(mapsUrlController, 'رابط موقع المطعم (Google Maps)'),
              const SizedBox(height: 15),
              _buildTextField(instagramController, 'رابط إنستجرام المطعم'), // 👈 الحقل الجديد
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _isLoading ? null : _saveRestaurant,
                  child: Text(
                    _isLoading
                        ? (widget.restaurantId == null
                            ? 'جاري الإضافة...'
                            : 'جاري التعديل...')
                        : (widget.restaurantId == null
                            ? 'إضافة'
                            : 'حفظ التعديلات'),
                    style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 16,
                        color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint,
      {bool isPassword = false}) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none),
      ),
    );
  }
}
