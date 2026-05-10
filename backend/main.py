from __future__ import annotations

import os
import secrets
from datetime import datetime, timedelta, timezone

from fastapi import Depends, FastAPI, HTTPException, status
from fastapi import Header
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import Response
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.db import Base, engine, session_scope
from app.models import AttendanceRecord, Course, Instructor, InstructorCourse, SessionQr, Student
from app.pdf_reports import build_session_attendance_report_pdf
from app.qr_utils import parse_qr_payload
from app.schemas import (
    AdminAssignInstructorCourseIn,
    AdminCreateCourseIn,
    AdminCreateInstructorIn,
    AdminCreateStudentIn,
    AttendanceRecordOut,
    AttendanceScanIn,
    CreateSessionIn,
    DashboardStatsOut,
    ErrorResponse,
    InstructorCourseOut,
    InstructorLoginIn,
    InstructorProfileOut,
    InstructorSessionQrOut,
    QrValidateIn,
    QRCodeOut,
    RecentScanRecordOut,
    StudentLoginIn,
    StudentOut,
)
from app.security import hash_password, verify_password


app = FastAPI(title="Smart Attendance System API")


def _get_allowed_origins() -> list[str]:
    raw = os.getenv("CORS_ALLOW_ORIGINS", "*").strip()
    if not raw:
        return ["*"]
    if raw == "*":
        return ["*"]
    return [o.strip() for o in raw.split(",") if o.strip()]


app.add_middleware(
    CORSMiddleware,
    allow_origins=_get_allowed_origins(),
    # This MVP does not rely on cookies; keep credentials off so `*` origins work.
    allow_credentials=False,
    allow_methods=["*"] ,
    allow_headers=["*"],
)


def get_db() -> Session:
    with session_scope() as session:
        yield session


def _require_admin_token(x_admin_token: str | None = Header(default=None)) -> None:
    """MVP bootstrap guard.

    If ADMIN_BOOTSTRAP_TOKEN is not set, the admin endpoints are disabled.
    """

    expected = os.getenv("ADMIN_BOOTSTRAP_TOKEN", "").strip()
    if not expected:
        # Hide the existence of these routes unless explicitly enabled.
        raise HTTPException(status_code=404, detail={"message": "Not found."})

    if not x_admin_token or x_admin_token.strip() != expected:
        raise HTTPException(status_code=401, detail={"message": "Invalid admin token."})


@app.on_event("startup")
def _startup() -> None:
    # For MVP we create tables automatically. In production, use migrations.
    Base.metadata.create_all(bind=engine)


@app.get("/", tags=["health"])
def read_root() -> dict:
    return {"message": "Smart Attendance API is running."}


@app.post(
    "/admin/students",
    response_model=StudentOut,
    responses={401: {"model": ErrorResponse}, 404: {"model": ErrorResponse}, 409: {"model": ErrorResponse}},
    tags=["admin"],
    dependencies=[Depends(_require_admin_token)],
)
def admin_create_student(payload: AdminCreateStudentIn, db: Session = Depends(get_db)) -> StudentOut:
    student_id = payload.id.strip()
    if db.get(Student, student_id):
        raise HTTPException(status_code=409, detail={"message": "Student already exists."})

    row = Student(
        id=student_id,
        name=payload.name,
        email=payload.email,
        department=payload.department,
        level=payload.level,
        password_hash=hash_password(payload.password),
    )
    db.add(row)
    db.flush()

    return StudentOut(
        id=row.id,
        name=row.name,
        email=row.email,
        department=row.department,
        level=row.level,
    )


@app.post(
    "/admin/instructors",
    response_model=InstructorProfileOut,
    responses={401: {"model": ErrorResponse}, 404: {"model": ErrorResponse}, 409: {"model": ErrorResponse}},
    tags=["admin"],
    dependencies=[Depends(_require_admin_token)],
)
def admin_create_instructor(payload: AdminCreateInstructorIn, db: Session = Depends(get_db)) -> InstructorProfileOut:
    instructor_id = payload.id.strip()
    if db.get(Instructor, instructor_id):
        raise HTTPException(status_code=409, detail={"message": "Instructor already exists."})

    row = Instructor(
        id=instructor_id,
        name=payload.name,
        email=payload.email,
        password_hash=hash_password(payload.password),
    )
    db.add(row)
    db.flush()

    return InstructorProfileOut(id=row.id, name=row.name, email=row.email)


@app.post(
    "/admin/courses",
    response_model=InstructorCourseOut,
    responses={401: {"model": ErrorResponse}, 404: {"model": ErrorResponse}, 409: {"model": ErrorResponse}},
    tags=["admin"],
    dependencies=[Depends(_require_admin_token)],
)
def admin_create_course(payload: AdminCreateCourseIn, db: Session = Depends(get_db)) -> InstructorCourseOut:
    course_id = payload.id.strip()
    if db.get(Course, course_id):
        raise HTTPException(status_code=409, detail={"message": "Course already exists."})

    row = Course(id=course_id, title=payload.title)
    db.add(row)
    db.flush()
    return InstructorCourseOut(id=row.id, title=row.title)


