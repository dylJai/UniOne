import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'glass_container.dart';
import 'app_background.dart';

class AddFileScreen extends StatefulWidget {
  final String? courseCode;
  final String? courseName;
  const AddFileScreen({super.key, this.courseCode, this.courseName});

  @override
  State<AddFileScreen> createState() => _AddFileScreenState();
}

class _AddFileScreenState extends State<AddFileScreen> {
  final TextEditingController _fileNameController = TextEditingController();
  final User? user = FirebaseAuth.instance.currentUser;
  bool _isUploading = false;
  String? _selectedFilePath;
  String _fileSize = "0 KB";

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles();
    if (result != null) {
      setState(() {
        _selectedFilePath = result.files.first.path;
        _fileNameController.text = result.files.first.name;
        _fileSize = "${(result.files.first.size / 1024).toStringAsFixed(1)} KB";
      });
    }
  }

  Future<void> _saveFile() async {
    if (user == null || _selectedFilePath == null) return;
    setState(() => _isUploading = true);

    try {
      final file = File(_selectedFilePath!);
      final String name = DateTime.now().millisecondsSinceEpoch.toString();
      final storageRef = FirebaseStorage.instance.ref().child(
        'users/${user!.uid}/files/$name',
      );

      final uploadTask = await storageRef.putFile(file);
      final String url = await uploadTask.ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('files')
          .add({
            "title": _fileNameController.text,
            "courseCode": widget.courseCode ?? "General",
            "url": url,
            "size": _fileSize,
            "createdAt": FieldValue.serverTimestamp(),
          });

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text("Upload"),
          backgroundColor: Colors.transparent,
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickFile,
                child: GlassContainer(
                  height: 150,
                  borderRadius: 20,
                  child: Center(
                    child: Text(
                      _selectedFilePath == null
                          ? "Select File"
                          : "File Selected",
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _fileNameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: "File Name",
                  hintStyle: TextStyle(color: Colors.white54),
                ),
              ),
              const SizedBox(height: 40),
              _isUploading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _saveFile,
                      child: const Text("Upload to Cloud"),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
