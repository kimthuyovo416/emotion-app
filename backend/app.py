from flask import Flask, request, jsonify
from flask_cors import CORS
import pickle, re, mysql.connector

app = Flask(__name__)
CORS(app, resources={r"/*": {"origins": "*"}})

@app.route("/", methods=["GET"])
def index():
    return jsonify({
        "status": "OK",
        "message": "EmotionApp Flask server is running"
    })

with open("sentiment_model.pkl", "rb") as f:
    model = pickle.load(f)

def get_db():
    return mysql.connector.connect(
        host="127.0.0.1",
        user="root",
        password="",
        database="emotionapp"
    )

def preprocess(text):
    text = str(text).lower()
    text = re.sub(
        r"[^a-zàáạảãâầấậẩẫăằắặẳẵ"
        r"èéẹẻẽêềếệểễìíịỉĩ"
        r"òóọỏõôồốộổỗơờớợởỡ"
        r"ùúụủũưừứựửữỳýỵỷỹđ\s]",
        " ", text
    )
    return re.sub(r"\s+", " ", text).strip()

def cors_ok():
    r = jsonify({"status": "ok"})
    r.headers.add("Access-Control-Allow-Origin", "*")
    r.headers.add("Access-Control-Allow-Headers", "Content-Type")
    r.headers.add("Access-Control-Allow-Methods",
                  "GET,POST,PUT,DELETE,OPTIONS")
    return r, 200

# ============================================================
# PREDICT — Phân tích cảm xúc tự do ✅ THÊM MỚI
# ============================================================

@app.route("/predict", methods=["POST", "OPTIONS"])
def predict():
    if request.method == "OPTIONS": return cors_ok()

    data = request.get_json()
    if not data or "text" not in data:
        return jsonify({"error": "Missing text"}), 400

    raw_text = data["text"].strip()
    if not raw_text:
        return jsonify({"error": "Text is empty"}), 400

    cleaned    = preprocess(raw_text)
    sentiment  = model.predict([cleaned])[0]
    proba      = model.predict_proba([cleaned])[0]
    confidence = round(float(max(proba)) * 100, 2)

    return jsonify({
        "sentiment":  sentiment,
        "confidence": confidence
    })

# ============================================================
# AUTH — SINH VIÊN
# ============================================================

@app.route("/student/check", methods=["POST", "OPTIONS"])
def student_check():
    if request.method == "OPTIONS": return cors_ok()
    data = request.get_json()
    sid  = data.get("student_id", "").strip()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute("SELECT * FROM students WHERE student_id=%s", (sid,))
        student = cur.fetchone()
        cur.close(); db.close()
        if not student:
            return jsonify({"error": "Mã sinh viên không tồn tại"}), 404
        if student["password"]:
            return jsonify({"status": "registered",
                            "full_name": student["full_name"]})
        return jsonify({"status": "not_registered",
                        "full_name": student["full_name"]})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/student/register", methods=["POST", "OPTIONS"])
