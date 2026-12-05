import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class _Msg {
  final bool fromUser;
  final String text;
  final bool isError;
  _Msg(this.fromUser, this.text, {this.isError = false});
}

class DoubtScreen extends StatefulWidget {
  final String selectedClass;
  final String baseUrl;
  const DoubtScreen({
    super.key,
    required this.selectedClass,
    required this.baseUrl,
  });

  @override
  State<DoubtScreen> createState() => _DoubtScreenState();
}

class _DoubtScreenState extends State<DoubtScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();
  final List<_Msg> _messages = [];
  bool _isLoading = false;
  bool _isScanning = false;

  final List<String> _suggestions = [
    'নিউটনের প্রথম সূত্র কী?',
    'পিথাগোরাসের উপপাদ্য বুঝিয়ে দাও',
    'সালোকসংশ্লেষণ কী?',
  ];

  // Gemini sometimes returns markdown symbols; show plain text instead
  String _clean(String s) =>
      s.replaceAll('**', '').replaceAll(RegExp(r'^\* ', multiLine: true), '• ');

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // Lets the student choose camera or gallery
  void _chooseSource() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.white70),
              title: const Text('ক্যামেরা দিয়ে ছবি তুলুন',
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(ctx);
                _scanImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.white70),
              title: const Text('গ্যালারি থেকে নিন',
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(ctx);
                _scanImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  // On-device text recognition (ML Kit): runs on the phone, no internet needed
  Future<void> _scanImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;

    setState(() => _isScanning = true);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result =
          await recognizer.processImage(InputImage.fromFilePath(picked.path));
      final text = result.text.trim();
      if (!mounted) return;
      if (text.isEmpty) {
        _snack('কোনো লেখা পাওয়া যায়নি। স্পষ্ট ছাপা ইংরেজি লেখা বা সংখ্যার ছবি তুলুন।');
      } else {
        final shown = text.length > 1000 ? text.substring(0, 1000) : text;
        _controller.value = TextEditingValue(
          text: shown,
          selection: TextSelection.collapsed(offset: shown.length),
        );
        _snack('ছবি থেকে লেখা পাওয়া গেছে, দেখে নিন, তারপর পাঠান');
      }
    } catch (e) {
      if (mounted) _snack('ছবি পড়তে সমস্যা হয়েছে');
    } finally {
      await recognizer.close();
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(_Msg(true, text));
      _isLoading = true;
      _controller.clear();
    });
    _scrollToEnd();

    try {
      // Error bubbles are not part of the conversation history
      final history = _messages
          .where((m) => !m.isError)
          .map((m) => {'role': m.fromUser ? 'user' : 'model', 'text': m.text})
          .toList();

      final response = await http
          .post(
            Uri.parse('${widget.baseUrl}/api/ask'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'className': widget.selectedClass,
              'messages': history,
            }),
          )
          .timeout(const Duration(seconds: 45));

      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200) {
        setState(() => _messages.add(_Msg(false, _clean(json['answer']))));
      } else {
        setState(() => _messages.add(
            _Msg(false, 'সমস্যা: ${json['error'] ?? response.statusCode}',
                isError: true)));
      }
    } catch (e) {
      setState(() => _messages.add(_Msg(
          false, 'সার্ভারে সংযোগ হয়নি। সার্ভার ও ইন্টারনেট চেক করুন।',
          isError: true)));
    } finally {
      if (mounted) setState(() => _isLoading = false);
      _scrollToEnd();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Widget _bubble(_Msg m) {
    final color = m.isError
        ? const Color(0xFF7F1D1D)
        : m.fromUser
            ? Colors.blueAccent
            : const Color(0xFF1E293B);
    return Align(
      alignment: m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: SelectableText(
          m.text,
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('ডাউট সলভার',
            style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.smart_toy,
                            color: Colors.white24, size: 64),
                        const SizedBox(height: 12),
                        const Text(
                          'পড়াশোনার যেকোনো প্রশ্ন করো',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'ক্যামেরা আইকনে ছাপা ইংরেজি প্রশ্নের ছবি তুললে লেখা নিজে বসে যাবে',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: _suggestions
                              .map((s) => ActionChip(
                                    label: Text(s),
                                    backgroundColor: const Color(0xFF1E293B),
                                    labelStyle: const TextStyle(
                                        color: Colors.white70),
                                    onPressed: () => _send(s),
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == _messages.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('লিখছে...',
                                style: TextStyle(color: Colors.white38)),
                          ),
                        );
                      }
                      return _bubble(_messages[i]);
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 12, 10),
              child: Row(
                children: [
                  // Camera button: scan a question from a photo
                  IconButton(
                    onPressed: _isScanning ? null : _chooseSource,
                    icon: _isScanning
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.camera_alt,
                            color: Colors.white70),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      style: const TextStyle(color: Colors.white),
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'তোমার প্রশ্ন লেখো...',
                        hintStyle: const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: const Color(0xFF1E293B),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _isLoading ? null : () => _send(),
                    icon: const Icon(Icons.send, color: Colors.blueAccent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}