USE DB_Dziekanat;
GO

------------------------------------------------
--  DEMO DATA — Academic Database
--  Insertion order follows FK dependencies
------------------------------------------------

------------------------------------------------
--  1. Faculties
------------------------------------------------

INSERT INTO dbo.tblFaculty (nvcFacultyName) VALUES
    ('Faculty of Computer Science'),
    ('Faculty of Economics');

------------------------------------------------
--  2. Fields of Study
------------------------------------------------

INSERT INTO dbo.tblFieldOfStudy (intFacultyID, nvcFieldOfStudyName) VALUES
    (1, 'Computer Science'),
    (1, 'Data Science'),
    (2, 'Economics');

------------------------------------------------
--  3. Specializations
------------------------------------------------

INSERT INTO dbo.tblSpecialization (intFieldOfStudyID, nvcSpecializationName) VALUES
    (1, 'Software Engineering'),
    (1, 'Artificial Intelligence'),
    (2, 'Machine Learning'),
    (3, 'Business Analytics');

------------------------------------------------
--  4. Groups
------------------------------------------------

INSERT INTO dbo.tblGroup (intFieldOfStudyID, nvcGroupName) VALUES
    (1, 'INF-1A'),
    (1, 'INF-1B'),
    (2, 'DS-1A');

------------------------------------------------
--  5. Academic Years
------------------------------------------------

INSERT INTO dbo.tblAcademicYear (intYearStart, intYearEnd) VALUES
    (2025, 2026),
    (2026, 2027);

------------------------------------------------
--  6. Semesters
------------------------------------------------

INSERT INTO dbo.tblSemester (intAcademicYearID, intSemesterNumber, dStartDate, dEndDate) VALUES
    (1, 1, '2025-10-01', '2026-01-31'),
    (1, 2, '2026-02-01', '2026-06-30'),
    (2, 1, '2026-10-01', '2027-01-31');

------------------------------------------------
--  7. Course Types
------------------------------------------------

INSERT INTO dbo.tblCourseType (nvcCourseTypeName) VALUES
    ('Lecture'),
    ('Laboratory'),
    ('Project');

------------------------------------------------
--  8. Grade Types
------------------------------------------------

INSERT INTO dbo.tblGradeType (nvcGradeName) VALUES
    ('Midterm Exam'),
    ('Final Exam'),
    ('Lab Report'),
    ('Project Submission');

------------------------------------------------
--  9. Days of Week
------------------------------------------------

INSERT INTO dbo.tblDayOfWeek (intDayOfWeekID, nvcDayName) VALUES
    (1, 'Monday'),
    (2, 'Tuesday'),
    (3, 'Wednesday'),
    (4, 'Thursday'),
    (5, 'Friday');

------------------------------------------------
--  10. Time Slots
------------------------------------------------

INSERT INTO dbo.tblTimeSlot (tStartTime, tEndTime) VALUES
    ('08:00', '09:30'),
    ('09:45', '11:15'),
    ('11:30', '13:00'),
    ('13:15', '14:45'),
    ('15:00', '16:30');

------------------------------------------------
--  11. Rooms
------------------------------------------------

INSERT INTO dbo.tblRoom (nvcRoomName, intCapacity) VALUES
    ('A101',    30),
    ('A102',    30),
    ('LAB-201', 20),
    ('LAB-202', 15),
    ('B201',    25);

------------------------------------------------
--  12. Courses
------------------------------------------------

INSERT INTO dbo.tblCourse (nvcCourseName, intECTS) VALUES
    ('Database Systems',    6),
    ('Algorithms',          5),
    ('Computer Networks',   5),
    ('Statistics',          4),
    ('Operating Systems',   5);

------------------------------------------------
--  13. Equipment
------------------------------------------------

