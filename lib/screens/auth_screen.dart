import 'package:flutter/material.dart';
import 'package:emotionapp/services/api_service.dart';
import 'package:emotionapp/screens/student/student_screen.dart';
import 'package:emotionapp/screens/teacher/teacher_screen.dart';
import 'package:emotionapp/screens/admin/admin_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  int _step = 0; // 0=chọn vai trò, 1=SV, 2=GV, 3=Admin
  final ApiService _api = ApiService();
  bool _loading = false;

  final _svIdCtrl    = TextEditingController();
  final _svPassCtrl  = TextEditingController();
  final _svPass2Ctrl = TextEditingController();
  final _gvEmailCtrl = TextEditingController();
  final _gvPassCtrl  = TextEditingController();
  final _adUserCtrl  = TextEditingController();
  final _adPassCtrl  = TextEditingController();

  bool _passHidden   = true;
  bool _pass2Hidden  = true;
  bool _gvPassHidden = true;
  bool _adPassHidden = true;

  bool?  _svRegistered;
  String _svFullName = "";

  @override
  void dispose() {
    _svIdCtrl.dispose(); _svPassCtrl.dispose(); _svPass2Ctrl.dispose();
    _gvEmailCtrl.dispose(); _gvPassCtrl.dispose();
    _adUserCtrl.dispose(); _adPassCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _go(Widget screen) {
    Navigator.pushReplacement(context, PageRouteBuilder(
      pageBuilder: (_, __, ___) => screen,
      transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
      transitionDuration: const Duration(milliseconds: 400),
    ));
  }

  Future<void> _svCheck() async {
    final sid = _svIdCtrl.text.trim();
    if (sid.isEmpty) { _showSnack("Nhập mã sinh viên"); return; }
    setState(() => _loading = true);
    try {
      final res = await _api.studentCheck(sid);
      if (res.containsKey("error")) {
        _showSnack(res["error"]);
      } else {
        setState(() {
          _svRegistered = res["status"] == "registered";
          _svFullName   = res["full_name"] ?? "";
        });
      }
    } catch (e) {
      _showSnack("Lỗi kết nối server");
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _svRegister() async {
    final sid  = _svIdCtrl.text.trim();
    final pwd  = _svPassCtrl.text.trim();
    final pwd2 = _svPass2Ctrl.text.trim();
    if (pwd.isEmpty || pwd2.isEmpty) { _showSnack("Nhập mật khẩu"); return; }
    if (pwd != pwd2) { _showSnack("Mật khẩu không khớp"); return; }
    if (pwd.length < 6) { _showSnack("Mật khẩu tối thiểu 6 ký tự"); return; }
    setState(() => _loading = true);
    try {
      final res = await _api.studentRegister(sid, pwd);
      if (res.containsKey("message")) {
        _showSnack("Đăng ký thành công! Hãy đăng nhập.", isError: false);
        setState(() => _svRegistered = true);
      } else {
        _showSnack(res["error"] ?? "Lỗi đăng ký");
      }
    } catch (e) {
      _showSnack("Lỗi kết nối server");
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _svLogin() async {
    final sid = _svIdCtrl.text.trim();
    final pwd = _svPassCtrl.text.trim();
    if (pwd.isEmpty) { _showSnack("Nhập mật khẩu"); return; }
    setState(() => _loading = true);
    try {
      final res = await _api.studentLogin(sid, pwd);
      if (res.containsKey("user")) {
        _showSnack("Chào mừng $_svFullName!", isError: false);
        await Future.delayed(const Duration(milliseconds: 400));
        _go(StudentScreen(user: res["user"]));
      } else {
        _showSnack(res["error"] ?? "Đăng nhập thất bại");
      }
    } catch (e) {
      _showSnack("Lỗi kết nối server");
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _gvLogin() async {
    final email = _gvEmailCtrl.text.trim();
    final pwd   = _gvPassCtrl.text.trim();
    if (email.isEmpty || pwd.isEmpty) { _showSnack("Điền đầy đủ thông tin"); return; }
    setState(() => _loading = true);
    try {
      final res = await _api.teacherLogin(email, pwd);
      if (res.containsKey("user")) {
        _showSnack("Chào mừng ${res['user']['full_name']}!", isError: false);
        await Future.delayed(const Duration(milliseconds: 400));
        _go(TeacherScreen(user: res["user"]));
      } else {
        _showSnack(res["error"] ?? "Đăng nhập thất bại");
      }
    } catch (e) {
      _showSnack("Lỗi kết nối server");
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _adLogin() async {
    final uname = _adUserCtrl.text.trim();
    final pwd   = _adPassCtrl.text.trim();
    if (uname.isEmpty || pwd.isEmpty) { _showSnack("Điền đầy đủ thông tin"); return; }
    setState(() => _loading = true);
    try {
      final res = await _api.adminLogin(uname, pwd);
      if (res.containsKey("user")) {
        _showSnack("Chào mừng Admin!", isError: false);
        await Future.delayed(const Duration(milliseconds: 400));
        _go(AdminScreen(user: res["user"]));
      } else {
        _showSnack(res["error"] ?? "Đăng nhập thất bại");
      }
    } catch (e) {
      _showSnack("Lỗi kết nối server");
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff1a237e), Color(0xff3949ab), Color(0xff5c6bc0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 32),
              const Icon(Icons.psychology, size: 64, color: Colors.white),
              const SizedBox(height: 10),
              const Text("Emotion AI",
                  style: TextStyle(
                      fontSize: 26, color: Colors.white,
                      fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const Text("Hệ thống đánh giá giáo dục",
                  style: TextStyle(color: Colors.white60, fontSize: 13)),
              const SizedBox(height: 28),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xfff5f6ff),
                    borderRadius: BorderRadius.vertical(
                        top: Radius.circular(32)),
                  ),
                  child: _step == 0 ? _buildRoleSelect()
                      : _step == 1 ? _buildStudentForm()
                      : _step == 2 ? _buildTeacherForm()
                      : _buildAdminForm(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleSelect() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text("Chọn vai trò của bạn",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text("Đăng nhập theo vai trò phù hợp",
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 36),
          _roleCard(icon: Icons.school, label: "Sinh viên",
              desc: "Đánh giá môn học của bạn",
              color: const Color(0xff1565C0),
              onTap: () => setState(() { _step = 1; _svRegistered = null; })),
          const SizedBox(height: 16),
          _roleCard(icon: Icons.person, label: "Giáo viên",
              desc: "Xem thống kê đánh giá",
              color: const Color(0xff2E7D32),
              onTap: () => setState(() => _step = 2)),
          const SizedBox(height: 16),
          _roleCard(icon: Icons.admin_panel_settings, label: "Admin",
              desc: "Quản lý toàn hệ thống",
              color: const Color(0xff6A1B9A),
              onTap: () => setState(() => _step = 3)),
        ],
      ),
    );
  }

  Widget _roleCard({
    required IconData icon, required String label,
    required String desc, required Color color, required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 12, offset: const Offset(0, 4),
          )],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold, color: color)),
                  Text(desc, style: const TextStyle(
                      color: Colors.grey, fontSize: 13)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios,
                size: 16, color: color.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _backBtn(),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xff1565C0).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.school, color: Color(0xff1565C0), size: 28),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Sinh viên", style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
                  Text("Nhập mã sinh viên để tiếp tục",
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          _input(ctrl: _svIdCtrl, hint: "Mã sinh viên (VD: SV001)",
              icon: Icons.badge_outlined,
              enabled: _svRegistered == null),
          if (_svRegistered == null) ...[
            const SizedBox(height: 4),
            _btn(label: "Kiểm tra mã sinh viên",
                color: const Color(0xff1565C0), onTap: _svCheck),
          ],
          if (_svFullName.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xff1565C0).withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person, color: Color(0xff1565C0)),
                  const SizedBox(width: 8),
                  Text(_svFullName, style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Color(0xff1565C0))),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_svRegistered == false) ...[
            const Text("Tạo mật khẩu mới",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _input(ctrl: _svPassCtrl, hint: "Mật khẩu (tối thiểu 6 ký tự)",
                icon: Icons.lock_outline, isPass: true,
                hidden: _passHidden,
                onToggle: () => setState(() => _passHidden = !_passHidden)),
            _input(ctrl: _svPass2Ctrl, hint: "Xác nhận mật khẩu",
                icon: Icons.lock_outline, isPass: true,
                hidden: _pass2Hidden,
                onToggle: () => setState(() => _pass2Hidden = !_pass2Hidden)),
            _btn(label: "Đăng ký", color: const Color(0xff1565C0),
                onTap: _svRegister),
          ],
          if (_svRegistered == true) ...[
            const Text("Nhập mật khẩu",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _input(ctrl: _svPassCtrl, hint: "Mật khẩu",
                icon: Icons.lock_outline, isPass: true,
                hidden: _passHidden,
                onToggle: () => setState(() => _passHidden = !_passHidden)),
            _btn(label: "Đăng nhập", color: const Color(0xff1565C0),
                onTap: _svLogin),
          ],
        ],
      ),
    );
  }

  Widget _buildTeacherForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _backBtn(),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xff2E7D32).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person, color: Color(0xff2E7D32), size: 28),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Giáo viên", style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
                  Text("Đăng nhập bằng email",
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          _input(ctrl: _gvEmailCtrl, hint: "Email", icon: Icons.email_outlined),
          _input(ctrl: _gvPassCtrl, hint: "Mật khẩu",
              icon: Icons.lock_outline, isPass: true,
              hidden: _gvPassHidden,
              onToggle: () => setState(() => _gvPassHidden = !_gvPassHidden)),
          _btn(label: "Đăng nhập", color: const Color(0xff2E7D32),
              onTap: _gvLogin),
        ],
      ),
    );
  }

  Widget _buildAdminForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _backBtn(),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xff6A1B9A).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.admin_panel_settings,
                    color: Color(0xff6A1B9A), size: 28),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Admin", style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
                  Text("Quản lý toàn hệ thống",
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          _input(ctrl: _adUserCtrl, hint: "Tên đăng nhập",
              icon: Icons.person_outline),
          _input(ctrl: _adPassCtrl, hint: "Mật khẩu",
              icon: Icons.lock_outline, isPass: true,
              hidden: _adPassHidden,
              onToggle: () => setState(() => _adPassHidden = !_adPassHidden)),
          _btn(label: "Đăng nhập", color: const Color(0xff6A1B9A),
              onTap: _adLogin),
        ],
      ),
    );
  }

  Widget _backBtn() => TextButton.icon(
    onPressed: () => setState(() {
      _step = 0; _svRegistered = null; _svFullName = "";
    }),
    icon: const Icon(Icons.arrow_back_ios, size: 16),
    label: const Text("Quay lại"),
    style: TextButton.styleFrom(foregroundColor: Colors.grey),
  );

  Widget _input({
    required TextEditingController ctrl, required String hint,
    required IconData icon, bool isPass = false,
    bool? hidden, VoidCallback? onToggle, bool enabled = true,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: enabled ? Colors.white : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        boxShadow: enabled ? [BoxShadow(
          color: Colors.indigo.withOpacity(0.07),
          blurRadius: 10, offset: const Offset(0, 3),
        )] : [],
      ),
      child: TextField(
        controller: ctrl,
        obscureText: isPass ? (hidden ?? true) : false,
        enabled: enabled,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xff3F51B5), size: 20),
          suffixIcon: isPass ? IconButton(
            icon: Icon(hidden! ? Icons.visibility_off : Icons.visibility,
                color: Colors.grey, size: 20),
            onPressed: onToggle,
          ) : null,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          filled: true, fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(
              vertical: 14, horizontal: 16),
        ),
      ),
    );
  }

  Widget _btn({
    required String label, required Color color, required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity, height: 50,
      child: ElevatedButton(
        onPressed: _loading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color, foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          elevation: 3,
        ),
        child: _loading
            ? const SizedBox(width: 22, height: 22,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
            : Text(label, style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold)),
      ),
    );
  }
}