import 'package:flutter/material.dart';
import 'package:emotionapp/services/api_service.dart';
import 'package:emotionapp/screens/auth_screen.dart';

class StudentScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const StudentScreen({super.key, required this.user});

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  int _idx = 0;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      StudentHomeTab(user: widget.user),
      StudentAnalyzeTab(),              // ✅ Tab phân tích tự do
      StudentProfileTab(user: widget.user),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff1565C0),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(children: [
          Icon(Icons.school, size: 20),
          SizedBox(width: 8),
          Text("Cổng sinh viên",
              style: TextStyle(fontWeight: FontWeight.bold)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => const AuthScreen())),
          ),
        ],
      ),
      body: _screens[_idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        selectedItemColor: const Color(0xff1565C0),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _idx = i),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.rate_review_outlined),
              activeIcon: Icon(Icons.rate_review),
              label: "Đánh giá"),
          BottomNavigationBarItem(
              icon: Icon(Icons.psychology_outlined),
              activeIcon: Icon(Icons.psychology),
              label: "Phân tích"),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: "Hồ sơ"),
        ],
      ),
    );
  }
}

/* ═══════════════════════════════════════════════════════════
   TAB 1 — DANH SÁCH MÔN HỌC & ĐÁNH GIÁ
═══════════════════════════════════════════════════════════ */

class StudentHomeTab extends StatefulWidget {
  final Map<String, dynamic> user;
  const StudentHomeTab({super.key, required this.user});

  @override
  State<StudentHomeTab> createState() => _StudentHomeTabState();
}

