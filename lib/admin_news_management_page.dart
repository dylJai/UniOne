import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'app_background.dart';
import 'glass_container.dart';

class AdminNewsManagementPage extends StatefulWidget {
  const AdminNewsManagementPage({super.key});

  @override
  State<AdminNewsManagementPage> createState() =>
      _AdminNewsManagementPageState();
}

class _AdminNewsManagementPageState extends State<AdminNewsManagementPage> {
  String _selectedTab = "News";

  // Opens the form inside this same file
  void _openCreateForm([Map<String, dynamic>? data, String? id]) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePostForm(existingData: data, docId: id),
      ),
    );
  }

  void _deletePost(String docId) {
    FirebaseFirestore.instance.collection('announcements').doc(docId).delete();
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 90),
          child: FloatingActionButton(
            backgroundColor: Colors.blueAccent,
            onPressed: () => _openCreateForm(),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // --- HEADER ---
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const CircleAvatar(
                        backgroundColor: Colors.white12,
                        child: Icon(Icons.arrow_back, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 20),
                    const Text(
                      "Management Console",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              // --- TAB TOGGLE ---
              Container(
                height: 45,
                margin: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Row(children: [_buildTab("News"), _buildTab("Update")]),
              ),

              // --- LIST OF POSTS ---
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('announcements')
                      .where('type', isEqualTo: _selectedTab)
                      .orderBy('date', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Text(
                            "Index Required: Check your console for the link to enable this list.",
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      );
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Text(
                          "No $_selectedTab items found",
                          style: const TextStyle(color: Colors.white54),
                        ),
                      );
                    }

                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 120),
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        final doc = snapshot.data!.docs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        return _buildAdminCard(data, doc.id);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String title) {
    bool isSelected = _selectedTab == title;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = title),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white24 : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white54,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAdminCard(Map<String, dynamic> data, String docId) {
    bool isPublished = data['status'] == 'Published';
    String formattedDate = "";
    if (data['date'] != null) {
      DateTime dt = (data['date'] as Timestamp).toDate();
      formattedDate = DateFormat('dd MMM').format(dt);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        borderRadius: 25,
        child: Padding(
          padding: const EdgeInsets.all(18.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  formattedDate,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['title'] ?? "No Title",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      isPublished ? "PUBLISHED" : "DRAFT",
                      style: TextStyle(
                        color: isPublished
                            ? Colors.greenAccent
                            : Colors.orangeAccent,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_note, color: Colors.white70),
                onPressed: () => _openCreateForm(data, docId),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_sweep_outlined,
                  color: Colors.redAccent,
                ),
                onPressed: () => _deletePost(docId),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ====================================================
// INTERNAL WIDGET: THE ACTUAL FORM
// ====================================================
class CreatePostForm extends StatefulWidget {
  final Map<String, dynamic>? existingData;
  final String? docId;
  const CreatePostForm({super.key, this.existingData, this.docId});

  @override
  State<CreatePostForm> createState() => _CreatePostFormState();
}

class _CreatePostFormState extends State<CreatePostForm> {
  final _formKey = GlobalKey<FormState>();
  String _postType = "News";
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _authorCtrl = TextEditingController();
  final TextEditingController _contentCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  File? _selectedFile;
  String? _fileName;
  String? _existingFileUrl;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      _postType = widget.existingData!['type'] ?? "News";
      _titleCtrl.text = widget.existingData!['title'] ?? "";
      _authorCtrl.text = widget.existingData!['author'] ?? "";
      _contentCtrl.text = widget.existingData!['content'] ?? "";
      if (widget.existingData!['date'] != null)
        _selectedDate = (widget.existingData!['date'] as Timestamp).toDate();
      _existingFileUrl = widget.existingData!['fileUrl'];
      _fileName = widget.existingData!['attachmentName'];
    }
  }

  Future<void> _pickFile() async {
    try {
      if (_postType == "News") {
        final XFile? image = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 70,
        );
        if (image != null)
          setState(() {
            _selectedFile = File(image.path);
            _fileName = image.name;
          });
      } else {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'doc', 'docx'],
        );
        if (result != null)
          setState(() {
            _selectedFile = File(result.files.single.path!);
            _fileName = result.files.single.name;
          });
      }
    } catch (e) {
      debugPrint("Pick error: $e");
    }
  }

  Future<String?> _uploadFile() async {
    if (_selectedFile == null) return _existingFileUrl;
    try {
      final storageRef = FirebaseStorage.instance.ref().child(
        'uploads/${DateTime.now().millisecondsSinceEpoch}_$_fileName',
      );
      await storageRef.putFile(_selectedFile!);
      return await storageRef.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  Future<void> _savePost(String status) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isUploading = true);
    String? downloadUrl = await _uploadFile();
    final data = {
      'type': _postType,
      'title': _titleCtrl.text,
      'author': _authorCtrl.text,
      'content': _contentCtrl.text,
      'date': Timestamp.fromDate(_selectedDate),
      'status': status,
      'fileUrl': downloadUrl,
      'attachmentName': _fileName,
      'imageUrl': (_postType == "News") ? downloadUrl : null,
    };

    if (widget.docId != null) {
      await FirebaseFirestore.instance
          .collection('announcements')
          .doc(widget.docId)
          .update(data);
    } else {
      await FirebaseFirestore.instance.collection('announcements').add(data);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            "Create Post",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabel("Category"),
                Row(
                  children: [
                    _typeTab("News"),
                    const SizedBox(width: 15),
                    _typeTab("Update"),
                  ],
                ),
                _buildLabel("Title"),
                _buildInput(_titleCtrl, "Enter headline..."),
                _buildLabel("Content"),
                _buildInput(_contentCtrl, "Details...", maxLines: 5),
                const SizedBox(height: 20),
                _buildUploadArea(),
                const SizedBox(height: 30),
                _isUploading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: _btn(
                              "Draft",
                              Colors.white24,
                              () => _savePost("Draft"),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: _btn(
                              "Publish",
                              Colors.blueAccent,
                              () => _savePost("Published"),
                            ),
                          ),
                        ],
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeTab(String type) {
    bool isSelected = _postType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _postType = type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.blueAccent : Colors.white10,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Center(
            child: Text(type, style: const TextStyle(color: Colors.white)),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String t) => Padding(
    padding: const EdgeInsets.only(top: 15, bottom: 8),
    child: Text(
      t,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    ),
  );
  Widget _buildInput(TextEditingController c, String h, {int maxLines = 1}) =>
      GlassContainer(
        borderRadius: 15,
        child: TextFormField(
          controller: c,
          maxLines: maxLines,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: h,
            hintStyle: const TextStyle(color: Colors.white38),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      );
  Widget _buildUploadArea() => GestureDetector(
    onTap: _pickFile,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Icon(
            _postType == "News" ? Icons.image : Icons.picture_as_pdf,
            color: Colors.blueAccent,
            size: 40,
          ),
          const SizedBox(height: 10),
          Text(
            _fileName ?? "Select Attachment",
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    ),
  );
  Widget _btn(String l, Color c, VoidCallback o) => GestureDetector(
    onTap: o,
    child: Container(
      height: 55,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Center(
        child: Text(
          l,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ),
  );
}

// Keep your _buildBottomDashboard below...