@app.post(
    "/admin/instructor-courses",
    responses={
        200: {"model": dict},
        400: {"model": ErrorResponse},
        401: {"model": ErrorResponse},
        404: {"model": ErrorResponse},
        409: {"model": ErrorResponse},
    },
    tags=["admin"],
    dependencies=[Depends(_require_admin_token)],
)
def admin_assign_instructor_course(
    payload: AdminAssignInstructorCourseIn,
    db: Session = Depends(get_db),
) -> dict:
    instructor = db.get(Instructor, payload.instructorId.strip())
    if not instructor:
        raise HTTPException(status_code=400, detail={"message": "Instructor not found."})
    course = db.get(Course, payload.courseId.strip())
    if not course:
        raise HTTPException(status_code=400, detail={"message": "Course not found."})

    link = InstructorCourse(instructor_id=instructor.id, course_id=course.id)
    db.add(link)
    try:
        db.flush()
    except IntegrityError:
        raise HTTPException(status_code=409, detail={"message": "Instructor already assigned to course."})

    return {"message": "Assigned."}


@app.post(
    "/auth/student/login",
    response_model=StudentOut,
    responses={401: {"model": ErrorResponse}},
    tags=["auth"],
)
def student_login(payload: StudentLoginIn, db: Session = Depends(get_db)) -> StudentOut:
    student: Student | None = db.get(Student, payload.studentId.strip())
    if not student or not verify_password(payload.password, student.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail={"message": "Invalid Student ID or password."},
        )
    return StudentOut(
        id=student.id,
        name=student.name,
        email=student.email,
        department=student.department,
        level=student.level,
    )


@app.post(
    "/auth/instructor/login",
    response_model=InstructorProfileOut,
    responses={401: {"model": ErrorResponse}},
    tags=["auth"],
)
def instructor_login(payload: InstructorLoginIn, db: Session = Depends(get_db)) -> InstructorProfileOut:
    instructor: Instructor | None = db.get(Instructor, payload.instructorId.strip())
    if not instructor or not verify_password(payload.password, instructor.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail={"message": "Invalid instructor credentials."},
        )
    return InstructorProfileOut(id=instructor.id, name=instructor.name, email=instructor.email)


@app.get(
    "/students/{student_id}/attendance",
    response_model=list[AttendanceRecordOut],
    tags=["attendance"],
)
def get_attendance_history(student_id: str, db: Session = Depends(get_db)) -> list[AttendanceRecordOut]:
    latest_per_session = (
        select(
            AttendanceRecord.session_id.label("session_id"),
            func.max(AttendanceRecord.check_in_time).label("latest_time"),
        )
        .where(AttendanceRecord.student_id == student_id)
        .group_by(AttendanceRecord.session_id)
        .subquery()
    )

    stmt = (
        select(AttendanceRecord, SessionQr)
        .join(SessionQr, AttendanceRecord.session_id == SessionQr.id)
        .join(
            latest_per_session,
            (AttendanceRecord.session_id == latest_per_session.c.session_id)
            & (AttendanceRecord.check_in_time == latest_per_session.c.latest_time),
        )
        .where(AttendanceRecord.student_id == student_id)
        .order_by(AttendanceRecord.check_in_time.desc())
    )
    rows = db.execute(stmt).all()
    return [
        AttendanceRecordOut(
            id=record.id,
            studentId=record.student_id,
            lectureId=session.lecture_id,
            lectureTitle=session.lecture_title,
            checkInTime=_as_utc(record.check_in_time),
            status=record.status,
            qrCodeId=session.id,
        )
        for record, session in rows
    ]


def _as_utc(dt: datetime) -> datetime:
    # Ensure we emit ISO-8601 consistently.
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


@app.post(
    "/qr/validate",
    response_model=QRCodeOut,
    responses={404: {"model": ErrorResponse}},
    tags=["qr"],
)
def validate_qr(payload: QrValidateIn, db: Session = Depends(get_db)) -> QRCodeOut:
    session: SessionQr | None = db.scalar(select(SessionQr).where(SessionQr.payload == payload.payload))
    if not session:
        raise HTTPException(status_code=404, detail={"message": "QR code is invalid or expired."})
    now = datetime.now(timezone.utc)
    if session.expires_at <= now:
        raise HTTPException(status_code=404, detail={"message": "QR code is invalid or expired."})

    return QRCodeOut(
        id=session.id,
        lectureId=session.lecture_id,
        lectureTitle=session.lecture_title,
        createdAt=_as_utc(session.created_at),
        expiresAt=_as_utc(session.expires_at),
        payload=session.payload,
        createdByInstructorId=session.instructor_id,
    )


