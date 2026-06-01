import 'package:flutter/material.dart';
import 'package:emotionapp/services/api_service.dart';
import 'package:emotionapp/screens/auth_screen.dart';

class TeacherScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const TeacherScreen({super.key, required this.user});

  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  int _idx = 0;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      TeacherStatsTab(user: widget.user),
      TeacherProfileTab(user: widget.user),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff2E7D32),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(children: [
          Icon(Icons.person, size: 20),
          SizedBox(width: 8),
          Text("Cổng giáo viên",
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
        selectedItemColor: const Color(0xff2E7D32),
        unselectedItemColor: Colors.grey,
        onTap: (i) => setState(() => _idx = i),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart),
              label: "Thống kê"),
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
   TAB 1 — THỐNG KÊ (giữ nguyên code cũ)
═══════════════════════════════════════════════════════════ */

class TeacherStatsTab extends StatefulWidget {
  final Map<String, dynamic> user;
  const TeacherStatsTab({super.key, required this.user});

  @override
  State<TeacherStatsTab> createState() => _TeacherStatsTabState();
}

class _TeacherStatsTabState extends State<TeacherStatsTab> {
  final ApiService _api = ApiService();
  List<dynamic> _stats = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _api.getTeacherStats(widget.user["id"]);
      setState(() { _stats = data; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    return int.tryParse(v.toString()) ?? 0;
  }

  double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  Color _warningColor(Map s) {
    final total = _toInt(s["total"]);
    if (total == 0) return Colors.grey;
    final neg   = _toInt(s["negative"]);
    final ratio = neg / total;
    if (ratio >= 0.4) return Colors.red;
    if (ratio >= 0.2) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xffe8f5e9), Color(0xffffffff)],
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
                  // Header giáo viên
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [Color(0xff2E7D32), Color(0xff388E3C)]),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.white24, radius: 26,
                          child: Text(
                            (widget.user["full_name"] ?? "T")[0],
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
                              Text(widget.user["full_name"] ?? "",
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold)),
                              Text(
                                "${widget.user['gender'] ?? ''}  |  ${widget.user['email'] ?? ''}",
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  const Text("Thống kê đánh giá",
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),

                  if (_stats.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Text("Chưa có dữ liệu đánh giá",
                            style: TextStyle(color: Colors.grey)),
                      ),
                    )
                  else
                    ..._stats.map((s) {
                      final total    = _toInt(s["total"]);
                      final positive = _toInt(s["positive"]);
                      final negative = _toInt(s["negative"]);
                      final neutral  = _toInt(s["neutral"]);
                      final avgConf  = _toDouble(s["avg_confidence"]);
                      final color    = _warningColor(s);
                      final negRatio = total > 0 ? negative / total : 0.0;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [BoxShadow(
                            color: color.withOpacity(0.15),
                            blurRadius: 12, offset: const Offset(0, 4),
                          )],
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.08),
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(18)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.book, color: color),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(s["subject_name"] ?? "",
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14)),
                                        Text(s["semester"] ?? "",
                                            style: const TextStyle(
                                                color: Colors.grey,
                                                fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  if (negRatio >= 0.4)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(Icons.warning,
                                              color: Colors.white,
                                              size: 14),
                                          SizedBox(width: 4),
                                          Text("Cảnh báo",
                                              style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight:
                                                      FontWeight.bold)),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      _statChip("Tổng", total, Colors.blue),
                                      _statChip("Tích cực", positive,
                                          Colors.green),
                                      _statChip("Tiêu cực", negative,
                                          Colors.red),
                                      _statChip("Trung tính", neutral,
                                          Colors.grey),
                                    ],
                                  ),
                                  if (total > 0) ...[
                                    const SizedBox(height: 12),
                                    ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(8),
                                      child: Row(
                                        children: [
                                          if (positive > 0)
                                            Expanded(
                                              flex: positive,
                                              child: Container(
                                                  height: 8,
                                                  color: Colors.green),
                                            ),
                                          if (negative > 0)
                                            Expanded(
                                              flex: negative,
                                              child: Container(
                                                  height: 8,
                                                  color: Colors.red),
                                            ),
                                          if (neutral > 0)
                                            Expanded(
                                              flex: neutral,
                                              child: Container(
                                                  height: 8,
                                                  color:
                                                      Colors.grey.shade300),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      "Độ tin cậy trung bình: ${avgConf.toStringAsFixed(1)}%",
                                      style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12),
                                    ),
                                    const SizedBox(height: 12),
                                    if ((s["comments"] as List? ?? [])
                                        .isNotEmpty)
                                      ExpansionTile(
                                        tilePadding: EdgeInsets.zero,
                                        title: const Text(
                                            "Nhận xét gần đây",
                                            style: TextStyle(
                                                fontSize: 13,
                                                fontWeight:
                                                    FontWeight.w600)),
                                        children:
                                            (s["comments"] as List)
                                                .take(5)
                                                .map((c) {
                                          final sc =
                                              c["sentiment"] ?? "";
                                          final cc = sc == "positive"
                                              ? Colors.green
                                              : sc == "negative"
                                                  ? Colors.red
                                                  : Colors.grey;
                                          final cf = _toDouble(
                                              c["confidence"]);
                                          return ListTile(
                                            dense: true,
                                            contentPadding:
                                                EdgeInsets.zero,
                                            leading: Text(
                                              sc == "positive"
                                                  ? "😊"
                                                  : sc == "negative"
                                                      ? "😡"
                                                      : "😐",
                                              style: const TextStyle(
                                                  fontSize: 20),
                                            ),
                                            title: Text(
                                                c["comment"] ?? "",
                                                style: const TextStyle(
                                                    fontSize: 12)),
                                            trailing: Container(
                                              padding: const EdgeInsets
                                                  .symmetric(
                                                  horizontal: 6,
                                                  vertical: 2),
                                              decoration: BoxDecoration(
                                                color: cc.withOpacity(0.1),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        6),
                                              ),
                                              child: Text(
                                                "${cf.toStringAsFixed(0)}%",
                                                style: TextStyle(
                                                    color: cc,
                                                    fontSize: 11,
                                                    fontWeight:
                                                        FontWeight.bold),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                ],
              ),
            ),
    );
  }

  Widget _statChip(String label, int value, Color color) {
    return Column(
      children: [
        Text("$value",
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color)),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

/* ═══════════════════════════════════════════════════════════
   TAB 2 — HỒ SƠ GIÁO VIÊN
═══════════════════════════════════════════════════════════ */

class TeacherProfileTab extends StatelessWidget {
  final Map<String, dynamic> user;
  const TeacherProfileTab({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xffe8f5e9), Color(0xffffffff)],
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
              backgroundColor: const Color(0xff2E7D32),
              child: Text(
                (user["full_name"] ?? "T")[0],
                style: const TextStyle(
                    fontSize: 36,
                    color: Colors.white,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            Text(user["full_name"] ?? "",
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            Text(user["gender"] ?? "",
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(
                  color: Colors.green.withOpacity(0.07),
                  blurRadius: 12, offset: const Offset(0, 4),
                )],
              ),
              child: Column(
                children: [
                  _row(Icons.person_outline, "Họ và tên",
                      user["full_name"] ?? ""),
                  _row(Icons.email_outlined, "Email",
                      user["email"] ?? ""),
                  _row(Icons.wc, "Giới tính",
                      user["gender"] ?? ""),
                  _row(Icons.book_outlined, "Môn phụ trách",
                      user["subjects"] ?? "Chưa phân công"),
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
        Icon(icon, size: 18, color: const Color(0xff2E7D32)),
        const SizedBox(width: 10),
        Text("$label: ",
            style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Expanded(
          child: Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w500, fontSize: 13)),
        ),
      ],
    ),
  );
}