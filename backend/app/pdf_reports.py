from __future__ import annotations

import io
from datetime import datetime

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle


def _fmt_dt(dt: datetime) -> str:
    # Keep it explicit; timestamps are produced in UTC in the API.
    return dt.isoformat()


def build_session_attendance_report_pdf(*,
    instructor_name: str,
    instructor_id: str,
    course_title: str,
    course_id: str,
    session_id: str,
    lecture_title: str,
    started_at_utc: datetime,
    expires_at_utc: datetime,
    present_count: int,
    total_students_system: int,
    rows: list[tuple[str, str, datetime]],
) -> bytes:
    """Generate a simple, readable PDF attendance report.

    rows: list of (student_id, student_name, check_in_time_utc)
    """

    buffer = io.BytesIO()
    doc = SimpleDocTemplate(
        buffer,
        pagesize=A4,
        leftMargin=36,
        rightMargin=36,
        topMargin=36,
        bottomMargin=36,
        title=f"Attendance Report {session_id}",
    )

    styles = getSampleStyleSheet()
    story = []

    story.append(Paragraph("Attendance Session Report", styles["Title"]))
    story.append(Spacer(1, 10))

    meta = [
        ["Instructor", f"{instructor_name} ({instructor_id})"],
        ["Course", f"{course_title} ({course_id})"],
        ["Session ID", session_id],
        ["Lecture", lecture_title],
        ["Session Start (UTC)", _fmt_dt(started_at_utc)],
        ["Session Expiry (UTC)", _fmt_dt(expires_at_utc)],
        ["Present (This Session)", str(present_count)],
        ["Total Students (System)", str(total_students_system)],
    ]

    meta_table = Table(meta, colWidths=[170, 340])
    meta_table.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (0, -1), colors.whitesmoke),
                ("TEXTCOLOR", (0, 0), (-1, -1), colors.black),
                ("FONTNAME", (0, 0), (-1, -1), "Helvetica"),
                ("FONTSIZE", (0, 0), (-1, -1), 10),
                ("INNERGRID", (0, 0), (-1, -1), 0.25, colors.lightgrey),
                ("BOX", (0, 0), (-1, -1), 0.25, colors.lightgrey),
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("PADDING", (0, 0), (-1, -1), 6),
            ]
        )
    )

    story.append(meta_table)
    story.append(Spacer(1, 14))

    story.append(Paragraph("Students", styles["Heading2"]))
    story.append(Spacer(1, 6))

    table_data: list[list[str]] = [["#", "Student ID", "Student Name", "Check-in Time (UTC)"]]
    for idx, (student_id, student_name, check_in_time) in enumerate(rows, start=1):
        table_data.append([str(idx), student_id, student_name, _fmt_dt(check_in_time)])

    students_table = Table(table_data, colWidths=[28, 90, 200, 192], repeatRows=1)
    students_table.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (-1, 0), colors.lightgrey),
                ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                ("FONTNAME", (0, 1), (-1, -1), "Helvetica"),
                ("FONTSIZE", (0, 0), (-1, -1), 9),
                ("GRID", (0, 0), (-1, -1), 0.25, colors.lightgrey),
                ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
                ("PADDING", (0, 0), (-1, -1), 5),
            ]
        )
    )

    story.append(students_table)
    doc.build(story)

    pdf_bytes = buffer.getvalue()
    buffer.close()
    return pdf_bytes