def student_register():
    if request.method == "OPTIONS": return cors_ok()
    data = request.get_json()
    sid  = data.get("student_id", "").strip()
    pwd  = data.get("password", "").strip()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute(
            "UPDATE students SET password=%s "
            "WHERE student_id=%s AND password IS NULL",
            (pwd, sid)
        )
        db.commit()
        if cur.rowcount == 0:
            return jsonify(
                {"error": "Đã đăng ký rồi hoặc mã SV không đúng"}), 400
        cur.close(); db.close()
        return jsonify({"message": "Đăng ký thành công"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/student/login", methods=["POST", "OPTIONS"])
def student_login():
    if request.method == "OPTIONS": return cors_ok()
    data = request.get_json()
    sid  = data.get("student_id", "").strip()
    pwd  = data.get("password", "").strip()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute(
            "SELECT * FROM students WHERE student_id=%s AND password=%s",
            (sid, pwd)
        )
        student = cur.fetchone()
        cur.close(); db.close()
        if not student:
            return jsonify({"error": "Sai mã SV hoặc mật khẩu"}), 401
        student["created_at"] = str(student["created_at"])
        return jsonify({"user": student, "role": "student"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ============================================================
# SINH VIÊN — Môn học & Đánh giá
# ============================================================

@app.route("/student/subjects/<int:student_id>",
           methods=["GET", "OPTIONS"])
def get_student_subjects(student_id):
    if request.method == "OPTIONS": return cors_ok()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute("""
            SELECT s.id, s.subject_code, s.subject_name, s.semester,
                   t.full_name as teacher_name,
                   (SELECT COUNT(*) FROM reviews r
                    WHERE r.student_id=%s AND r.subject_id=s.id) as reviewed
            FROM student_subjects ss
            JOIN subjects s ON s.id = ss.subject_id
            LEFT JOIN teachers t ON t.id = s.teacher_id
            WHERE ss.student_id=%s
        """, (student_id, student_id))
        rows = cur.fetchall()
        cur.close(); db.close()
        return jsonify(rows)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ✅ THÊM OPTIONS vào get_review
@app.route("/student/review/<int:student_id>/<int:subject_id>",
           methods=["GET", "OPTIONS"])
def get_review(student_id, subject_id):
    if request.method == "OPTIONS": return cors_ok()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute(
            "SELECT * FROM reviews "
            "WHERE student_id=%s AND subject_id=%s",
            (student_id, subject_id)
        )
        row = cur.fetchone()
        cur.close(); db.close()
        if row:
            row["created_at"] = str(row["created_at"])
            return jsonify(row)
        return jsonify(None)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/student/review", methods=["POST", "OPTIONS"])
def submit_review():
    if request.method == "OPTIONS": return cors_ok()
    data       = request.get_json()
    student_id = data.get("student_id")
    subject_id = data.get("subject_id")
    comment    = data.get("comment", "").strip()
    if not comment:
        return jsonify({"error": "Vui lòng nhập nhận xét"}), 400

    cleaned    = preprocess(comment)
    sentiment  = model.predict([cleaned])[0]
    proba      = model.predict_proba([cleaned])[0]
    confidence = round(float(max(proba)) * 100, 2)
    try:
        db = get_db(); cur = db.cursor()
        cur.execute("""
            INSERT INTO reviews
                (student_id, subject_id, comment, sentiment, confidence)
            VALUES (%s, %s, %s, %s, %s)
            ON DUPLICATE KEY UPDATE
                comment    = VALUES(comment),
                sentiment  = VALUES(sentiment),
                confidence = VALUES(confidence),
                created_at = CURRENT_TIMESTAMP
        """, (student_id, subject_id, comment, sentiment, confidence))
        db.commit(); cur.close(); db.close()
        return jsonify({"sentiment": sentiment, "confidence": confidence})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ============================================================
# AUTH — GIÁO VIÊN
# ============================================================

@app.route("/teacher/login", methods=["POST", "OPTIONS"])
def teacher_login():
    if request.method == "OPTIONS": return cors_ok()
    data  = request.get_json()
    email = data.get("email", "").strip()
    pwd   = data.get("password", "").strip()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute(
            "SELECT t.*, GROUP_CONCAT(s.subject_name SEPARATOR ', ') "
            "as subjects "
            "FROM teachers t "
            "LEFT JOIN subjects s ON s.teacher_id = t.id "
            "WHERE t.email=%s AND t.password=%s "
            "GROUP BY t.id",
            (email, pwd)
        )
        teacher = cur.fetchone()
        cur.close(); db.close()
        if not teacher:
            return jsonify({"error": "Sai email hoặc mật khẩu"}), 401
        teacher["created_at"] = str(teacher["created_at"])
        return jsonify({"user": teacher, "role": "teacher"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ============================================================
# GIÁO VIÊN — Thống kê
# ============================================================

@app.route("/teacher/stats/<int:teacher_id>",
           methods=["GET", "OPTIONS"])
def teacher_stats(teacher_id):
    if request.method == "OPTIONS": return cors_ok()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute("""
            SELECT s.id, s.subject_code, s.subject_name, s.semester,
                   COUNT(r.id)                       as total,
                   SUM(r.sentiment='positive')       as positive,
                   SUM(r.sentiment='negative')       as negative,
                   SUM(r.sentiment='neutral')        as neutral,
                   ROUND(AVG(r.confidence), 1)       as avg_confidence
            FROM subjects s
            LEFT JOIN reviews r ON r.subject_id = s.id
            WHERE s.teacher_id=%s
            GROUP BY s.id
        """, (teacher_id,))
        rows = cur.fetchall()
        for row in rows:
            cur.execute("""
                SELECT r.comment, r.sentiment, r.confidence, r.created_at
                FROM reviews r
                WHERE r.subject_id=%s
                ORDER BY r.created_at DESC LIMIT 20
            """, (row["id"],))
            comments = cur.fetchall()
            for c in comments:
                c["created_at"] = str(c["created_at"])
            row["comments"] = comments
        cur.close(); db.close()
        return jsonify(rows)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ============================================================
# AUTH — ADMIN
# ============================================================

@app.route("/admin/login", methods=["POST", "OPTIONS"])
def admin_login():
    if request.method == "OPTIONS": return cors_ok()
    data  = request.get_json()
    uname = data.get("username", "").strip()
    pwd   = data.get("password", "").strip()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute(
            "SELECT * FROM admins WHERE username=%s AND password=%s",
            (uname, pwd)
        )
        admin = cur.fetchone()
        cur.close(); db.close()
        if not admin:
            return jsonify(
                {"error": "Sai tên đăng nhập hoặc mật khẩu"}), 401
        admin["created_at"] = str(admin["created_at"])
        return jsonify({"user": admin, "role": "admin"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ============================================================
# ADMIN — Thống kê
# ============================================================

@app.route("/admin/stats", methods=["GET", "OPTIONS"])
def admin_stats():
    if request.method == "OPTIONS": return cors_ok()
    period = request.args.get("period", "month")
    if period == "week":
        date_expr = "YEARWEEK(created_at)"
        label     = "CONCAT(YEAR(created_at),'-W',WEEK(created_at))"
    elif period == "year":
        date_expr = "YEAR(created_at)"
        label     = "YEAR(created_at)"
    else:
        date_expr = "DATE_FORMAT(created_at,'%Y-%m')"
        label     = "DATE_FORMAT(created_at,'%Y-%m')"
    try:
        db = get_db(); cur = db.cursor(dictionary=True)

        cur.execute("SELECT COUNT(*) as total FROM reviews")
        total = cur.fetchone()["total"]

        cur.execute(
            "SELECT COUNT(*) as total FROM students "
            "WHERE password IS NOT NULL")
        total_students = cur.fetchone()["total"]

        cur.execute("SELECT COUNT(*) as total FROM teachers")
        total_teachers = cur.fetchone()["total"]

        cur.execute("SELECT COUNT(*) as total FROM subjects")
        total_subjects = cur.fetchone()["total"]

        cur.execute(f"""
            SELECT {label} as period,
                   COUNT(*) as total,
                   SUM(sentiment='positive') as positive,
                   SUM(sentiment='negative') as negative,
                   SUM(sentiment='neutral')  as neutral
            FROM reviews
            GROUP BY {date_expr}
            ORDER BY {date_expr} DESC
            LIMIT 12
        """)
        chart = cur.fetchall()

        cur.execute("""
            SELECT s.subject_name, s.subject_code,
                   t.full_name as teacher_name,
                   COUNT(r.id)                  as total,
                   SUM(r.sentiment='positive')  as positive,
                   SUM(r.sentiment='negative')  as negative,
                   SUM(r.sentiment='neutral')   as neutral
            FROM subjects s
            LEFT JOIN reviews r  ON r.subject_id = s.id
            LEFT JOIN teachers t ON t.id = s.teacher_id
            GROUP BY s.id
            ORDER BY total DESC
        """)
        by_subject = cur.fetchall()

        cur.execute("""
            SELECT r.id, r.comment, r.sentiment, r.confidence,
                   r.created_at,
                   st.full_name  as student_name,
                   st.student_id as student_code,
                   s.subject_name
            FROM reviews r
            JOIN students st ON st.id = r.student_id
            JOIN subjects s  ON s.id  = r.subject_id
            ORDER BY r.created_at DESC
            LIMIT 100
        """)
        all_reviews = cur.fetchall()
        for rev in all_reviews:
            rev["created_at"] = str(rev["created_at"])

        cur.close(); db.close()
        return jsonify({
            "summary": {
                "total_reviews":  total,
                "total_students": total_students,
                "total_teachers": total_teachers,
                "total_subjects": total_subjects,
            },
            "chart":       chart,
            "by_subject":  by_subject,
            "all_reviews": all_reviews,
        })
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ============================================================
# ADMIN — CRUD Giáo viên
# ============================================================

@app.route("/admin/teachers", methods=["GET", "OPTIONS"])
def get_teachers():
    if request.method == "OPTIONS": return cors_ok()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute("""
            SELECT t.*,
                   GROUP_CONCAT(s.subject_name SEPARATOR ', ') as subjects
            FROM teachers t
            LEFT JOIN subjects s ON s.teacher_id = t.id
            GROUP BY t.id
            ORDER BY t.full_name
        """)
        rows = cur.fetchall()
        for r in rows:
            r["created_at"] = str(r["created_at"])
        cur.close(); db.close()
        return jsonify(rows)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/teachers", methods=["POST", "OPTIONS"])
def add_teacher():
    if request.method == "OPTIONS": return cors_ok()
    d = request.get_json()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute(
            "INSERT INTO teachers "
            "(full_name, gender, email, password) "
            "VALUES (%s, %s, %s, %s)",
            (d["full_name"], d.get("gender", "Nam"),
             d.get("email", ""), d.get("password", "teacher123"))
        )
        db.commit()
        new_id = cur.lastrowid
        cur.close(); db.close()
        return jsonify({"message": "Thêm thành công", "id": new_id})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/teachers/<int:tid>", methods=["PUT", "OPTIONS"])
def update_teacher(tid):
    if request.method == "OPTIONS": return cors_ok()
    d = request.get_json()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute(
            "UPDATE teachers "
            "SET full_name=%s, gender=%s, email=%s "
            "WHERE id=%s",
            (d["full_name"], d.get("gender", "Nam"),
             d.get("email", ""), tid)
        )
        db.commit(); cur.close(); db.close()
        return jsonify({"message": "Cập nhật thành công"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/teachers/<int:tid>", methods=["DELETE", "OPTIONS"])
def delete_teacher(tid):
    if request.method == "OPTIONS": return cors_ok()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute("DELETE FROM teachers WHERE id=%s", (tid,))
        db.commit(); cur.close(); db.close()
        return jsonify({"message": "Xóa thành công"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ============================================================
# ADMIN — CRUD Môn học
# ============================================================

@app.route("/admin/subjects", methods=["GET", "OPTIONS"])
def get_subjects():
    if request.method == "OPTIONS": return cors_ok()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute("""
            SELECT s.*, t.full_name as teacher_name
            FROM subjects s
            LEFT JOIN teachers t ON t.id = s.teacher_id
            ORDER BY s.subject_code
        """)
        rows = cur.fetchall()
        cur.close(); db.close()
        return jsonify(rows)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/subjects", methods=["POST", "OPTIONS"])
def add_subject():
    if request.method == "OPTIONS": return cors_ok()
    d = request.get_json()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute(
            "INSERT INTO subjects "
            "(subject_code, subject_name, teacher_id, semester) "
            "VALUES (%s, %s, %s, %s)",
            (d["subject_code"], d["subject_name"],
             d.get("teacher_id"), d.get("semester", ""))
        )
        db.commit(); cur.close(); db.close()
        return jsonify({"message": "Thêm thành công"})
    except mysql.connector.IntegrityError:
        return jsonify({"error": "Mã môn học đã tồn tại"}), 409
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/subjects/<int:sid>", methods=["PUT", "OPTIONS"])
def update_subject(sid):
    if request.method == "OPTIONS": return cors_ok()
    d = request.get_json()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute(
            "UPDATE subjects "
            "SET subject_name=%s, teacher_id=%s, semester=%s "
            "WHERE id=%s",
            (d["subject_name"], d.get("teacher_id"),
             d.get("semester", ""), sid)
        )
        db.commit(); cur.close(); db.close()
        return jsonify({"message": "Cập nhật thành công"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/subjects/<int:sid>", methods=["DELETE", "OPTIONS"])
def delete_subject(sid):
    if request.method == "OPTIONS": return cors_ok()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute("DELETE FROM subjects WHERE id=%s", (sid,))
        db.commit(); cur.close(); db.close()
        return jsonify({"message": "Xóa thành công"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ============================================================
# ADMIN — CRUD Sinh viên
# ============================================================

@app.route("/admin/students", methods=["GET", "OPTIONS"])
def get_students():
    if request.method == "OPTIONS": return cors_ok()
    try:
        db = get_db(); cur = db.cursor(dictionary=True)
        cur.execute("""
            SELECT id, student_id, full_name, email, class_name,
                   IF(password IS NULL,
                      'Chưa đăng ký', 'Đã đăng ký') as status,
                   created_at
            FROM students
            ORDER BY student_id
        """)
        rows = cur.fetchall()
        for r in rows:
            r["created_at"] = str(r["created_at"])
        cur.close(); db.close()
        return jsonify(rows)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/students", methods=["POST", "OPTIONS"])
def add_student():
    if request.method == "OPTIONS": return cors_ok()
    d = request.get_json()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute(
            "INSERT INTO students "
            "(student_id, full_name, email, class_name) "
            "VALUES (%s, %s, %s, %s)",
            (d["student_id"], d["full_name"],
             d.get("email", ""), d.get("class_name", ""))
        )
        db.commit(); cur.close(); db.close()
        return jsonify({"message": "Thêm thành công"})
    except mysql.connector.IntegrityError:
        return jsonify({"error": "Mã sinh viên đã tồn tại"}), 409
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/students/<int:sid>/subjects",
           methods=["POST", "OPTIONS"])
def assign_subject(sid):
    if request.method == "OPTIONS": return cors_ok()
    d = request.get_json()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute(
            "INSERT IGNORE INTO student_subjects "
            "(student_id, subject_id) VALUES (%s, %s)",
            (sid, d["subject_id"])
        )
        db.commit(); cur.close(); db.close()
        return jsonify({"message": "Gán môn thành công"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/students/<int:sid>", methods=["PUT", "OPTIONS"])
def update_student(sid):
    if request.method == "OPTIONS": return cors_ok()
    d = request.get_json()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute(
            "UPDATE students SET full_name=%s, email=%s, class_name=%s "
            "WHERE id=%s",
            (d["full_name"], d.get("email", ""),
             d.get("class_name", ""), sid)
        )
        db.commit(); cur.close(); db.close()
        return jsonify({"message": "Cập nhật thành công"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/admin/students/<int:sid>", methods=["DELETE", "OPTIONS"])
def delete_student(sid):
    if request.method == "OPTIONS": return cors_ok()
    try:
        db = get_db(); cur = db.cursor()
        cur.execute("DELETE FROM students WHERE id=%s", (sid,))
        db.commit(); cur.close(); db.close()
        return jsonify({"message": "Xóa thành công"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500
    
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)