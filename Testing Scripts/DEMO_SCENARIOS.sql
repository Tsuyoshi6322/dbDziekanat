USE DB_Dziekanat;
GO

------------------------------------------------
--
--  DEMO SCENARIOS
--  Demonstrates triggers, procedures, and views
--  against the inserted demo dataset
--
------------------------------------------------

------------------------------------------------
--  Scenario 1 — Successful Enrollment
--  Adam Nowak (intStudentID = 1) is not yet
--  enrolled in Statistics / DS-1A (edition 5)
------------------------------------------------

EXEC dbo.spEnrollStudentToCourse
    @intStudentID       = 1,
    @intCourseEditionID = 5;

-- Expected: 'Enrollment successful.'

------------------------------------------------
--  Scenario 2 — Duplicate Enrollment Failure
--  Adam Nowak is already enrolled in
--  Database Systems / INF-1A (edition 1)
------------------------------------------------

EXEC dbo.spEnrollStudentToCourse
    @intStudentID       = 1,
    @intCourseEditionID = 1;

-- Expected: Msg — student is already enrolled in this course edition

------------------------------------------------
--  Scenario 3 — Room Conflict (trigger demo)
--  A101 is already booked Mon 08:00 (slot 1)
--  by class 1 (DB Lecture INF-1A)
--  Attempt to insert class 4 into the same slot
------------------------------------------------

INSERT INTO dbo.tblSchedule (intClassID, intRoomID, intTimeSlotID, intDayOfWeekID)
VALUES (4, 3, 1, 3);

-- Expected: trg_RoomConflict fires
-- Msg — room is already booked for this day and time slot

------------------------------------------------
--  Scenario 4 — Lecturer Conflict (trigger demo)
--  John Smith (intLecturerID = 1) teaches:
--    class 6  — Algo Lecture INF-1A  Mon 09:45 (slot 2)
--    class 12 — Networks Lect INF-1A Wed 09:45 (slot 2)
--  Attempt to schedule class 8 (Algo Lecture INF-1B)
--  into Mon 09:45 — same slot as class 6
------------------------------------------------

INSERT INTO dbo.tblSchedule (intClassID, intRoomID, intTimeSlotID, intDayOfWeekID)
VALUES (8, 5, 2, 1);

-- Expected: trg_LecturerScheduleConflict fires
-- Msg — lecturer already has a class at this day and time slot

------------------------------------------------
--  Scenario 5 — Group Conflict (trigger demo)
--  INF-1A already has class 2 (DB Lab) at Tue 08:00
--  Attempt to schedule class 3 (DB Project) at the same slot
------------------------------------------------

INSERT INTO dbo.tblSchedule (intClassID, intRoomID, intTimeSlotID, intDayOfWeekID)
VALUES (4, 2, 1, 2);

-- Expected: trg_GroupScheduleConflict fires
-- Msg — student group already has a class at this day and time slot

------------------------------------------------
--  Scenario 6 — Class Capacity (procedure demo)
--  DB Lab Group A (class 2) has intClassMaxStudents = 12
--  Currently 4 INF-1A students enrolled in edition 1
--  Enroll Natalia Szymańska (intStudentID = 8, DS-1A)
--  into edition 1 — should succeed (5 of 12)
------------------------------------------------

EXEC dbo.spEnrollStudentToCourse
    @intStudentID       = 8,
    @intCourseEditionID = 1;

-- Expected: 'Enrollment successful.'

------------------------------------------------
--  Scenario 7 — Student Transcript
--  Adam Nowak (intStudentID = 1)
--  Has grades in: DB Systems, Algorithms
--  Enrolled in:   Networks, OS (Sem 2, no grades yet)
------------------------------------------------

EXEC dbo.spGenerateTranscript
    @intStudentID = 1;

-- Expected: rows for DB Systems (3 components) and Algorithms (2 components)
-- with semester, ECTS, grade values and pass/fail status

------------------------------------------------
--  Scenario 8 — Room Utilization
--  LAB-201 and LAB-202 expected to show
--  highest utilization (labs run Tue/Wed/Thu)
--  A101, A102 moderate (lecture days Mon/Wed/Thu)
--  B201 unused — dcAvgCapacityUsedPct = NULL
------------------------------------------------

EXEC dbo.spGetRoomUtilization;

------------------------------------------------
--  Scenario 9 — Top Students (top 5)
--  Expected ranking:
--  Monika Jablonska	s10002	Computer Science	4.90	5
--  Marta Kowalczyk	    s10008	Data Science	    4.83	3
--  Robert Wisniewski	s10001	Computer Science	4.50	5
--  Piotr Wójcik	    s10007	Computer Science	4.20	5
--  Adam Nowak	        s10005	Computer Science	4.00	5
------------------------------------------------

EXEC dbo.spGetTopStudents
    @intTopN = 5;

------------------------------------------------
--  Scenario 10 — Failed Students
--  Expected results:
--  Agnieszka Lewandowska	s10010	Data Science	    DS-1A
--  Ewa Malinowska	        s10004	Computer Science	INF-1A
--  Katarzyna Wisniewska	s10006	Computer Science	INF-1B
------------------------------------------------

EXEC dbo.spGetFailedStudents;