INSERT INTO dbo.tblEquipment (nvcEquipmentName, nvcEquipmentType, nvcEquipmentStatus, dEquipmentPurchaseDate) VALUES
    ('Epson EB-X51 Projector',  'Projector',    'Active',       '2023-09-01'),
    ('Epson EB-W52 Projector',  'Projector',    'Active',       '2023-09-01'),
    ('Cisco SG110 Switch',      'Network',      'Active',       '2022-06-15'),
    ('HP LaserJet Pro Printer', 'Printer',      'Maintenance',  '2021-03-10'),
    ('Dell OptiPlex 7090 #1',   'Computer',     'Active',       '2023-01-20'),
    ('Dell OptiPlex 7090 #2',   'Computer',     'Active',       '2023-01-20'),
    ('Dell OptiPlex 7090 #3',   'Computer',     'Active',       '2023-01-20'),
    ('Dell OptiPlex 7090 #4',   'Computer',     'Active',       '2023-01-20'),
    ('Dell OptiPlex 7090 #5',   'Computer',     'Inactive',     '2023-01-20'),
    ('HP EliteDesk 800 #1',     'Computer',     'Active',       '2024-02-01'),
    ('HP EliteDesk 800 #2',     'Computer',     'Active',       '2024-02-01'),
    ('HP EliteDesk 800 #3',     'Computer',     'Broken',       '2024-02-01');

------------------------------------------------
--  14. Room Equipment
------------------------------------------------

INSERT INTO dbo.tblRoomEquipment (intRoomID, intEquipmentID) VALUES
    (1, 1),     -- A101     ← Projector
    (2, 2),     -- A102     ← Projector
    (3, 3),     -- LAB-201  ← Switch
    (3, 5),     -- LAB-201  ← Dell #1
    (3, 6),     -- LAB-201  ← Dell #2
    (3, 7),     -- LAB-201  ← Dell #3
    (3, 8),     -- LAB-201  ← Dell #4
    (4, 10),    -- LAB-202  ← HP EliteDesk #1
    (4, 11),    -- LAB-202  ← HP EliteDesk #2
    (4, 4);     -- LAB-202  ← Printer

------------------------------------------------
--  15. Computer Models
------------------------------------------------

INSERT INTO dbo.tblComputerModel (nvcModelName, nvcManufacturer) VALUES
    ('OptiPlex 7090',   'Dell'),
    ('EliteDesk 800 G6','HP');

------------------------------------------------
--  16. Components
------------------------------------------------

INSERT INTO dbo.tblComponent (nvcComponentName, nvcComponentType, nvcManufacturer, nvcModel) VALUES
    ('Core i7-10700',       'CPU',      'Intel',    'i7-10700'),
    ('Core i5-10500',       'CPU',      'Intel',    'i5-10500'),
    ('16GB DDR4 3200MHz',   'RAM',      'Kingston', 'KVR32N22S8/16'),
    ('8GB DDR4 3200MHz',    'RAM',      'Kingston', 'KVR32N22S6/8'),
    ('512GB NVMe SSD',      'Storage',  'Samsung',  '970 EVO Plus'),
    ('256GB NVMe SSD',      'Storage',  'Samsung',  '870 EVO'),
    ('Intel UHD 630',       'GPU',      'Intel',    'UHD 630'),
    ('RTX 3060',            'GPU',      'NVIDIA',   'RTX 3060');

------------------------------------------------
--  17. Model Component Defaults
------------------------------------------------

INSERT INTO dbo.tblModelComponentDefault (intModelID, intComponentID, intQuantity) VALUES
    (1, 1, 1),  -- OptiPlex   ← Core i7
    (1, 3, 2),  -- OptiPlex   ← 2× 16GB RAM
    (1, 5, 1),  -- OptiPlex   ← 512GB SSD
    (1, 7, 1),  -- OptiPlex   ← Intel UHD 630
    (2, 2, 1),  -- EliteDesk  ← Core i5
    (2, 4, 2),  -- EliteDesk  ← 2× 8GB RAM
    (2, 6, 1),  -- EliteDesk  ← 256GB SSD
    (2, 7, 1);  -- EliteDesk  ← Intel UHD 630

