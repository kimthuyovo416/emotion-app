import 'package:flutter/material.dart';
import 'package:emotionapp/services/api_service.dart';
import 'package:emotionapp/screens/auth_screen.dart';

class AdminScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const AdminScreen({super.key, required this.user});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _idx = 0;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const AdminDashboard(),
      const AdminTeachers(),
      const AdminSubjects(),
      const AdminStudents(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff6A1B9A),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(children: [
          Icon(Icons.admin_panel_settings, size: 20),
          SizedBox(width: 8),
          Text("Admin", style: TextStyle(fontWeight: FontWeight.bold)),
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
        selectedItemColor: const Color(0xff6A1B9A),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _idx = i),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: "Dashboard"),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: "Giáo viên"),
          BottomNavigationBarItem(
              icon: Icon(Icons.book_outlined),
              activeIcon: Icon(Icons.book),
              label: "Môn học"),
          BottomNavigationBarItem(
              icon: Icon(Icons.school_outlined),
              activeIcon: Icon(Icons.school),
              label: "Sinh viên"),
        ],
      ),
    );
  }
}

// ── HELPER ─────────────────────────────────────────────────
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

// ── DASHBOARD ──────────────────────────────────────────────
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final ApiService _api = ApiService();
  Map<String, dynamic>? _data;
  bool _loading = true;
  String _period = "month";

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await _api.getAdminStats(period: _period);
      setState(() { _data = d; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary   = _data?["summary"]     as Map?  ?? {};
    final reviews   = _data?["all_reviews"] as List? ?? [];
    final bySubject = _data?["by_subject"]  as List? ?? [];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xfff3e5f5), Color(0xffffffff)],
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

                  // Bộ lọc thời gian
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        const Text("Thống kê theo:",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 12),
                        ...[
                          ("week", "Tuần"),
                          ("month", "Tháng"),
                          ("year", "Năm"),
                        ].map((e) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(e.$2),
                            selected: _period == e.$1,
                            selectedColor: const Color(0xff6A1B9A),
                            labelStyle: TextStyle(
                                color: _period == e.$1
                                    ? Colors.white
                                    : Colors.black),
                            onSelected: (_) {
                              setState(() => _period = e.$1);
                              _load();
                            },
                          ),
                        )),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4 ô tổng quan
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.6,
                    children: [
                      _summaryCard("Tổng đánh giá",
                          "${_toInt(summary['total_reviews'])}",
                          Icons.rate_review, Colors.blue),
                      _summaryCard("Sinh viên",
                          "${_toInt(summary['total_students'])}",
                          Icons.school, Colors.green),
                      _summaryCard("Giáo viên",
                          "${_toInt(summary['total_teachers'])}",
                          Icons.person, Colors.orange),
                      _summaryCard("Môn học",
                          "${_toInt(summary['total_subjects'])}",
                          Icons.book, const Color(0xff6A1B9A)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── XẾP HẠNG GIÁO VIÊN ──────────────────
                  const Text("🏆 Xếp hạng giáo viên",
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),

                  if (bySubject.isEmpty)
                    const SizedBox()
                  else
                    Builder(builder: (_) {
                      final Map<String, Map<String, dynamic>> teacherMap = {};
                      for (final s in bySubject) {
                        final name = s["teacher_name"] ?? "Chưa phân công";
                        if (name == "Chưa phân công") continue;
                        if (!teacherMap.containsKey(name)) {
                          teacherMap[name] = {
                            "name":     name,
                            "total":    0,
                            "positive": 0,
                            "negative": 0,
                            "neutral":  0,
                          };
                        }
                        teacherMap[name]!["total"]    += _toInt(s["total"]);
                        teacherMap[name]!["positive"] += _toInt(s["positive"]);
                        teacherMap[name]!["negative"] += _toInt(s["negative"]);
                        teacherMap[name]!["neutral"]  += _toInt(s["neutral"]);
                      }

                      final ranked = teacherMap.values.toList();
                      ranked.sort((a, b) {
                        final ta = a["total"] as int;
                        final tb = b["total"] as int;
                        final sa = ta == 0 ? 0.0
                            : ((a["positive"] as int) * 100 -
                                (a["negative"] as int) * 50) / ta;
                        final sb = tb == 0 ? 0.0
                            : ((b["positive"] as int) * 100 -
                                (b["negative"] as int) * 50) / tb;
                        return sb.compareTo(sa);
                      });

                      if (ranked.isEmpty) {
                        return const Center(
                            child: Text("Chưa có dữ liệu",
                                style: TextStyle(color: Colors.grey)));
                      }

                      const medals = ["🥇", "🥈", "🥉"];

                      return Column(
                        children: ranked.asMap().entries.map((e) {
                          final idx      = e.key;
                          final t        = e.value;
                          final total    = t["total"] as int;
                          final positive = t["positive"] as int;
                          final negative = t["negative"] as int;
                          final neutral  = t["neutral"] as int;
                          final score    = total == 0 ? 0.0
                              : (positive * 100 - negative * 50) / total;
                          final negRatio = total > 0 ? negative / total : 0.0;
                          final posRatio = total > 0 ? positive / total : 0.0;
                          final color    = negRatio >= 0.4
                              ? Colors.red
                              : posRatio >= 0.6
                                  ? Colors.green
                                  : Colors.orange;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: idx == 0
                                  ? Border.all(color: Colors.amber.shade300)
                                  : null,
                              boxShadow: [BoxShadow(
                                color: Colors.purple.withOpacity(0.06),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              )],
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 32,
                                  child: Text(
                                    idx < 3 ? medals[idx] : "#${idx + 1}",
                                    style: TextStyle(
                                        fontSize: idx < 3 ? 22 : 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey.shade600),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(t["name"] ?? "",
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13)),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          _miniChip("😊 $positive",
                                              Colors.green),
                                          const SizedBox(width: 4),
                                          _miniChip("😡 $negative",
                                              Colors.red),
                                          const SizedBox(width: 4),
                                          _miniChip("😐 $neutral",
                                              Colors.grey),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      score.toStringAsFixed(0),
                                      style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: color),
                                    ),
                                    Text("điểm",
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey.shade500)),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    }),

                  const SizedBox(height: 20),

                  // ── THỐNG KÊ THEO MÔN ────────────────────
                  const Text("Thống kê theo môn",
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),

                  if (bySubject.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text("Chưa có đánh giá nào",
                            style: TextStyle(color: Colors.grey)),
                      ),
                    )
                  else
                    ...bySubject.map((s) {
                      final total    = _toInt(s["total"]);
                      final positive = _toInt(s["positive"]);
                      final negative = _toInt(s["negative"]);
                      final neutral  = _toInt(s["neutral"]);
                      final negRatio = total > 0 ? negative / total : 0.0;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: negRatio >= 0.4
                              ? Border.all(color: Colors.red.shade200)
                              : null,
                          boxShadow: [BoxShadow(
                            color: Colors.purple.withOpacity(0.06),
                            blurRadius: 8, offset: const Offset(0, 3),
                          )],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(s["subject_name"] ?? "",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13)),
                                ),
                                if (negRatio >= 0.4)
                                  const Icon(Icons.warning,
                                      color: Colors.red, size: 18),
                              ],
                            ),
                            Text(
                              "GV: ${s['teacher_name'] ?? 'Chưa phân công'}"
                              "  |  Tổng: $total",
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                _miniChip("😊 $positive", Colors.green),
                                const SizedBox(width: 6),
                                _miniChip("😡 $negative", Colors.red),
                                const SizedBox(width: 6),
                                _miniChip("😐 $neutral", Colors.grey),
                              ],
                            ),
                            if (total > 0) ...[
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Row(
                                  children: [
                                    if (positive > 0)
                                      Expanded(flex: positive,
                                          child: Container(
                                              height: 6,
                                              color: Colors.green)),
                                    if (negative > 0)
                                      Expanded(flex: negative,
                                          child: Container(
                                              height: 6,
                                              color: Colors.red)),
                                    if (neutral > 0)
                                      Expanded(flex: neutral,
                                          child: Container(
                                              height: 6,
                                              color: Colors.grey.shade300)),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: 20),

                  // ── TẤT CẢ ĐÁNH GIÁ ─────────────────────
                  Row(
                    children: [
                      const Text("Tất cả đánh giá",
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text("${reviews.length} bản ghi",
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (reviews.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text("Chưa có đánh giá nào",
                            style: TextStyle(color: Colors.grey)),
                      ),
                    )
                  else
                    ...reviews.take(50).map((r) {
                      final s    = r["sentiment"] ?? "";
                      final c    = s == "positive"
                          ? Colors.green
                          : s == "negative"
                              ? Colors.red
                              : Colors.grey;
                      final conf = _toDouble(r["confidence"]);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [BoxShadow(
                            color: Colors.purple.withOpacity(0.05),
                            blurRadius: 6, offset: const Offset(0, 2),
                          )],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  s == "positive" ? "😊"
                                      : s == "negative" ? "😡" : "😐",
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "${r['student_name'] ?? ''} "
                                    "(${r['student_code'] ?? ''})",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: c.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    "${conf.toStringAsFixed(0)}%",
                                    style: TextStyle(
                                        color: c,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(r["subject_name"] ?? "",
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 2),
                            Text(r["comment"] ?? "",
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _summaryCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
          color: color.withOpacity(0.12),
          blurRadius: 10, offset: const Offset(0, 4),
        )],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(value, style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color)),
              Text(label, style: const TextStyle(
                  color: Colors.grey, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: TextStyle(
          color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

// ── ADMIN GIÁO VIÊN ────────────────────────────────────────
class AdminTeachers extends StatefulWidget {
  const AdminTeachers({super.key});

  @override
  State<AdminTeachers> createState() => _AdminTeachersState();
}

class _AdminTeachersState extends State<AdminTeachers> {
  final ApiService _api = ApiService();
  List<dynamic> _list = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await _api.getTeachers();
      setState(() { _list = d; _loading = false; });
    } catch (e) { setState(() => _loading = false); }
  }

  void _showForm({Map? item}) {
    final nameCtrl  = TextEditingController(text: item?["full_name"] ?? "");
    final emailCtrl = TextEditingController(text: item?["email"] ?? "");
    final passCtrl  = TextEditingController();
    String gender   = item?["gender"] ?? "Nam";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 16, 24,
                MediaQuery.of(context).viewInsets.bottom + 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)),
                )),
                const SizedBox(height: 16),
                Text(item == null ? "Thêm giáo viên" : "Sửa giáo viên",
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                _field(nameCtrl, "Họ và tên", Icons.person_outline),
                _field(emailCtrl, "Email", Icons.email_outlined),
                if (item == null)
                  _field(passCtrl, "Mật khẩu", Icons.lock_outline),
                const Text("Giới tính",
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: ["Nam", "Nữ", "Khác"].map((g) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(g),
                      selected: gender == g,
                      selectedColor: const Color(0xff6A1B9A),
                      labelStyle: TextStyle(
                          color: gender == g ? Colors.white : Colors.black),
                      onSelected: (_) => setS(() => gender = g),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity, height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff6A1B9A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      final data = {
                        "full_name": nameCtrl.text.trim(),
                        "email":     emailCtrl.text.trim(),
                        "gender":    gender,
                        if (item == null)
                          "password": passCtrl.text.trim(),
                      };
                      if (item == null) {
                        await _api.addTeacher(data);
                      } else {
                        await _api.updateTeacher(_toInt(item["id"]), data);
                      }
                      Navigator.pop(context);
                      _load();
                    },
                    child: Text(item == null ? "Thêm" : "Lưu",
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        controller: c,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, size: 18, color: const Color(0xff6A1B9A)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff3e5f5),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xff6A1B9A),
        foregroundColor: Colors.white,
        onPressed: () => _showForm(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _list.length,
                itemBuilder: (_, i) {
                  final t = _list[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [BoxShadow(
                        color: Colors.purple.withOpacity(0.07),
                        blurRadius: 8, offset: const Offset(0, 3),
                      )],
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            const Color(0xff6A1B9A).withOpacity(0.1),
                        child: Text((t["full_name"] ?? "T")[0],
                            style: const TextStyle(
                                color: Color(0xff6A1B9A),
                                fontWeight: FontWeight.bold)),
                      ),
                      title: Text(t["full_name"] ?? "",
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          "${t['gender'] ?? ''}  |  ${t['email'] ?? ''}",
                          style: const TextStyle(fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined,
                                color: Color(0xff6A1B9A)),
                            onPressed: () => _showForm(item: t),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            onPressed: () async {
                              await _api.deleteTeacher(_toInt(t["id"]));
                              _load();
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

// ── ADMIN MÔN HỌC ──────────────────────────────────────────
class AdminSubjects extends StatefulWidget {
  const AdminSubjects({super.key});

  @override
  State<AdminSubjects> createState() => _AdminSubjectsState();
}

class _AdminSubjectsState extends State<AdminSubjects> {
  final ApiService _api = ApiService();
  List<dynamic> _subjects = [];
  List<dynamic> _teachers = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final s = await _api.getSubjects();
      final t = await _api.getTeachers();
      setState(() { _subjects = s; _teachers = t; _loading = false; });
    } catch (e) { setState(() => _loading = false); }
  }

  void _showForm({Map? item}) {
    final codeCtrl = TextEditingController(
        text: item?["subject_code"] ?? "");
    final nameCtrl = TextEditingController(
        text: item?["subject_name"] ?? "");
    final semCtrl  = TextEditingController(
        text: item?["semester"] ?? "");
    int? teacherId = item != null ? _toInt(item["teacher_id"]) : null;
    if (teacherId == 0) teacherId = null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 16, 24,
                MediaQuery.of(context).viewInsets.bottom + 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)),
                )),
                const SizedBox(height: 16),
                Text(item == null ? "Thêm môn học" : "Sửa môn học",
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                if (item == null)
                  _field(codeCtrl, "Mã môn học", Icons.code),
                _field(nameCtrl, "Tên môn học", Icons.book_outlined),
                _field(semCtrl, "Học kỳ (VD: HK1-2024)",
                    Icons.calendar_today),
                const Text("Giáo viên phụ trách",
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      isExpanded: true,
                      value: teacherId,
                      hint: const Text("Chọn giáo viên"),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text("Chưa phân công")),
                        ..._teachers.map((t) => DropdownMenuItem(
                          value: _toInt(t["id"]),
                          child: Text(t["full_name"] ?? ""),
                        )),
                      ],
                      onChanged: (v) => setS(() => teacherId = v),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity, height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff6A1B9A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      final data = {
                        "subject_code": codeCtrl.text.trim(),
                        "subject_name": nameCtrl.text.trim(),
                        "semester":     semCtrl.text.trim(),
                        "teacher_id":   teacherId,
                      };
                      if (item == null) {
                        await _api.addSubject(data);
                      } else {
                        await _api.updateSubject(_toInt(item["id"]), data);
                      }
                      Navigator.pop(context);
                      _load();
                    },
                    child: Text(item == null ? "Thêm" : "Lưu",
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        controller: c,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, size: 18, color: const Color(0xff6A1B9A)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff3e5f5),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xff6A1B9A),
        foregroundColor: Colors.white,
        onPressed: () => _showForm(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _subjects.length,
                itemBuilder: (_, i) {
                  final s = _subjects[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [BoxShadow(
                        color: Colors.purple.withOpacity(0.07),
                        blurRadius: 8, offset: const Offset(0, 3),
                      )],
                    ),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xff6A1B9A).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.book,
                            color: Color(0xff6A1B9A), size: 22),
                      ),
                      title: Text(s["subject_name"] ?? "",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text(
                          "${s['subject_code']}  |  "
                          "GV: ${s['teacher_name'] ?? 'Chưa phân công'}",
                          style: const TextStyle(fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined,
                                color: Color(0xff6A1B9A)),
                            onPressed: () => _showForm(item: s),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            onPressed: () async {
                              await _api.deleteSubject(_toInt(s["id"]));
                              _load();
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

// ── ADMIN SINH VIÊN ────────────────────────────────────────
class AdminStudents extends StatefulWidget {
  const AdminStudents({super.key});

  @override
  State<AdminStudents> createState() => _AdminStudentsState();
}

class _AdminStudentsState extends State<AdminStudents> {
  final ApiService _api = ApiService();
  List<dynamic> _list = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await _api.getStudents();
      setState(() { _list = d; _loading = false; });
    } catch (e) { setState(() => _loading = false); }
  }

  void _showForm({Map? item}) {
    final idCtrl    = TextEditingController(
        text: item?["student_id"] ?? "");
    final nameCtrl  = TextEditingController(
        text: item?["full_name"] ?? "");
    final emailCtrl = TextEditingController(
        text: item?["email"] ?? "");
    final classCtrl = TextEditingController(
        text: item?["class_name"] ?? "");

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 16, 24,
              MediaQuery.of(context).viewInsets.bottom + 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              )),
              const SizedBox(height: 16),
              Text(
                item == null ? "Thêm sinh viên" : "Sửa sinh viên",
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (item == null)
                _field(idCtrl, "Mã sinh viên", Icons.badge_outlined)
              else
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.badge_outlined,
                          size: 18, color: Colors.grey.shade400),
                      const SizedBox(width: 12),
                      Text(item["student_id"] ?? "",
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 14)),
                      const SizedBox(width: 8),
                      Text("(không thể sửa mã SV)",
                          style: TextStyle(
                              color: Colors.grey.shade400, fontSize: 11)),
                    ],
                  ),
                ),
              _field(nameCtrl, "Họ và tên", Icons.person_outline),
              _field(emailCtrl, "Email", Icons.email_outlined),
              _field(classCtrl, "Lớp", Icons.class_),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity, height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff6A1B9A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    if (item == null) {
                      await _api.addStudent({
                        "student_id": idCtrl.text.trim(),
                        "full_name":  nameCtrl.text.trim(),
                        "email":      emailCtrl.text.trim(),
                        "class_name": classCtrl.text.trim(),
                      });
                    } else {
                      await _api.updateStudent(
                        _toInt(item["id"]),
                        {
                          "full_name":  nameCtrl.text.trim(),
                          "email":      emailCtrl.text.trim(),
                          "class_name": classCtrl.text.trim(),
                        },
                      );
                    }
                    Navigator.pop(context);
                    _load();
                  },
                  child: Text(
                    item == null ? "Thêm" : "Lưu",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(Map item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text("Xác nhận xóa"),
        content: Text(
          "Bạn có chắc muốn xóa sinh viên "
          "\"${item['full_name']}\"?\n"
          "Hành động này không thể hoàn tác.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Hủy"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(context);
              await _api.deleteStudent(_toInt(item["id"]));
              _load();
            },
            child: const Text("Xóa"),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        controller: c,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, size: 18, color: const Color(0xff6A1B9A)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff3e5f5),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xff6A1B9A),
        foregroundColor: Colors.white,
        onPressed: () => _showForm(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _list.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.school_outlined,
                          size: 60, color: Colors.grey),
                      SizedBox(height: 12),
                      Text("Chưa có sinh viên nào",
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _list.length,
                    itemBuilder: (_, i) {
                      final s = _list[i];
                      final registered = s["status"] == "Đã đăng ký";
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(
                            color: Colors.purple.withOpacity(0.07),
                            blurRadius: 8, offset: const Offset(0, 3),
                          )],
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                const Color(0xff6A1B9A).withOpacity(0.1),
                            child: Text(
                              (s["full_name"] ?? "S")[0],
                              style: const TextStyle(
                                  color: Color(0xff6A1B9A),
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(s["full_name"] ?? "",
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              "${s['student_id']}  |  ${s['class_name'] ?? ''}",
                              style: const TextStyle(fontSize: 12)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: registered
                                      ? Colors.green.withOpacity(0.1)
                                      : Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  registered ? "Đã đăng ký" : "Chưa đăng ký",
                                  style: TextStyle(
                                      color: registered
                                          ? Colors.green
                                          : Colors.orange,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined,
                                    color: Color(0xff6A1B9A), size: 20),
                                onPressed: () => _showForm(item: s),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red, size: 20),
                                onPressed: () => _confirmDelete(s),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}