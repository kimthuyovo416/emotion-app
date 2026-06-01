import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  final String baseUrl = "http://172.20.10.8:5000";

  // ── SINH VIÊN ──────────────────────────────
  Future<Map<String, dynamic>> studentCheck(String studentId) async {
    final res = await http.post(Uri.parse("$baseUrl/student/check"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"student_id": studentId}));
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> studentRegister(
      String studentId, String password) async {
    final res = await http.post(Uri.parse("$baseUrl/student/register"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"student_id": studentId, "password": password}));
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> studentLogin(
      String studentId, String password) async {
    final res = await http.post(Uri.parse("$baseUrl/student/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"student_id": studentId, "password": password}));
    return jsonDecode(res.body);
  }

  Future<List<dynamic>> getStudentSubjects(int studentId) async {
    final res = await http.get(
        Uri.parse("$baseUrl/student/subjects/$studentId"));
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>?> getReview(
      int studentId, int subjectId) async {
    final res = await http.get(
        Uri.parse("$baseUrl/student/review/$studentId/$subjectId"));
    final body = jsonDecode(res.body);
    if (body == null) return null;
    return Map<String, dynamic>.from(body);
  }

  Future<Map<String, dynamic>> submitReview(
      int studentId, int subjectId, String comment) async {
    final res = await http.post(Uri.parse("$baseUrl/student/review"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "student_id": studentId,
          "subject_id": subjectId,
          "comment":    comment,
        }));
    return jsonDecode(res.body);
  }

  // ✅ Phân tích tự do — nằm TRONG class
  Future<Map<String, dynamic>> predict(String text) async {
    final res = await http.post(
      Uri.parse("$baseUrl/predict"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"text": text}),
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception("API error: ${res.statusCode}");
  }

  // ── GIÁO VIÊN ─────────────────────────────
  Future<Map<String, dynamic>> teacherLogin(
      String email, String password) async {
    final res = await http.post(Uri.parse("$baseUrl/teacher/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email, "password": password}));
    return jsonDecode(res.body);
  }

  Future<List<dynamic>> getTeacherStats(int teacherId) async {
    final res = await http.get(
        Uri.parse("$baseUrl/teacher/stats/$teacherId"));
    return jsonDecode(res.body);
  }

  // ── ADMIN ──────────────────────────────────
  Future<Map<String, dynamic>> adminLogin(
      String username, String password) async {
    final res = await http.post(Uri.parse("$baseUrl/admin/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"username": username, "password": password}));
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> getAdminStats(
      {String period = "month"}) async {
    final res = await http.get(
        Uri.parse("$baseUrl/admin/stats?period=$period"));
    return jsonDecode(res.body);
  }

  Future<List<dynamic>> getTeachers() async {
    final res = await http.get(Uri.parse("$baseUrl/admin/teachers"));
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> addTeacher(
      Map<String, dynamic> data) async {
    final res = await http.post(Uri.parse("$baseUrl/admin/teachers"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(data));
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> updateTeacher(
      int id, Map<String, dynamic> data) async {
    final res = await http.put(Uri.parse("$baseUrl/admin/teachers/$id"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(data));
    return jsonDecode(res.body);
  }

  Future<void> deleteTeacher(int id) async {
    await http.delete(Uri.parse("$baseUrl/admin/teachers/$id"));
  }

  Future<List<dynamic>> getSubjects() async {
    final res = await http.get(Uri.parse("$baseUrl/admin/subjects"));
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> addSubject(
      Map<String, dynamic> data) async {
    final res = await http.post(Uri.parse("$baseUrl/admin/subjects"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(data));
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> updateSubject(
      int id, Map<String, dynamic> data) async {
    final res = await http.put(Uri.parse("$baseUrl/admin/subjects/$id"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(data));
    return jsonDecode(res.body);
  }

  Future<void> deleteSubject(int id) async {
    await http.delete(Uri.parse("$baseUrl/admin/subjects/$id"));
  }

  Future<List<dynamic>> getStudents() async {
    final res = await http.get(Uri.parse("$baseUrl/admin/students"));
    return jsonDecode(res.body);
  }

 Future<Map<String, dynamic>> addStudent(
      Map<String, dynamic> data) async {
    final res = await http.post(Uri.parse("$baseUrl/admin/students"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(data));
    return jsonDecode(res.body);
  }

  Future<void> deleteStudent(int id) async {
    await http.delete(Uri.parse("$baseUrl/admin/students/$id"));
  }

  Future<Map<String, dynamic>> updateStudent(
      int id, Map<String, dynamic> data) async {
    final res = await http.put(
      Uri.parse("$baseUrl/admin/students/$id"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(data),
    );
    return jsonDecode(res.body);
  }

} 