------------------------------------------------
--  18. Computers
--  (share PK with tblEquipment rows 5–12)
------------------------------------------------

INSERT INTO dbo.tblComputer (intComputerID, intModelID, nvcComputerHostname) VALUES
    (5,  1, 'LAB201-PC01'),
    (6,  1, 'LAB201-PC02'),
    (7,  1, 'LAB201-PC03'),
    (8,  1, 'LAB201-PC04'),
    (9,  1, 'LAB201-PC05'),
    (10, 2, 'LAB202-PC01'),
    (11, 2, 'LAB202-PC02'),
    (12, 2, 'LAB202-PC03');

------------------------------------------------
--  19. Computer Component Overrides
--  (LAB201-PC01 upgraded to RTX 3060)
------------------------------------------------

INSERT INTO dbo.tblComputerComponentOverride (intComputerID, intComponentID, intQuantity) VALUES
    (5, 8, 1);  -- LAB201-PC01 ← RTX 3060 override

------------------------------------------------
--  20. Persons
------------------------------------------------

INSERT INTO dbo.tblPerson (nvcFirstName, nvcLastName, nvcEmail, nvcPhone, bStatus) VALUES
    -- Lecturers
    ('John',        'Smith',        'j.smith@university.edu',       '+48100000001', 1),
    ('Anna',        'Kowalska',     'a.kowalska@university.edu',    '+48100000002', 1),
    ('Michael',     'Brown',        'm.brown@university.edu',       '+48100000003', 1),
    ('Robert',      'Wiśniewski',   'r.wisniewski@university.edu',  '+48100000004', 1),
    ('Monika',      'Jabłońska',    'm.jablonska@university.edu',   '+48100000005', 1),
    ('Krzysztof',   'Nowicki',      'k.nowicki@university.edu',     '+48100000006', 1),
    ('Ewa',         'Malinowska',   'e.malinowska@university.edu',  '+48100000007', 1),
    -- Students
    ('Adam',        'Nowak',        'adam.nowak@gmail.com',         '+48200000001', 1),
    ('Katarzyna',   'Wiśniewska',   'k.wisniewska@gmail.com',       '+48200000002', 1),
    ('Piotr',       'Wójcik',       'p.wojcik@gmail.com',           '+48200000003', 1),
    ('Marta',       'Kowalczyk',    'm.kowalczyk@gmail.com',        '+48200000004', 1),
    ('Łukasz',      'Kamiński',     'l.kaminski@gmail.com',         '+48200000005', 1),
    ('Agnieszka',   'Lewandowska',  'a.lewandowska@gmail.com',      '+48200000006', 1),
    ('Tomasz',      'Zieliński',    't.zielinski@gmail.com',        '+48200000007', 1),
    ('Natalia',     'Szymańska',    'n.szymanska@gmail.com',        '+48200000008', 1),
    ('Michał',      'Woźniak',      'm.wozniak@gmail.com',          '+48200000009', 1),
    ('Joanna',      'Dąbrowska',    'j.dabrowska@gmail.com',        '+48200000010', 1),
    -- Inactive student (for deactivation demo)
    ('Bartosz',     'Krawczyk',     'b.krawczyk@gmail.com',         '+48200000011', 0);

------------------------------------------------
--  21. Lecturers
------------------------------------------------

INSERT INTO dbo.tblPersonLecturer (intPersonID, nvcTitle, nvcLecturerEmail, intFacultyID) VALUES
    (1, 'dr hab.',  'j.smith@university.edu',    1),
    (2, 'dr',       'a.kowalska@university.edu', 1),
    (3, 'prof.',    'm.brown@university.edu',    2),
    (15, 'dr',      'r.wisniewski@university.edu',  1),  -- intLecturerID = 4
    (16, 'mgr',     'm.jablonska@university.edu',   1),  -- intLecturerID = 5
    (17, 'dr hab.', 'k.nowicki@university.edu',     2),  -- intLecturerID = 6
    (18, 'dr',      'e.malinowska@university.edu',  2);  -- intLecturerID = 7

