from __future__ import annotations

from datetime import datetime

from pydantic import BaseModel, Field


class ErrorResponse(BaseModel):
    message: str


class StudentOut(BaseModel):
    id: str
    name: str
    email: str
    department: str
    level: int


class InstructorProfileOut(BaseModel):
    id: str
    name: str
    email: str


class InstructorCourseOut(BaseModel):
    id: str
    title: str


class DashboardStatsOut(BaseModel):
    totalStudents: int
    presentToday: int
    activeSessions: int


class RecentScanRecordOut(BaseModel):
    studentName: str
    studentId: str
    timeScanned: datetime


class InstructorSessionQrOut(BaseModel):
    sessionId: str
    lectureTitle: str
    payload: str
    expiresAt: datetime


class QRCodeOut(BaseModel):
    id: str
    lectureId: str
    lectureTitle: str
    createdAt: datetime
    expiresAt: datetime
    payload: str
    createdByInstructorId: str


class AttendanceRecordOut(BaseModel):
    id: str
    studentId: str
    lectureId: str
    lectureTitle: str
    checkInTime: datetime
    status: str
    qrCodeId: str | None = None


class StudentLoginIn(BaseModel):
    studentId: str = Field(min_length=1)
    password: str = Field(min_length=1)


class InstructorLoginIn(BaseModel):
    instructorId: str = Field(min_length=1)
    password: str = Field(min_length=1)


class AttendanceScanIn(BaseModel):
    studentId: str = Field(min_length=1)
    qrData: str = Field(min_length=1)


class QrValidateIn(BaseModel):
    payload: str = Field(min_length=1)


class CreateSessionIn(BaseModel):
    courseId: str = Field(min_length=1)
    validForMinutes: int | None = Field(default=5, ge=1, le=180)


# ------------------------------
# Admin bootstrap (MVP)
# ------------------------------


class AdminCreateStudentIn(BaseModel):
    id: str = Field(min_length=1, max_length=32)
    name: str = Field(min_length=1, max_length=200)
    email: str = Field(min_length=1, max_length=200)
    department: str = Field(min_length=1, max_length=120)
    level: int = Field(ge=1, le=10)
    password: str = Field(min_length=1, max_length=200)


class AdminCreateInstructorIn(BaseModel):
    id: str = Field(min_length=1, max_length=32)
    name: str = Field(min_length=1, max_length=200)
    email: str = Field(min_length=1, max_length=200)
    password: str = Field(min_length=1, max_length=200)


class AdminCreateCourseIn(BaseModel):
    id: str = Field(min_length=1, max_length=64)
    title: str = Field(min_length=1, max_length=200)


class AdminAssignInstructorCourseIn(BaseModel):
    instructorId: str = Field(min_length=1, max_length=32)
    courseId: str = Field(min_length=1, max_length=64)
