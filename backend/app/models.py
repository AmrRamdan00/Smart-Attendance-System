from __future__ import annotations

import uuid
from datetime import datetime, timezone

from sqlalchemy import DateTime, ForeignKey, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .db import Base


def _uuid() -> str:
    return str(uuid.uuid4())


class Student(Base):
    __tablename__ = "students"

    id: Mapped[str] = mapped_column(String(32), primary_key=True)
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    email: Mapped[str] = mapped_column(String(200), nullable=False)
    department: Mapped[str] = mapped_column(String(120), nullable=False)
    level: Mapped[int] = mapped_column(nullable=False)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
    )

    attendance_records: Mapped[list[AttendanceRecord]] = relationship(
        back_populates="student",
        cascade="all, delete-orphan",
    )


class Instructor(Base):
    __tablename__ = "instructors"

    id: Mapped[str] = mapped_column(String(32), primary_key=True)
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    email: Mapped[str] = mapped_column(String(200), nullable=False)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
    )

    courses: Mapped[list[InstructorCourse]] = relationship(
        back_populates="instructor",
        cascade="all, delete-orphan",
    )
    sessions: Mapped[list[SessionQr]] = relationship(
        back_populates="instructor",
        cascade="all, delete-orphan",
    )


class Course(Base):
    __tablename__ = "courses"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    title: Mapped[str] = mapped_column(String(200), nullable=False)

    instructors: Mapped[list[InstructorCourse]] = relationship(
        back_populates="course",
        cascade="all, delete-orphan",
    )


class InstructorCourse(Base):
    __tablename__ = "instructor_courses"

    instructor_id: Mapped[str] = mapped_column(
        String(32),
        ForeignKey("instructors.id", ondelete="CASCADE"),
        primary_key=True,
    )
    course_id: Mapped[str] = mapped_column(
        String(64),
        ForeignKey("courses.id", ondelete="CASCADE"),
        primary_key=True,
    )

    instructor: Mapped[Instructor] = relationship(back_populates="courses")
    course: Mapped[Course] = relationship(back_populates="instructors")


class SessionQr(Base):
    __tablename__ = "sessions"

    # This matches frontend expectation: sessionId looks like SES...
    id: Mapped[str] = mapped_column(String(64), primary_key=True)

    instructor_id: Mapped[str] = mapped_column(
        String(32),
        ForeignKey("instructors.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    course_id: Mapped[str] = mapped_column(
        String(64),
        ForeignKey("courses.id", ondelete="RESTRICT"),
        index=True,
        nullable=False,
    )

    lecture_id: Mapped[str] = mapped_column(String(80), nullable=False)
    lecture_title: Mapped[str] = mapped_column(String(200), nullable=False)

    token: Mapped[str] = mapped_column(String(64), nullable=False)
    payload: Mapped[str] = mapped_column(String(500), nullable=False, unique=True)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
    )
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)

    instructor: Mapped[Instructor] = relationship(back_populates="sessions")
    course: Mapped[Course] = relationship()

    attendance_records: Mapped[list[AttendanceRecord]] = relationship(
        back_populates="session",
        cascade="all, delete-orphan",
    )


class AttendanceRecord(Base):
    __tablename__ = "attendance_records"
    __table_args__ = (
        UniqueConstraint("student_id", "session_id", name="uq_attendance_student_session"),
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=_uuid)

    student_id: Mapped[str] = mapped_column(
        String(32),
        ForeignKey("students.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    session_id: Mapped[str] = mapped_column(
        String(64),
        ForeignKey("sessions.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )

    check_in_time: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
    )
    status: Mapped[str] = mapped_column(String(32), default="present")

    student: Mapped[Student] = relationship(back_populates="attendance_records")
    session: Mapped[SessionQr] = relationship(back_populates="attendance_records")