------------------------------------------------
--  22. Students
------------------------------------------------

INSERT INTO dbo.tblPersonStudent (intPersonID, nvcStudentIndex, nvcStudentEmail, intFieldOfStudyID, intGroupID) VALUES
    (4,  's10001', 's10001@university.edu', 1, 1),  -- INF-1A
    (5,  's10002', 's10002@university.edu', 1, 1),  -- INF-1A
    (6,  's10003', 's10003@university.edu', 1, 1),  -- INF-1A
    (7,  's10004', 's10004@university.edu', 1, 1),  -- INF-1A
    (8,  's10005', 's10005@university.edu', 1, 2),  -- INF-1B
    (9,  's10006', 's10006@university.edu', 1, 2),  -- INF-1B
    (10, 's10007', 's10007@university.edu', 1, 2),  -- INF-1B
    (11, 's10008', 's10008@university.edu', 2, 3),  -- DS-1A
    (12, 's10009', 's10009@university.edu', 2, 3),  -- DS-1A
    (13, 's10010', 's10010@university.edu', 2, 3),  -- DS-1A
    (14, 's10011', 's10011@university.edu', 1, 1);  -- inactive student

------------------------------------------------
--  23. Course Editions
--  Semester 1 (2025/2026) for all three groups
------------------------------------------------

INSERT INTO dbo.tblCourseEdition (intCourseID, intSemesterID, intGroupID) VALUES
    (1, 1, 1),  -- Database Systems  / Sem1 / INF-1A
    (1, 1, 2),  -- Database Systems  / Sem1 / INF-1B
    (2, 1, 1),  -- Algorithms        / Sem1 / INF-1A
    (2, 1, 2),  -- Algorithms        / Sem1 / INF-1B
    (4, 1, 3),  -- Statistics        / Sem1 / DS-1A
    (3, 2, 1),  -- Computer Networks / Sem2 / INF-1A
    (5, 2, 1);  -- Operating Systems / Sem2 / INF-1A

------------------------------------------------
--  24. Classes
--  intCourseTypeID: 1=Lecture, 2=Laboratory, 3=Project
------------------------------------------------

INSERT INTO dbo.tblClass (intCourseEditionID, intCourseTypeID, nvcClassName, intClassMaxStudents) VALUES
    -- Database Systems / INF-1A
    (1, 1, 'DB Lecture',        NULL),  -- 1: no cap on lecture
    (1, 2, 'DB Lab Group A',    12),    -- 2
    (1, 3, 'DB Project',        10),    -- 3

    -- Database Systems / INF-1B
    (2, 1, 'DB Lecture',        NULL),  -- 4
    (2, 2, 'DB Lab Group B',    12),    -- 5

    -- Algorithms / INF-1A
    (3, 1, 'Algo Lecture',      NULL),  -- 6
    (3, 2, 'Algo Lab',          12),    -- 7

    -- Algorithms / INF-1B
    (4, 1, 'Algo Lecture',      NULL),  -- 8
    (4, 2, 'Algo Lab',          12),    -- 9

    -- Statistics / DS-1A
    (5, 1, 'Stats Lecture',     NULL),  -- 10
    (5, 2, 'Stats Lab',         10),    -- 11

    -- Computer Networks / INF-1A (Sem2)
    (6, 1, 'Networks Lecture',  NULL),  -- 12
    (6, 2, 'Networks Lab',      12),    -- 13

    -- Operating Systems / INF-1A (Sem2)
    (7, 1, 'OS Lecture',        NULL),  -- 14
    (7, 2, 'OS Lab',            12);    -- 15