class _StudentHomeTabState extends State<StudentHomeTab> {
  final ApiService _api = ApiService();
  List<dynamic> _subjects = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _api.getStudentSubjects(widget.user["id"]);
      setState(() { _subjects = data; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _openReview(Map<String, dynamic> subject) async {
    final result = await Navigator.push(context,
        MaterialPageRoute(builder: (_) => ReviewScreen(
          user: widget.user, subject: subject)));
    if (result == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xffe8f0fe), Color(0xffffffff)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Banner chào mừng
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [Color(0xff1565C0), Color(0xff1976D2)]),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.white24, radius: 26,
                          child: Text(
                            (widget.user["full_name"] ?? "S")[0],
                            style: const TextStyle(fontSize: 22,
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Xin chào, ${widget.user['full_name'] ?? ''}!",
                                style: const TextStyle(color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                "Mã SV: ${widget.user['student_id'] ?? ''}  |  ${widget.user['class_name'] ?? ''}",
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Thống kê nhanh
                  Row(
                    children: [
                      Expanded(child: _statCard(
                        "${_subjects.length}",
                        "Môn học",
                        Icons.book,
                        Colors.blue,
                      )),
                      const SizedBox(width: 10),
                      Expanded(child: _statCard(
                        "${_subjects.where((s) => (s['reviewed'] ?? 0) > 0).length}",
                        "Đã đánh giá",
                        Icons.check_circle,
                        Colors.green,
                      )),
                      const SizedBox(width: 10),
                      Expanded(child: _statCard(
                        "${_subjects.where((s) => (s['reviewed'] ?? 0) == 0).length}",
                        "Chưa đánh giá",
                        Icons.pending,
                        Colors.orange,
                      )),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      const Text("Môn học của bạn",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text("${_subjects.length} môn",
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  ..._subjects.map((s) {
                    final reviewed = (s["reviewed"] ?? 0) > 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: reviewed
                            ? Border.all(
                                color: Colors.green.withOpacity(0.3))
                            : null,
                        boxShadow: [BoxShadow(
                          color: Colors.blue.withOpacity(0.07),
                          blurRadius: 10, offset: const Offset(0, 3),
                        )],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        leading: Container(
                          width: 46, height: 46,
                          decoration: BoxDecoration(
                            color: reviewed
                                ? Colors.green.withOpacity(0.1)
                                : const Color(0xff1565C0).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            reviewed ? Icons.check_circle
                                : Icons.rate_review_outlined,
                            color: reviewed ? Colors.green
                                : const Color(0xff1565C0),
                          ),
                        ),
                        title: Text(s["subject_name"] ?? "",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "GV: ${s['teacher_name'] ?? 'Chưa phân công'}",
                              style: const TextStyle(fontSize: 12),
                            ),
                            Text(s["semester"] ?? "",
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                        trailing: reviewed
                            ? ElevatedButton.icon(
                                onPressed: () => _openReview(
                                    Map<String, dynamic>.from(s)),
                                icon: const Icon(Icons.visibility, size: 14),
                                label: const Text("Xem / Sửa",
                                    style: TextStyle(fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                  minimumSize: const Size(0, 0),
                                ),
                              )
                            : ElevatedButton(
                                onPressed: () => _openReview(
                                    Map<String, dynamic>.from(s)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      const Color(0xff1565C0),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                  minimumSize: const Size(0, 0),
                                ),
                                child: const Text("Đánh giá",
                                    style: TextStyle(fontSize: 12)),
                              ),
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
    );
  }

  Widget _statCard(String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(
          color: color.withOpacity(0.1),
          blurRadius: 8, offset: const Offset(0, 3),
        )],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: const TextStyle(
              fontSize: 10, color: Colors.grey),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/* ═══════════════════════════════════════════════════════════
   TAB 2 — PHÂN TÍCH CẢM XÚC TỰ DO
═══════════════════════════════════════════════════════════ */

class StudentAnalyzeTab extends StatefulWidget {
  const StudentAnalyzeTab({super.key});

  @override
  State<StudentAnalyzeTab> createState() => _StudentAnalyzeTabState();
}

class _StudentAnalyzeTabState extends State<StudentAnalyzeTab> {
  final TextEditingController _ctrl = TextEditingController();
  final ApiService _api = ApiService();

  bool _loading = false;
  Map<String, dynamic>? _result;
  List<Map<String, dynamic>> _history = []; // lịch sử phân tích local

  // Các câu mẫu để demo nhanh
  final List<Map<String, String>> _samples = [
    {"text": "Giảng viên dạy rất hay và nhiệt tình!", "label": "Tích cực"},
    {"text": "Môn học quá khó, không hiểu gì cả.", "label": "Tiêu cực"},
    {"text": "Bài giảng bình thường, không có gì đặc biệt.", "label": "Trung tính"},
    {"text": "Thầy giải thích rõ ràng, dễ hiểu, rất thích!", "label": "Tích cực"},
    {"text": "Thi cử quá áp lực, không công bằng.", "label": "Tiêu cực"},
  ];

  Color _getColor(String s) => s == "positive"
      ? Colors.green : s == "negative" ? Colors.red : Colors.grey;
  String _getEmoji(String s) => s == "positive"
      ? "😊" : s == "negative" ? "😡" : "😐";
  String _getLabel(String s) => s == "positive"
      ? "Tích cực" : s == "negative" ? "Tiêu cực" : "Trung tính";

  Future<void> _analyze() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập văn bản")));
      return;
    }
    setState(() { _loading = true; _result = null; });
    try {
      // Dùng API predict có sẵn (không lưu DB — chỉ phân tích tạm thời)
      final res = await _api.predict(text);
      setState(() {
        _result = res;
        _loading = false;
        // Lưu vào lịch sử local
        _history.insert(0, {
          "text":       text,
          "sentiment":  res["sentiment"] ?? "",
          "confidence": res["confidence"] ?? 0,
        });
        if (_history.length > 10) _history.removeLast();
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lỗi kết nối server")));
    }
  }

  void _clear() {
    setState(() { _ctrl.clear(); _result = null; });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xffe8f0fe), Color(0xffffffff)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Banner giới thiệu
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xff1565C0), Color(0xff42A5F5)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(Icons.psychology, color: Colors.white, size: 40),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Phân tích cảm xúc AI",
                            style: TextStyle(color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold)),
                        Text(
                          "Nhập bất kỳ đoạn văn bản nào để phân tích cảm xúc tức thì",
                          style: TextStyle(color: Colors.white70,
                              fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Câu mẫu nhanh
            const Text("Thử nhanh:",
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _samples.map((s) => GestureDetector(
                  onTap: () {
                    setState(() {
                      _ctrl.text = s["text"]!;
                      _result = null;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: const Color(0xff1565C0).withOpacity(0.3)),
                      boxShadow: [BoxShadow(
                        color: Colors.blue.withOpacity(0.06),
                        blurRadius: 6,
                      )],
                    ),
                    child: Text(s["label"]!,
                        style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xff1565C0),
                            fontWeight: FontWeight.w500)),
                  ),
                )).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // Input
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(
                  color: Colors.blue.withOpacity(0.08),
                  blurRadius: 12, offset: const Offset(0, 4),
                )],
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _ctrl,
                    maxLines: 5,
                    maxLength: 1000,
                    decoration: InputDecoration(
                      hintText:
                          "Nhập bình luận, nhận xét, hoặc bất kỳ đoạn văn bản nào...",
                      hintStyle: TextStyle(
                          color: Colors.grey.shade400, fontSize: 13),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.all(16),
                    ),
                    onChanged: (_) {
                      if (_result != null) setState(() => _result = null);
                    },
                  ),
                  // Nút xóa nếu có nội dung
                  if (_ctrl.text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: _clear,
                            icon: const Icon(Icons.clear, size: 14),
                            label: const Text("Xóa",
                                style: TextStyle(fontSize: 12)),
                            style: TextButton.styleFrom(
                                foregroundColor: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Nút phân tích
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _analyze,
                icon: _loading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.psychology),
                label: Text(
                  _loading ? "Đang phân tích..." : "Phân tích cảm xúc",
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff1565C0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 3,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Kết quả phân tích
            if (_result != null) ...[
              const Text("Kết quả phân tích",
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              _buildResult(_result!),
              const SizedBox(height: 20),
            ],

            // Lịch sử phân tích local
            if (_history.isNotEmpty) ...[
              Row(
                children: [
                  const Text("Lịch sử phân tích",
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => setState(() => _history.clear()),
                    icon: const Icon(Icons.delete_outline, size: 14),
                    label: const Text("Xóa tất cả",
                        style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(foregroundColor: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ..._history.map((h) {
                final s    = h["sentiment"] ?? "";
                final conf = (h["confidence"] as num?) ?? 0;
                final c    = _getColor(s);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(
                      color: c.withOpacity(0.06),
                      blurRadius: 8, offset: const Offset(0, 2),
                    )],
                  ),
                  child: Row(
                    children: [
                      Text(_getEmoji(s),
                          style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h["text"] ?? "",
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: c.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(_getLabel(s),
                                      style: TextStyle(
                                          color: c,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold)),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "${conf.toStringAsFixed(1)}%",
                                  style: const TextStyle(
                                      color: Colors.grey, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Bấm để phân tích lại
                      IconButton(
                        icon: const Icon(Icons.refresh,
                            color: Colors.grey, size: 18),
                        onPressed: () {
                          setState(() {
                            _ctrl.text = h["text"] ?? "";
                            _result = null;
                          });
                        },
                      ),
                    ],
                  ),
                );
              }),
            ],

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildResult(Map<String, dynamic> result) {
    final s    = result["sentiment"] ?? "";
    final conf = (result["confidence"] as num?) ?? 0;
    final c    = _getColor(s);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.withOpacity(0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.withOpacity(0.35)),
        boxShadow: [BoxShadow(
          color: c.withOpacity(0.1),
          blurRadius: 12, offset: const Offset(0, 4),
        )],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_getEmoji(s),
                  style: const TextStyle(fontSize: 44)),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_getLabel(s),
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: c)),
                  Text("Độ tin cậy: ${conf.toStringAsFixed(1)}%",
                      style: TextStyle(color: c, fontSize: 14)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: conf / 100,
              color: c,
              backgroundColor: c.withOpacity(0.15),
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 14),
          // Giải thích kết quả
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: c, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s == "positive"
                        ? "Văn bản mang cảm xúc tích cực, thể hiện sự hài lòng hoặc khen ngợi."
                        : s == "negative"
                            ? "Văn bản mang cảm xúc tiêu cực, thể hiện sự không hài lòng hoặc phê bình."
                            : "Văn bản mang cảm xúc trung tính, không rõ ràng về thái độ.",
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ═══════════════════════════════════════════════════════════
   MÀN HÌNH ĐÁNH GIÁ MÔN HỌC
═══════════════════════════════════════════════════════════ */

class ReviewScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final Map<String, dynamic> subject;
  const ReviewScreen(
      {super.key, required this.user, required this.subject});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final ApiService _api = ApiService();

  bool _loadingOld = true;
  bool _submitting = false;
  bool _isEditing  = false;

  Map<String, dynamic>? _oldReview;
  Map<String, dynamic>? _result;

  @override
  void initState() { super.initState(); _loadOldReview(); }

  Future<void> _loadOldReview() async {
    try {
      final old = await _api.getReview(
          widget.user["id"], widget.subject["id"]);
      setState(() {
        _oldReview  = old;
        _loadingOld = false;
        if (old != null) {
          _ctrl.text = old["comment"] ?? "";
          _isEditing = false;
        }
      });
    } catch (e) {
      setState(() => _loadingOld = false);
    }
  }

  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Vui lòng nhập nhận xét")));
      return;
    }
    setState(() => _submitting = true);
    try {
      final res = await _api.submitReview(
          widget.user["id"], widget.subject["id"], text);
      if (res.containsKey("sentiment")) {
        setState(() {
          _result    = res;
          _isEditing = false;
          _oldReview = {
            ...?_oldReview,
            "comment":    text,
            "sentiment":  res["sentiment"],
            "confidence": res["confidence"],
          };
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res["error"] ?? "Lỗi gửi")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Lỗi kết nối server")));
    } finally {
      setState(() => _submitting = false);
    }
  }

  Color  _color(String s) => s == "positive" ? Colors.green
      : s == "negative" ? Colors.red : Colors.grey;
  String _emoji(String s) => s == "positive" ? "😊"
      : s == "negative" ? "😡" : "😐";
  String _label(String s) => s == "positive" ? "Tích cực"
      : s == "negative" ? "Tiêu cực" : "Trung tính";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff0f4ff),
      appBar: AppBar(
        backgroundColor: const Color(0xff1565C0),
        foregroundColor: Colors.white,
        title: Text(widget.subject["subject_name"] ?? ""),
        elevation: 0,
      ),
      body: _loadingOld
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoCard(),
                  const SizedBox(height: 16),
                  if (_oldReview != null && !_isEditing && _result == null)
                    _oldReviewCard()
                  else if (_result != null && !_isEditing)
                    _resultCard(_result!)
                  else
                    _formCard(),
                ],
              ),
            ),
    );
  }

  Widget _infoCard() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(
        color: Colors.blue.withOpacity(0.07),
        blurRadius: 10, offset: const Offset(0, 3),
      )],
    ),
    child: Column(
      children: [
        _infoRow(Icons.book, "Môn học",
            widget.subject["subject_name"] ?? ""),
        _infoRow(Icons.person, "Giáo viên",
            widget.subject["teacher_name"] ?? "Chưa phân công"),
        _infoRow(Icons.calendar_today, "Học kỳ",
            widget.subject["semester"] ?? ""),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            children: [
              Icon(Icons.visibility_off, size: 14, color: Colors.orange),
              SizedBox(width: 6),
              Text("Đánh giá của bạn là ẩn danh",
                  style: TextStyle(color: Colors.orange,
                      fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _oldReviewCard() {
    final s    = _oldReview!["sentiment"] ?? "";
    final conf = (_oldReview!["confidence"] as num?) ?? 0;
    final c    = _color(s);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Đánh giá của bạn",
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.withOpacity(0.06),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text(_emoji(s), style: const TextStyle(fontSize: 36)),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_label(s), style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: c)),
                      Text("Độ tin cậy: ${conf.toStringAsFixed(1)}%",
                          style: TextStyle(color: c, fontSize: 13)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: conf / 100, color: c,
                  backgroundColor: c.withOpacity(0.15), minHeight: 7,
                ),
              ),
              const SizedBox(height: 14),
              // Nội dung nhận xét
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Nhận xét của bạn:",
                        style: TextStyle(color: Colors.grey,
                            fontSize: 12, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Text(_oldReview!["comment"] ?? "",
                        style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _isEditing = true),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text("Chỉnh sửa đánh giá"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xff1565C0),
                    side: const BorderSide(color: Color(0xff1565C0)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _formCard() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text(_isEditing ? "Chỉnh sửa đánh giá" : "Nhận xét của bạn",
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold)),
          const Spacer(),
          if (_isEditing)
            TextButton.icon(
              onPressed: () => setState(() {
                _isEditing = false;
                _ctrl.text = _oldReview?["comment"] ?? "";
              }),
              icon: const Icon(Icons.close, size: 16),
              label: const Text("Hủy"),
              style: TextButton.styleFrom(foregroundColor: Colors.grey),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(
            color: Colors.blue.withOpacity(0.07),
            blurRadius: 10, offset: const Offset(0, 3),
          )],
        ),
        child: TextField(
          controller: _ctrl,
          maxLines: 5, maxLength: 500,
          decoration: InputDecoration(
            hintText: "Chia sẻ ý kiến của bạn về môn học này...",
            hintStyle: TextStyle(color: Colors.grey.shade400),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none),
            filled: true, fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      ),
      const SizedBox(height: 14),
      SizedBox(
        width: double.infinity, height: 50,
        child: ElevatedButton.icon(
          onPressed: _submitting ? null : _submit,
          icon: _submitting
              ? const SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
              : Icon(_isEditing ? Icons.save : Icons.send),
          label: Text(
            _submitting ? "Đang gửi..."
                : _isEditing ? "Lưu chỉnh sửa" : "Gửi đánh giá",
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xff1565C0),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
    ],
  );

  Widget _resultCard(Map<String, dynamic> result) {
    final s    = result["sentiment"] ?? "";
    final conf = (result["confidence"] as num?) ?? 0;
    final c    = _color(s);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 48),
          const SizedBox(height: 8),
          const Text("Đã gửi thành công!",
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          Text(_emoji(s), style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 8),
          Text(_label(s), style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.bold, color: c)),
          const SizedBox(height: 8),
          Text("Độ tin cậy: ${conf.toStringAsFixed(1)}%",
              style: TextStyle(color: c)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: conf / 100, color: c,
              backgroundColor: c.withOpacity(0.15), minHeight: 8,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _result = null; _isEditing = true;
                  }),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text("Sửa lại"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xff1565C0),
                    side: const BorderSide(color: Color(0xff1565C0)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text("Quay lại"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1565C0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xff1565C0)),
        const SizedBox(width: 8),
        Text("$label: ",
            style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Expanded(child: Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 13))),
      ],
    ),
  );
}

/* ═══════════════════════════════════════════════════════════
   TAB 3 — HỒ SƠ SINH VIÊN
═══════════════════════════════════════════════════════════ */

class StudentProfileTab extends StatelessWidget {
  final Map<String, dynamic> user;
  const StudentProfileTab({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xffe8f0fe), Color(0xffffffff)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 10),
            CircleAvatar(
              radius: 44,
              backgroundColor: const Color(0xff1565C0),
              child: Text((user["full_name"] ?? "S")[0],
                  style: const TextStyle(fontSize: 36,
                      color: Colors.white,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            Text(user["full_name"] ?? "",
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            Text(user["class_name"] ?? "",
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(
                  color: Colors.blue.withOpacity(0.07),
                  blurRadius: 12, offset: const Offset(0, 4),
                )],
              ),
              child: Column(
                children: [
                  _row(Icons.badge, "Mã sinh viên",
                      user["student_id"] ?? ""),
                  _row(Icons.email_outlined, "Email",
                      user["email"] ?? ""),
                  _row(Icons.class_, "Lớp",
                      user["class_name"] ?? ""),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xff1565C0)),
        const SizedBox(width: 10),
        Text("$label: ",
            style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Expanded(child: Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 13))),
      ],
    ),
  );
}