# DB_Dziekanat — Academic Information System

A fully relational academic database built in **T-SQL (SQL Server)**, implementing
a complete university information system with scheduling, enrollment, grading,
payments, and equipment management.

---

## Table of Contents

- [Overview](#overview)
- [Database Setup](#database-setup)
- [Schema](#schema)
  - [Academic Structure](#academic-structure)
  - [People](#people)
  - [Rooms & Equipment](#rooms--equipment)
  - [Courses & Scheduling](#courses--scheduling)
  - [Enrollment & Grades](#enrollment--grades)
  - [Payments](#payments)
- [Triggers](#triggers)
- [Views](#views)
- [Stored Procedures](#stored-procedures)
- [Demo Data](#demo-data)
- [Demo Scenarios](#demo-scenarios)
- [File Structure](#file-structure)
- [Requirements](#requirements)

---

## Overview

DB_Dziekanat models the core operations of a Polish academic institution:

- Faculty and field-of-study hierarchy
- Student and lecturer management
- Course editions per semester and group
- Weekly class scheduling with full conflict detection
- Grade components and transcript generation
- Payment tracking and debt calculation
- Computer lab inventory with hardware configuration

The system enforces business rules at the database layer using
**triggers**, **constraints**, and **stored procedures**,
making it robust against invalid states regardless of the calling application.

---

## Database Setup

Run the following scripts stored in `SQLScripts/DATABASE.sql` **in order**
Then execute the scripts in the order listed in [File Structure](#file-structure).

---

## Schema

### Academic Structure

| Table | Description |
|---|---|
| `tblFaculty` | University faculties (e.g. Faculty of Computer Science) |
| `tblFieldOfStudy` | Fields of study belonging to a faculty |
| `tblSpecialization` | Specializations within a field of study |
| `tblGroup` | Student groups within a field of study |
| `tblAcademicYear` | Academic years (e.g. 2025/2026) |
| `tblSemester` | Semesters within an academic year (1 or 2) |

**Key constraints:**
- `tblAcademicYear` enforces `intYearEnd = intYearStart + 1`
- `tblSemester` enforces `intSemesterNumber IN (1, 2)` and `dStartDate < dEndDate`
- Semester date overlaps are prevented by `trg_SemesterDateOverlap`

---

### People

| Table | Description |
|---|---|
| `tblPerson` | Base person record (name, email, phone, active status) |
| `tblPersonStudent` | Student extension — index number, field of study, group |
| `tblPersonLecturer` | Lecturer extension — academic title, faculty |

**Design pattern:**  
`tblPersonStudent` and `tblPersonLecturer` extend `tblPerson` via a 1-to-1
foreign key, following a **table-per-type inheritance** pattern.
Deleting a person cascades to both subtypes.

---

### Rooms & Equipment

| Table | Description |
|---|---|
| `tblRoom` | Physical rooms with capacity |
| `tblEquipment` | Equipment inventory (projectors, printers, computers) |
| `tblRoomEquipment` | Many-to-many: equipment assigned to rooms |
| `tblComputerModel` | Computer model definitions |
| `tblComputer` | Individual computer instances (extends `tblEquipment`) |
| `tblComponent` | Hardware components (CPU, RAM, Storage, GPU) |
| `tblModelComponentDefault` | Default hardware configuration per model |
| `tblComputerComponentOverride` | Per-instance hardware overrides |

**Design pattern:**  
`tblComputer` shares its primary key with `tblEquipment` (table-per-type
inheritance). Hardware configuration is resolved by merging model defaults
with per-instance overrides — visible in `vwComputerComponents`.

**Equipment statuses:** `Active` | `Inactive` | `Broken` | `Maintenance`

---

### Courses & Scheduling

| Table | Description |
|---|---|
| `tblCourse` | Course catalogue with ECTS value |
| `tblCourseType` | Class types: Lecture / Laboratory / Project |
| `tblCourseEdition` | A course offered to a specific group in a specific semester |
| `tblClass` | A class within a course edition (one per type) |
| `tblClassLecturer` | Lecturers assigned to classes |
| `tblTimeSlot` | Time blocks (e.g. 08:00–09:30) |
| `tblDayOfWeek` | Days 1 (Monday) through 7 (Sunday) |
| `tblSchedule` | Weekly schedule entry: class + room + day + time slot |

**Conflict prevention (triggers):**

| Trigger | Prevents |
|---|---|
| `trg_RoomConflict` | Two classes in the same room at the same day/slot |
| `trg_LecturerScheduleConflict` | A lecturer teaching two classes simultaneously |
| `trg_GroupScheduleConflict` | A student group having two classes at the same time |
| `trg_TimeSlotOverlap` | Overlapping time slot definitions |

---

### Enrollment & Grades

| Table | Description |
|---|---|
| `tblStudentEnrollment` | Student enrolled in a course edition |
| `tblGradeType` | Grade component types (Midterm Exam, Final Exam, Lab Report…) |
| `tblCourseEditionGradeComponent` | Grade components defined per course edition |
| `tblGrade` | Individual grade assigned to an enrollment + component |
| `tblEnrollmentResult` | Auto-calculated pass/fail result per enrollment |

**Valid grade values:** `2.0` `3.0` `3.5` `4.0` `4.5` `5.0`

**Automatic behaviour:**
- `trg_FinalCourseStatus` recalculates `tblEnrollmentResult` after every
  grade insert or update using a `MERGE` statement.
- `trg_MaxStudentsReached` blocks enrollment into full classes.
- `trg_DuplicatePassedCourse` blocks re-enrollment into an already-passed course.

---

### Payments

| Table | Description |
|---|---|
| `tblPayment` | Student payment records |
| `tblPaymentAuditLog` | Audit log populated by `trg_PaymentAudit` |

Every insert, update, and delete on `tblPayment` is automatically
logged to `tblPaymentAuditLog` with the action type and timestamp.

---

## Triggers

| Trigger | Table | Event | Purpose |
|---|---|---|---|
| `trg_RoomConflict` | `tblSchedule` | INSERT, UPDATE | Prevent room double-booking |
| `trg_LecturerScheduleConflict` | `tblSchedule` | INSERT, UPDATE | Prevent lecturer double-booking |
| `trg_GroupScheduleConflict` | `tblSchedule` | INSERT, UPDATE | Prevent group schedule overlap |
| `trg_MaxStudentsReached` | `tblStudentEnrollment` | INSERT | Enforce class capacity |
| `trg_DuplicatePassedCourse` | `tblStudentEnrollment` | INSERT | Block re-enrollment into passed course |
| `trg_GradeExceedsComponentMaximum` | `tblGrade` | INSERT, UPDATE | Prevent grade above component max |
| `trg_FinalCourseStatus` | `tblGrade` | INSERT, UPDATE | Auto-calculate pass/fail result |
| `trg_PaymentAudit` | `tblPayment` | INSERT, UPDATE, DELETE | Full payment audit logging |
| `trg_SemesterDateOverlap` | `tblSemester` | INSERT, UPDATE | Prevent overlapping semesters |
| `trg_TimeSlotOverlap` | `tblTimeSlot` | INSERT, UPDATE | Prevent overlapping time slots |
| `trg_GenerateStudentEmail` | `tblPersonStudent` | INSERT | Auto-generate institutional email |
| `trg_StudentStatusCleanup` | `tblPerson` | UPDATE | Remove schedule on student deactivation |
| `trg_ComputerRequiresComponents` | `tblComputer` | INSERT | Enforce minimum hardware (CPU+RAM+Storage) |

---

## Views

### Student Views

| View | Description |
|---|---|
| `vwStudentCurrentCourses` | All enrolled courses per student with lecturers |
| `vwStudentGrades` | All grades with course and semester context |
| `vwStudentAverageGrade` | Average grade per student across all components |
| `vwStudentsAtRisk` | Students with failing grades or no payment on record |
| `vwStudentSchedule` | Full weekly timetable per student group |
| `vwStudentsWithoutEnrollment` | Active students not enrolled in any course |

### Lecturer Views

| View | Description |
|---|---|
| `vwLecturerSchedule` | Weekly teaching schedule per lecturer |
| `vwLecturerWorkload` | Classes, courses, and groups per lecturer per semester |
| `vwLecturerCourseAssignments` | All class assignments per lecturer |

### Course & Academic Views

| View | Description |
|---|---|
| `vwCourseEditions` | Course editions with classes and lecturers |
| `vwCourseCompletionRates` | Pass/fail counts and pass rate % per edition |
| `vwCourseGradeDistribution` | Average, min, max grades and fail count per edition |
| `vwECTSSummary` | Accumulated ECTS per student based on passed courses |

### Scheduling & Resource Views

| View | Description |
|---|---|
| `vwRoomSchedule` | Full weekly timetable per room |
| `vwRoomUtilization` | Scheduled slot count and average capacity fill % |
| `vwAvailableRooms` | All room/day/slot combinations with no class scheduled |
| `vwScheduleConflicts` | Diagnostic view — detects room, lecturer, and group conflicts |
| `vwClassCapacity` | Max capacity vs current enrollment vs remaining seats |

### Financial Views

| View | Description |
|---|---|
| `vwStudentPayments` | All payments with running total per student |
| `vwOutstandingPayments` | Active students with zero payments recorded |

### Administrative Views

| View | Description |
|---|---|
| `vwActiveStudents` | All active students with group and faculty |
| `vwAcademicStructure` | Faculty → Field → Specialization → Group hierarchy |
| `vwCourseCatalog` | All courses with ECTS, semesters, and class types |

### Equipment Views

| View | Description |
|---|---|
| `vwComputerInventory` | Computers with room, hostname, model, and status |
| `vwRoomEquipment` | All equipment assigned to each room |
| `vwComputerComponents` | Effective hardware config (defaults + overrides) |

---

## Stored Procedures

### Enrollment

| Procedure | Description |
|---|---|
| `spEnrollStudentToCourse` | Enroll student with duplicate and capacity checks |
| `spRemoveStudentEnrollment` | Remove enrollment, optionally force if grades exist |
| `spTransferStudentGroup` | Move student to a new group and re-enroll accordingly |

### Grade Management

| Procedure | Description |
|---|---|
| `spAssignGrade` | Assign a grade with full validation |
| `spUpdateGrade` | Update an existing grade with validation |
| `spCalculateStudentAverage` | Return average, min, and max grade for a student |
| `spGenerateTranscript` | Full transcript: courses, grades, ECTS, pass/fail |

### Scheduling

| Procedure | Description |
|---|---|
| `spAssignClassRoom` | Schedule a class with all three conflict checks |
| `spGenerateGroupSchedule` | Weekly timetable for a student group |
| `spGenerateLecturerSchedule` | Weekly timetable for a lecturer |
| `spFindAvailableRooms` | Available rooms for a given day, slot, and min capacity |

### Academic Structure

| Procedure | Description |
|---|---|
| `spCreateCourseEdition` | Create a course edition with duplicate prevention |
| `spAssignLecturerToClass` | Assign lecturer with schedule conflict check |
| `spCreateClass` | Create a class with type and capacity validation |

### Financial

| Procedure | Description |
|---|---|
| `spRegisterPayment` | Register a validated student payment |
| `spCalculateStudentDebt` | Total paid, expected amount, and outstanding balance |

### Reporting

| Procedure | Description |
|---|---|
| `spGetTopStudents` | Top N students by average grade |
| `spGetFailedStudents` | Students with at least one failing grade |
| `spGetRoomUtilization` | Room utilization statistics |
| `spGetLecturerWorkload` | Workload summary per lecturer and semester |

### Equipment

| Procedure | Description |
|---|---|
| `spAssignEquipmentToRoom` | Assign equipment to a room without duplicates |
| `spCreateComputer` | Create equipment + computer + optional component overrides |
| `spAddComputerComponent` | Upsert a component override for a computer |

### Administrative

| Procedure | Description |
|---|---|
| `spDeactivateStudent` | Set student inactive, optionally remove grade-free enrollments |
| `spArchiveSemester` | Validate semester has ended and return archival summary |

### Maintenance

| Procedure | Description |
|---|---|
| `spRebuildIndexes` | Rebuild all fragmented indexes above a configurable threshold |
| `spGenerateAuditReport` | Payment audit report for a given date range |

---

## Demo Data

The demo dataset is designed to exercise every view, trigger, and procedure
with realistic, interconnected records:

| Category | Count |
|---|---|
| Faculties | 2 |
| Fields of study | 3 |
| Specializations | 4 |
| Groups | 3 (INF-1A, INF-1B, DS-1A) |
| Academic years | 2 |
| Semesters | 3 |
| Courses | 5 |
| Lecturers | 7 |
| Students | 11 (including 1 inactive) |
| Rooms | 5 |
| Equipment items | 12 |
| Computers | 8 |
| Course editions | 7 |
| Classes | 15 |
| Schedule entries | 15 |
| Enrollments | 30 |
| Grades | 46 |
| Payments | 7 (mixed: full / partial / none) |

**Student grade profiles** are intentionally varied:

| Student | Profile |
|---|---|
| Katarzyna Wiśniewska | Excellent — all 5.0 |
| Adam Nowak | Strong — avg ~4.5 |
| Łukasz Kamiński, Tomasz Zieliński | Good — avg ~4.0 |
| Piotr Wójcik, Michał Woźniak | Average — avg ~3.3 |
| Marta Kowalczyk, Agnieszka Lewandowska, Joanna Dąbrowska | Failing — at least one grade of 2.0 |

---

## Demo Scenarios

Thirteen scenarios are included to demonstrate the system live:

| # | Scenario | Mechanism |
|---|---|---|
| 1 | Successful enrollment | `spEnrollStudentToCourse` |
| 2 | Duplicate enrollment blocked | `spEnrollStudentToCourse` validation |
| 3 | Room conflict blocked | `trg_RoomConflict` |
| 4 | Lecturer conflict blocked | `trg_LecturerScheduleConflict` |
| 5 | Group conflict blocked | `trg_GroupScheduleConflict` |
| 6 | Enrollment within capacity | `spEnrollStudentToCourse` + capacity check |
| 7 | Student transcript | `spGenerateTranscript` |
| 8 | Room utilization report | `spGetRoomUtilization` |
| 9 | Top 5 students by average | `spGetTopStudents` |
| 10 | Students with failing grades | `spGetFailedStudents` |
| 11 | Lecturer workload (all / filtered) | `spGetLecturerWorkload` |
| 12 | Student debt calculation | `spCalculateStudentDebt` |
| 13 | Available rooms on Friday 08:00 | `spFindAvailableRooms` |

---

## File Structure
```
DB_Dziekanat/
│
├── SQL Scripts/DATABASE.sql			-- CREATE DATABASE + configuration
├── SQL Scripts/TABLES.sql				-- All table and index definitions
├── SQL Scripts/TRIGGERS.sql            -- All triggers + tblEnrollmentResult + tblPaymentAuditLog
├── SQL Scripts/VIEWS.sql               -- All views
├── SQL Scripts/PROCEDURES.sql			-- All stored procedures
├── Testing Scripts/DEMO_DATA.sql       -- Demo INSERT statements
└── Testing Scripts/DEMO_SCENARIOS.sql  -- Demo EXEC + SELECT statements
```
> Scripts must be executed in the order listed above.
> `03_triggers.sql` creates `tblEnrollmentResult` and `tblPaymentAuditLog`
> before defining the triggers that depend on them.

---

## Requirements

- **SQL Server 2016** or later
  *(required for `READ_COMMITTED_SNAPSHOT`, `DATETIME2`, window functions)*
- **SQL Server Management Studio (SSMS)** or Azure Data Studio
- Minimum **100 MB** free disk space for database files
- `sysadmin` or `dbcreator` role to run `DATABASE.sql`

---

## Author

Academic database project — T-SQL implementation.  
All business logic is enforced at the database layer for portability
across any application front-end.