------------------------------------------------
--  25. Class Lecturers
------------------------------------------------

INSERT INTO dbo.tblClassLecturer (intClassID, intLecturerID) VALUES
    (1,  1),    -- DB Lecture   INF-1A  Mon 08:00  ← John Smith
    (2,  2),    -- DB Lab       INF-1A  Tue 08:00  ← Anna Kowalska
    (3,  2),    -- DB Project   INF-1A  Wed 08:00  ← Anna Kowalska 
    (4,  4),    -- DB Lecture   INF-1B  Mon 08:00  ← Robert W.     
    (5,  5),    -- DB Lab       INF-1B  Tue 08:00  ← Monika J.     
    (6,  1),    -- Algo Lecture INF-1A  Mon 09:45  ← John Smith    
    (7,  4),    -- Algo Lab     INF-1A  Tue 09:45  ← Robert W.     
    (8,  1),    -- Algo Lecture INF-1B  Mon 11:30  ← John Smith    
    (9,  5),    -- Algo Lab     INF-1B  Tue 11:30  ← Monika J.     
    (10, 3),    -- Stats Lect.  DS-1A   Mon 09:45  ← Michael Brown 
    (11, 3),    -- Stats Lab    DS-1A   Tue 09:45  ← Michael Brown 
    (12, 1),    -- Networks L.  INF-1A  Thu 08:00  ← John Smith    
    (13, 7),    -- Networks Lab INF-1A  Thu 09:45  ← Ewa Malinowska
    (14, 6),    -- OS Lecture   INF-1A  Thu 08:00  ← Krzysztof N.  
    (15, 6);    -- OS Lab       INF-1A  Thu 09:45  ← Krzysztof N.  

------------------------------------------------
--  26. Schedule
--  No two entries share the same room+day+slot (trg_RoomConflict)
--  No lecturer is double-booked (trg_LecturerScheduleConflict)
--  No group has overlapping classes (trg_GroupScheduleConflict)
------------------------------------------------

INSERT INTO dbo.tblSchedule (intClassID, intRoomID, intTimeSlotID, intDayOfWeekID) VALUES
    --  Monday
    (1,  1, 1, 1),  -- DB Lecture   INF-1A  Mon 08:00  A101    lec 1 John
    (4,  2, 1, 1),  -- DB Lecture   INF-1B  Mon 08:00  A102    lec 4 Robert   
    (6,  2, 2, 1),  -- Algo Lecture INF-1A  Mon 09:45  A102    lec 1 John     
    (10, 1, 2, 1),  -- Stats Lect.  DS-1A   Mon 09:45  A101    lec 3 Michael  
    (8,  1, 3, 1),  -- Algo Lecture INF-1B  Mon 11:30  A101    lec 1 John     

    --  Tuesday
    (2,  3, 1, 2),  -- DB Lab       INF-1A  Tue 08:00  LAB-201 lec 2 Anna
    (5,  4, 1, 2),  -- DB Lab       INF-1B  Tue 08:00  LAB-202 lec 5 Monika   
    (7,  4, 2, 2),  -- Algo Lab     INF-1A  Tue 09:45  LAB-202 lec 4 Robert   
    (11, 3, 2, 2),  -- Stats Lab    DS-1A   Tue 09:45  LAB-201 lec 3 Michael  
    (9,  3, 3, 2),  -- Algo Lab     INF-1B  Tue 11:30  LAB-201 lec 5 Monika   

    --  Wednesday
    (3,  3, 1, 3),  -- DB Project   INF-1A  Wed 08:00  LAB-201 lec 2 Anna     
    (12, 1, 2, 3),  -- Networks L.  INF-1A  Wed 09:45  A101    lec 1 John     

    --  Thursday
    (13, 3, 1, 4),  -- Networks Lab INF-1A  Thu 08:00  LAB-201 lec 7 Ewa
    (14, 1, 2, 4),  -- OS Lecture   INF-1A  Thu 09:45  A101    lec 6 Krzyszt. 

    --  Friday
    (15, 3, 1, 5);  -- OS Lab       INF-1A  Fri 08:00  LAB-201 lec 6 Krzyszt. 