@app.post(
    "/attendance/scan",
    response_model=AttendanceRecordOut,
    responses={400: {"model": ErrorResponse}},
    tags=["attendance"],
)
def scan_attendance(payload: AttendanceScanIn, db: Session = Depends(get_db)) -> AttendanceRecordOut:
    student_id = payload.studentId.strip()
    student = db.get(Student, student_id)
    if not student:
        raise HTTPException(status_code=400, detail={"message": "Student not found."})

    parsed = parse_qr_payload(payload.qrData)

    session: SessionQr | None = None
    if parsed.session:
        session = db.get(SessionQr, parsed.session)
        if session and parsed.token and session.token != parsed.token:
            session = None

    # Fallback: match by payload (opaque string)
    if not session:
        session = db.scalar(select(SessionQr).where(SessionQr.payload == payload.qrData))

    if not session:
        raise HTTPException(status_code=400, detail={"message": "QR code is invalid."})
    now = datetime.now(timezone.utc)
    if session.expires_at <= now:
        raise HTTPException(status_code=400, detail={"message": "QR code is expired."})

    existing: AttendanceRecord | None = db.scalar(
        select(AttendanceRecord).where(
            AttendanceRecord.student_id == student_id,
            AttendanceRecord.session_id == session.id,
        )
    )
    if existing:
        raise HTTPException(status_code=400, detail={"message": "Already checked in."})

    record = AttendanceRecord(student_id=student_id, session_id=session.id, status="present")
    db.add(record)
    try:
        db.flush()
    except IntegrityError:
        raise HTTPException(status_code=400, detail={"message": "Already checked in."})

    return AttendanceRecordOut(
        id=record.id,
        studentId=record.student_id,
        lectureId=session.lecture_id,
        lectureTitle=session.lecture_title,
        checkInTime=_as_utc(record.check_in_time),
        status=record.status,
        qrCodeId=session.id,
    )


@app.get(
    "/instructors/{instructor_id}/courses",
    response_model=list[InstructorCourseOut],
    tags=["instructor"],
)
def get_instructor_courses(instructor_id: str, db: Session = Depends(get_db)) -> list[InstructorCourseOut]:
    stmt = (
        select(Course)
        .join(InstructorCourse, InstructorCourse.course_id == Course.id)
        .where(InstructorCourse.instructor_id == instructor_id)
        .order_by(Course.title.asc())
    )
    courses = db.scalars(stmt).all()
    return [InstructorCourseOut(id=c.id, title=c.title) for c in courses]


@app.get(
    "/instructors/{instructor_id}/dashboard-stats",
    response_model=DashboardStatsOut,
    tags=["instructor"],
)
def dashboard_stats(instructor_id: str, db: Session = Depends(get_db)) -> DashboardStatsOut:
    now = datetime.now(timezone.utc)
    total_students = db.scalar(select(func.count()).select_from(Student)) or 0
    active_sessions = (
        db.scalar(
            select(func.count()).select_from(SessionQr).where(
                SessionQr.instructor_id == instructor_id,
                SessionQr.expires_at > now,
            )
        )
        or 0
    )

    today = now.date()
    present_today = (
        db.scalar(
            select(func.count(func.distinct(AttendanceRecord.student_id)))
            .join(SessionQr, AttendanceRecord.session_id == SessionQr.id)
            .where(
                SessionQr.instructor_id == instructor_id,
                func.date(AttendanceRecord.check_in_time) == today,
            )
        )
        or 0
    )

    return DashboardStatsOut(
        totalStudents=int(total_students),
        presentToday=int(present_today),
        activeSessions=int(active_sessions),
    )


@app.get(
    "/instructors/{instructor_id}/recent-attendance",
    response_model=list[RecentScanRecordOut],
    tags=["instructor"],
)
def recent_attendance(instructor_id: str, db: Session = Depends(get_db)) -> list[RecentScanRecordOut]:
    # De-dupe in case the DB was created before the unique constraint existed.
    latest_per_student_session = (
        select(
            AttendanceRecord.student_id.label("student_id"),
            AttendanceRecord.session_id.label("session_id"),
            func.max(AttendanceRecord.check_in_time).label("latest_time"),
        )
        .join(SessionQr, AttendanceRecord.session_id == SessionQr.id)
        .where(SessionQr.instructor_id == instructor_id)
        .group_by(AttendanceRecord.student_id, AttendanceRecord.session_id)
        .subquery()
    )

    stmt = (
        select(latest_per_student_session.c.latest_time, Student.id, Student.name)
        .join(Student, latest_per_student_session.c.student_id == Student.id)
        .order_by(latest_per_student_session.c.latest_time.desc())
        .limit(12)
    )

    rows = db.execute(stmt).all()
    return [
        RecentScanRecordOut(
            studentName=name,
            studentId=student_id,
            timeScanned=_as_utc(check_in_time),
        )
        for check_in_time, student_id, name in rows
    ]


