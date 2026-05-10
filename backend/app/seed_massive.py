import random
import uuid
from datetime import datetime, timezone

from app.db import SessionLocal
from app import models

# --- DATA BANKS FOR RANDOM GENERATION ---
FIRST_NAMES_M = ["Ahmed", "Mohamed", "Mahmoud", "Youssef", "Omar", "Ali", "Hassan", "Kareem", "Tarek", "Amr", "Moustafa", "Ziad"]
FIRST_NAMES_F = ["Nour", "Assmaa", "Salma", "Maha", "Laila", "Habiba", "Nada", "Yasmin", "Hana", "Farah", "Mariam", "Sara"]
LAST_NAMES = ["Ali", "Hassan", "Ibrahim", "Tawfiq", "Fawzi", "Mahmoud", "Saeed", "Gaber", "Farouk", "El-Sayed", "Ramadan", "Omar"]
DEPARTMENTS = ["Computer Science", "Information Systems", "Software Engineering", "Artificial Intelligence"]
COURSE_PREFIXES = ["CS", "SE", "IS", "AI", "MATH", "DB"]

def generate_massive_data():
    db = SessionLocal()
    try:
        print("🧹 Cleaning old data (respecting Foreign Keys)...")
        db.query(models.AttendanceRecord).delete()
        db.query(models.SessionQr).delete()
        db.query(models.InstructorCourse).delete()
        db.query(models.Course).delete()
        db.query(models.Instructor).delete()
        db.query(models.Student).delete()
        db.commit()

        print("📚 Generating 30 Courses...")
        courses = []
        for prefix in COURSE_PREFIXES:
            for i in range(1, 6):
                course_id = f"COURSE-{prefix}{i}00"
                course = models.Course(
                    id=course_id,
                    title=f"{prefix} Principles Level {i}"
                )
                courses.append(course)
        db.add_all(courses)
        db.commit()

        print("👨‍🏫 Generating 15 Instructors & Assigning Courses...")
        instructors = []
        for i in range(1, 16):
            is_male = random.choice([True, False])
            first_name = random.choice(FIRST_NAMES_M) if is_male else random.choice(FIRST_NAMES_F)
            last_name = random.choice(LAST_NAMES)
            
            instructor = models.Instructor(
                id=f"INS{i:03d}",
                name=f"Dr. {first_name} {last_name}",
                email=f"{first_name.lower()}.{last_name.lower()}@university.edu",
                password_hash="123456"  # <--- Plain text password
            )
            instructors.append(instructor)
        db.add_all(instructors)
        db.commit()

        instructor_courses = []
        all_course_ids = [c.id for c in courses]
        for inst in instructors:
            assigned = random.sample(all_course_ids, 2)
            for c_id in assigned:
                instructor_courses.append(models.InstructorCourse(
                    instructor_id=inst.id,
                    course_id=c_id
                ))
        db.add_all(instructor_courses)
        db.commit()

        print("🎓 Generating 300 Students...")
        students = []
        students.append(models.Student(
            id="2024001",
            name="Amr Ramadan",
            email="amr.ramadan@university.edu",
            department="Computer Science",
            level=4,
            password_hash="123456" # <--- Plain text password
        ))

        for i in range(1, 300):
            is_male = random.choice([True, False])
            first_name = random.choice(FIRST_NAMES_M) if is_male else random.choice(FIRST_NAMES_F)
            last_name = random.choice(LAST_NAMES)
            
            student = models.Student(
                id=f"STU{i + 1000}",
                name=f"{first_name} {last_name}",
                email=f"stu{i+1000}@university.edu",
                department=random.choice(DEPARTMENTS),
                level=random.randint(1, 4),
                password_hash="123456" # <--- Plain text password
            )
            students.append(student)
        db.add_all(students)
        db.commit()

        print("✅ Massive database successfully seeded with plain-text passwords!")

    except Exception as e:
        print(f"❌ Error seeding database: {e}")
        db.rollback()
    finally:
        db.close()

if __name__ == "__main__":
    generate_massive_data()