------------------------------------------------
--  27. Grade Components per Course Edition
------------------------------------------------

INSERT INTO dbo.tblCourseEditionGradeComponent (intCourseEditionID, intGradeTypeID, dcMaxValue) VALUES
    -- Database Systems / INF-1A (edition 1)
    (1, 1, 5.0),    -- Midterm Exam
    (1, 2, 5.0),    -- Final Exam
    (1, 3, 5.0),    -- Lab Report

    -- Database Systems / INF-1B (edition 2)
    (2, 1, 5.0),
    (2, 2, 5.0),
    (2, 3, 5.0),

    -- Algorithms / INF-1A (edition 3)
    (3, 1, 5.0),
    (3, 2, 5.0),

    -- Algorithms / INF-1B (edition 4)
    (4, 1, 5.0),
    (4, 2, 5.0),

    -- Statistics / DS-1A (edition 5)
    (5, 1, 5.0),
    (5, 2, 5.0),
    (5, 3, 5.0),

    -- Computer Networks / INF-1A (edition 6)
    (6, 1, 5.0),
    (6, 2, 5.0),

    -- Operating Systems / INF-1A (edition 7)
    (7, 1, 5.0),
    (7, 2, 5.0);

------------------------------------------------
--  28. Student Enrollments
--  INF-1A students (1–4) → editions 1, 3, 6, 7
--  INF-1B students (5–7) → editions 2, 4
--  DS-1A  students (8–10)→ edition 5
------------------------------------------------

INSERT INTO dbo.tblStudentEnrollment (intStudentID, intCourseEditionID) VALUES
    -- Adam Nowak (s10001) — INF-1A
    (1, 1), (1, 3), (1, 6), (1, 7),

    -- Katarzyna Wiśniewska (s10002) — INF-1A
    (2, 1), (2, 3), (2, 6), (2, 7),

    -- Piotr Wójcik (s10003) — INF-1A
    (3, 1), (3, 3), (3, 6), (3, 7),

    -- Marta Kowalczyk (s10004) — INF-1A
    (4, 1), (4, 3), (4, 6), (4, 7),

    -- Łukasz Kamiński (s10005) — INF-1B
    (5, 2), (5, 4),

    -- Agnieszka Lewandowska (s10006) — INF-1B
    (6, 2), (6, 4),

    -- Tomasz Zieliński (s10007) — INF-1B
    (7, 2), (7, 4),

    -- Natalia Szymańska (s10008) — DS-1A
    (8, 5),

    -- Michał Woźniak (s10009) — DS-1A
    (9, 5),

    -- Joanna Dąbrowska (s10010) — DS-1A
    (10, 5);

------------------------------------------------
--  29. Grades
--  Component IDs per edition:
--  Edition 1 (DB/INF-1A):  comp 1=Midterm, 2=Final, 3=Lab
--  Edition 2 (DB/INF-1B):  comp 4,5,6
--  Edition 3 (Algo/INF-1A):comp 7,8
--  Edition 4 (Algo/INF-1B):comp 9,10
--  Edition 5 (Stats/DS-1A):comp 11,12,13
--
--  Enrollment IDs follow insertion order above:
--  1=Adam/DB, 2=Adam/Algo, 3=Adam/Networks, 4=Adam/OS
--  5=Kat/DB,  6=Kat/Algo,  7=Kat/Networks,  8=Kat/OS
--  9=Piotr/DB,10=Piotr/Algo,...
--  etc.
------------------------------------------------