@app.get(
    "/instructors/{instructor_id}/sessions/{session_id}/report.pdf",
    tags=["instructor"],
    responses={404: {"model": ErrorResponse}},
)
def download_session_report_pdf(
    instructor_id: str,
    session_id: str,
    db: Session = Depends(get_db),
) -> Response:
    session: SessionQr | None = db.get(SessionQr, session_id)
    if not session or session.instructor_id != instructor_id:
        raise HTTPException(status_code=404, detail={"message": "Session not found."})

    instructor: Instructor | None = db.get(Instructor, instructor_id)
    if not instructor:
        raise HTTPException(status_code=404, detail={"message": "Instructor not found."})

    course: Course | None = db.get(Course, session.course_id)
    if not course:
        raise HTTPException(status_code=404, detail={"message": "Course not found."})

    latest_per_student = (
        select(
            AttendanceRecord.student_id.label("student_id"),
            func.max(AttendanceRecord.check_in_time).label("latest_time"),
        )
        .where(AttendanceRecord.session_id == session_id)
        .group_by(AttendanceRecord.student_id)
        .subquery()
    )

    scans_stmt = (
        select(Student.id, Student.name, latest_per_student.c.latest_time)
        .join(Student, latest_per_student.c.student_id == Student.id)
        .order_by(latest_per_student.c.latest_time.asc())
    )
    scan_rows = db.execute(scans_stmt).all()
    rows: list[tuple[str, str, datetime]] = [
        (student_id, student_name, _as_utc(check_in_time))
        for student_id, student_name, check_in_time in scan_rows
    ]

    present_count = len(rows)
    total_students_system = db.scalar(select(func.count()).select_from(Student)) or 0

    pdf_bytes = build_session_attendance_report_pdf(
        instructor_name=instructor.name,
        instructor_id=instructor.id,
        course_title=course.title,
        course_id=course.id,
        session_id=session.id,
        lecture_title=session.lecture_title,
        started_at_utc=_as_utc(session.created_at),
        expires_at_utc=_as_utc(session.expires_at),
        present_count=present_count,
        total_students_system=int(total_students_system),
        rows=rows,
    )

    filename = f"attendance-report-{session.id}.pdf"
    return Response(
        content=pdf_bytes,
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="{filename}"'},
    )


@app.post(
    "/instructors/{instructor_id}/sessions",
    response_model=InstructorSessionQrOut,
    responses={400: {"model": ErrorResponse}},
    tags=["instructor"],
)
def create_session(
    instructor_id: str,
    payload: CreateSessionIn,
    db: Session = Depends(get_db),
) -> InstructorSessionQrOut:
    instructor = db.get(Instructor, instructor_id)
    if not instructor:
        raise HTTPException(status_code=400, detail={"message": "Instructor not found."})

    course = db.get(Course, payload.courseId)
    if not course:
        raise HTTPException(status_code=400, detail={"message": "Course not found."})

    # Ensure the instructor owns/teaches the course.
    teaches = db.scalar(
        select(func.count())
        .select_from(InstructorCourse)
        .where(
            InstructorCourse.instructor_id == instructor_id,
            InstructorCourse.course_id == payload.courseId,
        )
    )
    if not teaches:
        raise HTTPException(status_code=400, detail={"message": "Course not found for this instructor."})

    now = datetime.now(timezone.utc)
    session_id = f"SES{int(now.timestamp() * 1000)}"
    token = secrets.token_hex(4)
    lecture_title = course.title
    lecture_id = f"LEC-{lecture_title.replace(' ', '-').upper()}"
    valid_for = timedelta(minutes=payload.validForMinutes or 5)
    expires_at = now + valid_for
    qr_payload = f"session={session_id};lecture={lecture_title};token={token}"

    session_row = SessionQr(
        id=session_id,
        instructor_id=instructor_id,
        course_id=course.id,
        lecture_id=lecture_id,
        lecture_title=lecture_title,
        token=token,
        payload=qr_payload,
        created_at=now,
        expires_at=expires_at,
    )

    db.add(session_row)
    try:
        db.flush()
    except IntegrityError:
        # Extremely unlikely collision. Retry once.
        session_row.id = f"SES{int(now.timestamp() * 1000)}{secrets.randbelow(9)}"
        session_row.payload = f"session={session_row.id};lecture={lecture_title};token={token}"
        db.flush()

    return InstructorSessionQrOut(
        sessionId=session_row.id,
        lectureTitle=session_row.lecture_title,
        payload=session_row.payload,
        expiresAt=_as_utc(session_row.expires_at),
    )