------------------------------------------------
--  Scenario 11 — Lecturer Workload
--  nvcFullName	        intTotalClasses
--  Anna Kowalska	    2
--  John Smith	        3
--  Michael Brown	    2
--  Michal Wozniak	    2
--  Natalia Szymanska   2
--  Bartosz Krawczyk    1
--  Joanna Dabrowska    2
--  John Smith	        1
------------------------------------------------

EXEC dbo.spGetLecturerWorkload;

-- Filter to single lecturer:
EXEC dbo.spGetLecturerWorkload
    @intLecturerID = 1;     -- John Smith only

-- Filter to single semester:
EXEC dbo.spGetLecturerWorkload
    @intSemesterID = 1;     -- Semester 1 (2025/2026) only

------------------------------------------------
--  Scenario 12 — Student Debt
--  Krzysztof Nowicki (intStudentID = 3) paid 2500.00
--  Expected outstanding balance: 2500.00
------------------------------------------------

EXEC dbo.spCalculateStudentDebt
    @intStudentID    = 3,
    @dcExpectedTotal = 5000.00;

-- Also demonstrate fully paid student:
EXEC dbo.spCalculateStudentDebt
    @intStudentID    = 2,   -- Monika Jablonska, paid 5000.00
    @dcExpectedTotal = 5000.00;

-- And completely unpaid student:
EXEC dbo.spCalculateStudentDebt
    @intStudentID    = 4,   -- Ewa Malinowska, no payments
    @dcExpectedTotal = 5000.00;

------------------------------------------------
--  Scenario 13 — Find Available Rooms
--  Friday slot 1 (08:00) — only class 15 (OS Lab)
--  is scheduled on Friday, in LAB-201
--  All other rooms should be returned
------------------------------------------------

EXEC dbo.spFindAvailableRooms
    @intDayOfWeekID = 5,    -- Friday
    @intTimeSlotID  = 1,    -- 08:00
    @intMinCapacity = 0;

-- Expected: A101 (30), A102 (30), LAB-202 (15), B201 (25)
-- LAB-201 occupied by class 15

-- With capacity filter:
EXEC dbo.spFindAvailableRooms
    @intDayOfWeekID = 5,
    @intTimeSlotID  = 1,
    @intMinCapacity = 25;

-- Expected: A101 (30), A102 (30), B201 (25) only

------------------------------------------------
--  VIEW QUERIES
--  Run individually to verify each view
------------------------------------------------

-- Student views
SELECT * FROM dbo.vwStudentCurrentCourses       ORDER BY nvcFullName, nvcCourseName;
SELECT * FROM dbo.vwStudentGrades               ORDER BY nvcFullName, intYearStart, intSemesterNumber;
SELECT * FROM dbo.vwStudentAverageGrade         ORDER BY dcAverageGrade DESC;
SELECT * FROM dbo.vwStudentsAtRisk;
SELECT * FROM dbo.vwStudentSchedule             ORDER BY intGroupID, nvcDayName, tStartTime;
SELECT * FROM dbo.vwStudentsWithoutEnrollment;

-- Lecturer views
SELECT * FROM dbo.vwLecturerSchedule            ORDER BY nvcFullName, nvcDayName, tStartTime;
SELECT * FROM dbo.vwLecturerWorkload            ORDER BY intTotalClasses DESC;
SELECT * FROM dbo.vwLecturerCourseAssignments   ORDER BY nvcFullName, nvcCourseName;

-- Course & academic views
SELECT * FROM dbo.vwCourseEditions              ORDER BY nvcCourseName, intSemesterNumber;
SELECT * FROM dbo.vwCourseCompletionRates       ORDER BY dcPassRatePct ASC;
SELECT * FROM dbo.vwCourseGradeDistribution     ORDER BY dcAverageGrade DESC;
SELECT * FROM dbo.vwECTSSummary                 ORDER BY intTotalECTS DESC;

-- Scheduling & resource views
SELECT * FROM dbo.vwRoomSchedule                ORDER BY nvcRoomName, nvcDayName, tStartTime;
SELECT * FROM dbo.vwRoomUtilization             ORDER BY dcAvgCapacityUsedPct DESC;
SELECT * FROM dbo.vwAvailableRooms              ORDER BY intDayOfWeekID, tStartTime, nvcRoomName;
SELECT * FROM dbo.vwScheduleConflicts;          -- expected: 0 rows with clean dataset
SELECT * FROM dbo.vwClassCapacity               ORDER BY intRemainingSeats ASC;

-- Financial views
SELECT * FROM dbo.vwStudentPayments             ORDER BY nvcFullName, dPaymentDate;
SELECT * FROM dbo.vwOutstandingPayments         ORDER BY nvcFullName;

-- Administrative views
SELECT * FROM dbo.vwActiveStudents              ORDER BY nvcFieldOfStudyName, nvcGroupName, nvcFullName;
SELECT * FROM dbo.vwAcademicStructure           ORDER BY nvcFacultyName, nvcFieldOfStudyName;
SELECT * FROM dbo.vwCourseCatalog               ORDER BY nvcCourseName, intYearStart;

-- Equipment & infrastructure views
SELECT * FROM dbo.vwComputerInventory           ORDER BY nvcRoomName, nvcComputerHostname;
SELECT * FROM dbo.vwRoomEquipment               ORDER BY nvcRoomName, nvcEquipmentType;
SELECT * FROM dbo.vwComputerComponents          ORDER BY nvcComputerHostname, nvcComponentType;