INSERT INTO dbo.tblGrade (intEnrollmentID, intComponentID, dcGradeValue) VALUES
    -- Adam Nowak — DB (enrollment 1): strong student
    (1, 1, 4.5), (1, 2, 5.0), (1, 3, 4.5),

    -- Adam Nowak — Algo (enrollment 2)
    (2, 7, 4.0), (2, 8, 4.5),

    -- Katarzyna Wiśniewska — DB (enrollment 5): excellent
    (5, 1, 5.0), (5, 2, 5.0), (5, 3, 5.0),

    -- Katarzyna Wiśniewska — Algo (enrollment 6)
    (6, 7, 4.5), (6, 8, 5.0),

    -- Piotr Wójcik — DB (enrollment 9): average
    (9,  1, 3.0), (9,  2, 3.5), (9,  3, 3.0),

    -- Piotr Wójcik — Algo (enrollment 10)
    (10, 7, 3.0), (10, 8, 3.5),

    -- Marta Kowalczyk — DB (enrollment 13): failing midterm
    (13, 1, 2.0), (13, 2, 3.0), (13, 3, 3.5),

    -- Marta Kowalczyk — Algo (enrollment 14): failing
    (14, 7, 2.0), (14, 8, 2.0),

    -- Łukasz Kamiński — DB INF-1B (enrollment 17)
    (17, 4, 4.0), (17, 5, 4.0), (17, 6, 4.5),

    -- Łukasz Kamiński — Algo INF-1B (enrollment 18)
    (18, 9, 3.5), (18, 10, 4.0),

    -- Agnieszka Lewandowska — DB INF-1B (enrollment 19): failing
    (19, 4, 2.0), (19, 5, 2.0), (19, 6, 3.0),

    -- Agnieszka Lewandowska — Algo INF-1B (enrollment 20)
    (20, 9, 3.0), (20, 10, 3.5),

    -- Tomasz Zieliński — DB INF-1B (enrollment 21): good
    (21, 4, 4.5), (21, 5, 4.0), (21, 6, 4.0),

    -- Tomasz Zieliński — Algo INF-1B (enrollment 22)
    (22, 9, 4.0), (22, 10, 4.5),

    -- Natalia Szymańska — Stats (enrollment 23): excellent
    (23, 11, 5.0), (23, 12, 5.0), (23, 13, 4.5),

    -- Michał Woźniak — Stats (enrollment 24): average
    (24, 11, 3.5), (24, 12, 3.0), (24, 13, 3.5),

    -- Joanna Dąbrowska — Stats (enrollment 25): failing
    (25, 11, 2.0), (25, 12, 3.0), (25, 13, 2.0);

------------------------------------------------
--  30. Payments
--  Mix: paid / partial / unpaid
--  Students 1,2,5 fully paid
--  Students 3,6  partial
--  Students 4,7+ no payment (vwOutstandingPayments demo)
------------------------------------------------

INSERT INTO dbo.tblPayment (intStudentID, dcAmount, dPaymentDate) VALUES
    -- Adam Nowak — fully paid (2 instalments)
    (1, 2500.00, '2025-10-05'),
    (1, 2500.00, '2026-02-05'),

    -- Katarzyna Wiśniewska — fully paid
    (2, 5000.00, '2025-10-03'),

    -- Piotr Wójcik — partial payment
    (3, 2500.00, '2025-10-10'),

    -- Łukasz Kamiński — fully paid
    (5, 5000.00, '2025-10-01'),

    -- Agnieszka Lewandowska — partial payment
    (6, 1000.00, '2025-11-15'),

    -- Natalia Szymańska — fully paid
    (8, 5000.00, '2025-10-02'),

    -- Michał Woźniak — single small payment
    (9, 500.00,  '2025-12-01');

    -- Marta Kowalczyk (4)  — no payment  ← vwOutstandingPayments
    -- Tomasz Zieliński (7) — no payment  ← vwOutstandingPayments
    -- Joanna Dąbrowska(10) — no payment  ← vwOutstandingPayments