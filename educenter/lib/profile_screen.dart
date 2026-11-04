import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const String _cloudName = 'eanfq0ec';
  static const String _uploadPreset = 'educonnect';

  final User? _user = FirebaseAuth.instance.currentUser;
  bool _isUploading = false;

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // Upload the picked image to Cloudinary and return its URL
  Future<String?> _uploadToCloudinary(File file) async {
    final uri =
        Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload');
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));
    final response = await request.send();
    final body = await response.stream.bytesToString();
    if (response.statusCode == 200) {
      return jsonDecode(body)['secure_url'] as String;
    }
    return null;
  }

  Future<void> _pickAndUpload() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null || _user == null) return;

    setState(() => _isUploading = true);
    try {
      final url = await _uploadToCloudinary(File(picked.path));
      if (url == null) {
        _showMessage('Upload failed. Check cloud name and preset.');
        return;
      }
      // Save the image URL in the user's Firestore document
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .set({'photoUrl': url}, SetOptions(merge: true));
      _showMessage('Profile photo updated');
    } catch (e) {
      _showMessage('Something went wrong, please try again');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Profile', style: TextStyle(color: Colors.white)),
      ),
      body: user == null
          ? const Center(
              child: Text('Not logged in',
                  style: TextStyle(color: Colors.white)))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() ?? {};
                final photoUrl = data['photoUrl'] as String?;
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      CircleAvatar(
                        radius: 55,
                        backgroundColor: Colors.blueGrey,
                        backgroundImage:
                            photoUrl != null ? NetworkImage(photoUrl) : null,
                        child: photoUrl == null
                            ? const Icon(Icons.person,
                                size: 55, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _isUploading ? null : _pickAndUpload,
                        icon: _isUploading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.upload),
                        label: Text(
                            _isUploading ? 'Uploading...' : 'Change photo'),
                      ),
                      const SizedBox(height: 28),
                      _infoTile('Name', data['name'] ?? user.displayName),
                      _infoTile('Username', data['username']),
                      _infoTile('Email', user.email),
                      _infoTile('Phone', data['phone']),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _infoTile(String label, dynamic value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value?.toString() ?? '-',
              style: const TextStyle(color: Colors.white, fontSize: 15)),
        ],
      ),
    );
  }
}