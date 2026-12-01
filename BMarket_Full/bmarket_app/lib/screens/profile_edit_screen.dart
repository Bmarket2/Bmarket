import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final db = Supabase.instance.client;
  final nameController = TextEditingController();
  final usernameController = TextEditingController();
  final phoneController = TextEditingController();

  XFile? selectedImage;
  Uint8List? imageBytes;
  String? photoUrl;
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> loadProfile() async {
    try {
      final user = db.auth.currentUser;
      if (user == null) throw Exception('Silakan login terlebih dahulu.');

      final data = await db
          .from('bmarket_profiles')
          .select('full_name, username, phone, photo_url')
          .eq('id', user.id)
          .maybeSingle();

      if (data != null) {
        nameController.text = data['full_name'] ?? '';
        usernameController.text = data['username'] ?? '';
        phoneController.text = data['phone'] ?? '';
        photoUrl = data['photo_url'];
      } else {
        nameController.text =
            user.userMetadata?['full_name']?.toString() ?? '';
        phoneController.text =
            user.userMetadata?['phone']?.toString() ?? '';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat profil: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> choosePhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (bytes.length > 5 * 1024 * 1024) {
        throw Exception('Ukuran foto maksimal 5 MB.');
      }

      if (!mounted) return;

      setState(() {
        selectedImage = image;
        imageBytes = bytes;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih foto: $e')),
        );
      }
    }
  }

  Future<String?> uploadPhoto(String userId) async {
    if (selectedImage == null) return photoUrl;

    final extension = selectedImage!.name.split('.').last.toLowerCase();

    const mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    };

    final contentType = mimeTypes[extension];
    if (contentType == null) {
      throw Exception('Format foto harus JPG, PNG, atau WebP.');
    }

    final path =
        '$userId/${DateTime.now().microsecondsSinceEpoch}.$extension';

    await db.storage.from('bmarket-profiles').uploadBinary(
      path,
      imageBytes!,
      fileOptions: FileOptions(
        contentType: contentType,
        upsert: false,
      ),
    );

    return db.storage.from('bmarket-profiles').getPublicUrl(path);
  }

  Future<void> saveProfile() async {
    final user = db.auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama lengkap wajib diisi.')),
      );
      return;
    }

    setState(() => saving = true);

    try {
      final newPhotoUrl = await uploadPhoto(user.id);

      await db.from('bmarket_profiles').upsert({
        'id': user.id,
        'full_name': nameController.text.trim(),
        'username': usernameController.text.trim().isEmpty
            ? null
            : usernameController.text.trim(),
        'phone': phoneController.text.trim(),
        'photo_url': newPhotoUrl,
      }, onConflict: 'id');

      await db.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': nameController.text.trim(),
            'phone': phoneController.text.trim(),
          },
        ),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan profil: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: choosePhoto,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 55,
                          backgroundImage: imageBytes != null
                              ? MemoryImage(imageBytes!)
                              : (photoUrl != null && photoUrl!.isNotEmpty
                                  ? NetworkImage(photoUrl!)
                                  : null) as ImageProvider?,
                          child: imageBytes == null &&
                                  (photoUrl == null || photoUrl!.isEmpty)
                              ? const Icon(Icons.person, size: 55)
                              : null,
                        ),
                        const Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 18,
                            child: Icon(Icons.camera_alt, size: 19),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Center(child: Text('Ketuk foto untuk mengganti')),
                const SizedBox(height: 28),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama lengkap',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: usernameController,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor telepon',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: saving ? null : saveProfile,
                  child: saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan Perubahan'),
                ),
              ],
            ),
    );
  }
}
