USE DB_Dziekanat;
GO

------------------------------------------------
--  Student-Focused Views

------------------------------------------------
-- vwStudentCurrentCourses
-- Displays all currently enrolled courses for each student,
-- including full name, index, course, semester, group,
-- class types, and assigned lecturers
------------------------------------------------
CREATE VIEW dbo.vwStudentCurrentCourses AS
    SELECT
        p.intPersonID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        ps.nvcStudentIndex,
        c.nvcCourseName,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        g.nvcGroupName,
        ct.nvcCourseTypeName,
        cl.nvcClassName,
        pl.nvcFirstName + ' ' + pl.nvcLastName  AS nvcLecturerFullName,
        lec.nvcTitle
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p       ON  p.intPersonID           = ps.intPersonID
    INNER JOIN  dbo.tblStudentEnrollment        se      ON  se.intStudentID         = ps.intStudentID
    INNER JOIN  dbo.tblCourseEdition            ce      ON  ce.intCourseEditionID   = se.intCourseEditionID
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblSemester                 sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear             ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID
    INNER JOIN  dbo.tblGroup                    g       ON  g.intGroupID            = ce.intGroupID
    INNER JOIN  dbo.tblClass                    cl      ON  cl.intCourseEditionID   = ce.intCourseEditionID
    INNER JOIN  dbo.tblCourseType               ct      ON  ct.intCourseTypeID      = cl.intCourseTypeID
    LEFT JOIN   dbo.tblClassLecturer            clec    ON  clec.intClassID         = cl.intClassID
    LEFT JOIN   dbo.tblPersonLecturer           lec     ON  lec.intLecturerID       = clec.intLecturerID
    LEFT JOIN   dbo.tblPerson                   pl      ON  pl.intPersonID          = lec.intPersonID
    WHERE       p.bStatus = 1;
GO

------------------------------------------------
-- vwStudentGrades
-- Displays all grades assigned to students,
-- including student details, course, component type,
-- grade value, assignment date, and semester info
------------------------------------------------
CREATE VIEW dbo.vwStudentGrades AS
    SELECT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        ps.nvcStudentIndex,
        c.nvcCourseName,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        gt.nvcGradeName                         AS nvcGradeComponentType,
        g.dcGradeValue,
        g.dtDateAssigned
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p       ON  p.intPersonID           = ps.intPersonID
    INNER JOIN  dbo.tblStudentEnrollment        se      ON  se.intStudentID         = ps.intStudentID
    INNER JOIN  dbo.tblGrade                    g       ON  g.intEnrollmentID       = se.intEnrollmentID
    INNER JOIN  dbo.tblCourseEditionGradeComponent gc   ON  gc.intComponentID       = g.intComponentID
    INNER JOIN  dbo.tblGradeType                gt      ON  gt.intGradeTypeID       = gc.intGradeTypeID
    INNER JOIN  dbo.tblCourseEdition            ce      ON  ce.intCourseEditionID   = se.intCourseEditionID
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblSemester                 sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear             ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID;
GO

------------------------------------------------
-- vwStudentAverageGrade
-- Calculates each student's average grade
-- across all completed course components
------------------------------------------------
CREATE VIEW dbo.vwStudentAverageGrade AS
    SELECT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        ps.nvcStudentIndex,
        COUNT(g.intGradeID)                     AS intTotalGrades,
        CAST(AVG(g.dcGradeValue) AS DECIMAL(5,2)) AS dcAverageGrade
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID       = ps.intPersonID
    INNER JOIN  dbo.tblStudentEnrollment        se  ON  se.intStudentID     = ps.intStudentID
    INNER JOIN  dbo.tblGrade                    g   ON  g.intEnrollmentID   = se.intEnrollmentID
    GROUP BY
        ps.intStudentID,
        p.nvcFirstName,
        p.nvcLastName,
        ps.nvcStudentIndex;
GO

------------------------------------------------
-- vwStudentsAtRisk
-- Lists students who have at least one failing grade (< 3.0)
-- or who have made no payments at all
------------------------------------------------
CREATE VIEW dbo.vwStudentsAtRisk AS
    SELECT DISTINCT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        ps.nvcStudentIndex,
        CASE WHEN f.intStudentID IS NOT NULL THEN 1 ELSE 0 END  AS bHasFailingGrade,
        CASE WHEN pay.intStudentID IS NULL   THEN 1 ELSE 0 END  AS bNoPaymentOnRecord
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID   = ps.intPersonID

    -- failing grade check
    LEFT JOIN (
        SELECT DISTINCT se.intStudentID
        FROM        dbo.tblStudentEnrollment    se
        INNER JOIN  dbo.tblGrade               g   ON  g.intEnrollmentID = se.intEnrollmentID
        WHERE       g.dcGradeValue < 3.0
    )                                           f   ON  f.intStudentID  = ps.intStudentID

    -- payment check
    LEFT JOIN (
        SELECT DISTINCT intStudentID
        FROM    dbo.tblPayment
    )                                           pay ON  pay.intStudentID = ps.intStudentID

    WHERE   p.bStatus = 1
    AND     (f.intStudentID IS NOT NULL OR pay.intStudentID IS NULL);
GO

------------------------------------------------
-- vwStudentSchedule
-- Shows the full weekly schedule for each student group,
-- including course, class type, room, lecturer, day, and time slot
------------------------------------------------
CREATE VIEW dbo.vwStudentSchedule AS
    SELECT
        g.intGroupID,
        g.nvcGroupName,
        c.nvcCourseName,
        ct.nvcCourseTypeName,
        cl.nvcClassName,
        r.nvcRoomName,
        dw.nvcDayName,
        ts.tStartTime,
        ts.tEndTime,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcLecturerFullName,
        lec.nvcTitle
    FROM        dbo.tblGroup                    g
    INNER JOIN  dbo.tblCourseEdition            ce      ON  ce.intGroupID           = g.intGroupID
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblClass                    cl      ON  cl.intCourseEditionID   = ce.intCourseEditionID
    INNER JOIN  dbo.tblCourseType               ct      ON  ct.intCourseTypeID      = cl.intCourseTypeID
    INNER JOIN  dbo.tblSchedule                 sch     ON  sch.intClassID          = cl.intClassID
    INNER JOIN  dbo.tblRoom                     r       ON  r.intRoomID             = sch.intRoomID
    INNER JOIN  dbo.tblTimeSlot                 ts      ON  ts.intTimeSlotID        = sch.intTimeSlotID
    INNER JOIN  dbo.tblDayOfWeek               dw      ON  dw.intDayOfWeekID       = sch.intDayOfWeekID
    LEFT JOIN   dbo.tblClassLecturer            clec    ON  clec.intClassID         = cl.intClassID
    LEFT JOIN   dbo.tblPersonLecturer           lec     ON  lec.intLecturerID       = clec.intLecturerID
    LEFT JOIN   dbo.tblPerson                   p       ON  p.intPersonID           = lec.intPersonID;
GO

------------------------------------------------
-- vwStudentsWithoutEnrollment
-- Lists all active students who are not enrolled
-- in any course edition
------------------------------------------------
CREATE VIEW dbo.vwStudentsWithoutEnrollment AS
    SELECT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        ps.nvcStudentIndex,
        fos.nvcFieldOfStudyName,
        g.nvcGroupName
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID       = ps.intPersonID
    INNER JOIN  dbo.tblFieldOfStudy             fos ON  fos.intFieldOfStudyID = ps.intFieldOfStudyID
    INNER JOIN  dbo.tblGroup                    g   ON  g.intGroupID        = ps.intGroupID
    WHERE       p.bStatus = 1
    AND NOT EXISTS (
        SELECT 1
        FROM    dbo.tblStudentEnrollment se
        WHERE   se.intStudentID = ps.intStudentID
    );
GO

------------------------------------------------
--  Lecturer-Focused Views

------------------------------------------------
-- vwLecturerSchedule
-- Displays the full weekly teaching schedule for each lecturer,
-- including course, class type, room, day, and time slot
------------------------------------------------
CREATE VIEW dbo.vwLecturerSchedule AS
    SELECT
        lec.intLecturerID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        lec.nvcTitle,
        c.nvcCourseName,
        ct.nvcCourseTypeName,
        cl.nvcClassName,
        r.nvcRoomName,
        dw.nvcDayName,
        ts.tStartTime,
        ts.tEndTime,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber
    FROM        dbo.tblPersonLecturer           lec
    INNER JOIN  dbo.tblPerson                   p       ON  p.intPersonID           = lec.intPersonID
    INNER JOIN  dbo.tblClassLecturer            clec    ON  clec.intLecturerID      = lec.intLecturerID
    INNER JOIN  dbo.tblClass                    cl      ON  cl.intClassID           = clec.intClassID
    INNER JOIN  dbo.tblCourseType               ct      ON  ct.intCourseTypeID      = cl.intCourseTypeID
    INNER JOIN  dbo.tblCourseEdition            ce      ON  ce.intCourseEditionID   = cl.intCourseEditionID
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblSemester                 sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear             ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID
    INNER JOIN  dbo.tblSchedule                 sch     ON  sch.intClassID          = cl.intClassID
    INNER JOIN  dbo.tblRoom                     r       ON  r.intRoomID             = sch.intRoomID
    INNER JOIN  dbo.tblTimeSlot                 ts      ON  ts.intTimeSlotID        = sch.intTimeSlotID
    INNER JOIN  dbo.tblDayOfWeek               dw      ON  dw.intDayOfWeekID       = sch.intDayOfWeekID;
GO

------------------------------------------------
-- vwLecturerWorkload
-- Summarizes lecturer workload per semester:
-- number of classes, unique courses, and total assigned groups
------------------------------------------------
CREATE VIEW dbo.vwLecturerWorkload AS
    SELECT
        lec.intLecturerID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        lec.nvcTitle,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        COUNT(DISTINCT cl.intClassID)           AS intTotalClasses,
        COUNT(DISTINCT ce.intCourseID)          AS intUniqueCourses,
        COUNT(DISTINCT ce.intGroupID)           AS intTotalGroups
    FROM        dbo.tblPersonLecturer           lec
    INNER JOIN  dbo.tblPerson                   p       ON  p.intPersonID           = lec.intPersonID
    INNER JOIN  dbo.tblClassLecturer            clec    ON  clec.intLecturerID      = lec.intLecturerID
    INNER JOIN  dbo.tblClass                    cl      ON  cl.intClassID           = clec.intClassID
    INNER JOIN  dbo.tblCourseEdition            ce      ON  ce.intCourseEditionID   = cl.intCourseEditionID
    INNER JOIN  dbo.tblSemester                 sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear             ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID
    GROUP BY
        lec.intLecturerID,
        p.nvcFirstName,
        p.nvcLastName,
        lec.nvcTitle,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber;
GO

------------------------------------------------
-- vwLecturerCourseAssignments
-- Lists all lecturers alongside every course
-- and class they are currently assigned to
------------------------------------------------
CREATE VIEW dbo.vwLecturerCourseAssignments AS
    SELECT
        lec.intLecturerID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        lec.nvcTitle,
        c.nvcCourseName,
        c.intECTS,
        ct.nvcCourseTypeName,
        cl.nvcClassName,
        g.nvcGroupName,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber
    FROM        dbo.tblPersonLecturer           lec
    INNER JOIN  dbo.tblPerson                   p       ON  p.intPersonID           = lec.intPersonID
    INNER JOIN  dbo.tblClassLecturer            clec    ON  clec.intLecturerID      = lec.intLecturerID
    INNER JOIN  dbo.tblClass                    cl      ON  cl.intClassID           = clec.intClassID
    INNER JOIN  dbo.tblCourseType               ct      ON  ct.intCourseTypeID      = cl.intCourseTypeID
    INNER JOIN  dbo.tblCourseEdition            ce      ON  ce.intCourseEditionID   = cl.intCourseEditionID
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblGroup                    g       ON  g.intGroupID            = ce.intGroupID
    INNER JOIN  dbo.tblSemester                 sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear             ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID;
GO

------------------------------------------------
--  Course & Academic Views

------------------------------------------------
-- vwCourseEditions
-- Displays all course editions with course name, semester,
-- group, assigned class types, and lecturers
------------------------------------------------
CREATE VIEW dbo.vwCourseEditions AS
    SELECT
        ce.intCourseEditionID,
        c.nvcCourseName,
        c.intECTS,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        g.nvcGroupName,
        ct.nvcCourseTypeName,
        cl.nvcClassName,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcLecturerFullName,
        lec.nvcTitle
    FROM        dbo.tblCourseEdition            ce
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblSemester                 sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear             ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID
    INNER JOIN  dbo.tblGroup                    g       ON  g.intGroupID            = ce.intGroupID
    INNER JOIN  dbo.tblClass                    cl      ON  cl.intCourseEditionID   = ce.intCourseEditionID
    INNER JOIN  dbo.tblCourseType               ct      ON  ct.intCourseTypeID      = cl.intCourseTypeID
    LEFT JOIN   dbo.tblClassLecturer            clec    ON  clec.intClassID         = cl.intClassID
    LEFT JOIN   dbo.tblPersonLecturer           lec     ON  lec.intLecturerID       = clec.intLecturerID
    LEFT JOIN   dbo.tblPerson                   p       ON  p.intPersonID           = lec.intPersonID;
GO

------------------------------------------------
-- vwCourseCompletionRates
-- Calculates pass/fail statistics for each course edition
------------------------------------------------
CREATE VIEW dbo.vwCourseCompletionRates AS
    SELECT
        ce.intCourseEditionID,
        c.nvcCourseName,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        g.nvcGroupName,
        COUNT(DISTINCT se.intStudentID)                             AS intTotalEnrolled,
        SUM(CASE WHEN er.bPassed = 1 THEN 1 ELSE 0 END)            AS intPassed,
        SUM(CASE WHEN er.bPassed = 0 THEN 1 ELSE 0 END)            AS intFailed,
        SUM(CASE WHEN er.intEnrollmentID IS NULL THEN 1 ELSE 0 END) AS intPending,
        CASE
            WHEN COUNT(DISTINCT se.intStudentID) = 0 THEN NULL
            ELSE CAST(
                100.0 * SUM(CASE WHEN er.bPassed = 1 THEN 1 ELSE 0 END)
                / COUNT(DISTINCT se.intStudentID)
            AS DECIMAL(5,2))
        END                                                         AS dcPassRatePct
    FROM        dbo.tblCourseEdition            ce
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblSemester                 sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear             ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID
    INNER JOIN  dbo.tblGroup                    g       ON  g.intGroupID            = ce.intGroupID
    LEFT JOIN   dbo.tblStudentEnrollment        se      ON  se.intCourseEditionID   = ce.intCourseEditionID
    LEFT JOIN   dbo.tblEnrollmentResult         er      ON  er.intEnrollmentID      = se.intEnrollmentID
    GROUP BY
        ce.intCourseEditionID,
        c.nvcCourseName,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        g.nvcGroupName;
GO

------------------------------------------------
-- vwCourseGradeDistribution
-- Shows grade distribution statistics per course edition:
-- average, min, max grade, and number of failing students
------------------------------------------------
CREATE VIEW dbo.vwCourseGradeDistribution AS
    SELECT
        ce.intCourseEditionID,
        c.nvcCourseName,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        g.nvcGroupName,
        CAST(AVG(gr.dcGradeValue)  AS DECIMAL(5,2))     AS dcAverageGrade,
        MIN(gr.dcGradeValue)                            AS dcMinGrade,
        MAX(gr.dcGradeValue)                            AS dcMaxGrade,
        SUM(CASE WHEN gr.dcGradeValue < 3.0 THEN 1 ELSE 0 END) AS intFailedCount
    FROM        dbo.tblCourseEdition            ce
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblSemester                 sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear             ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID
    INNER JOIN  dbo.tblGroup                    g       ON  g.intGroupID            = ce.intGroupID
    INNER JOIN  dbo.tblStudentEnrollment        se      ON  se.intCourseEditionID   = ce.intCourseEditionID
    INNER JOIN  dbo.tblGrade                    gr      ON  gr.intEnrollmentID      = se.intEnrollmentID
    GROUP BY
        ce.intCourseEditionID,
        c.nvcCourseName,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        g.nvcGroupName;
GO

------------------------------------------------
-- vwECTSSummary
-- Summarizes accumulated ECTS points per student
-- based on courses they have passed
------------------------------------------------
CREATE VIEW dbo.vwECTSSummary AS
    SELECT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        ps.nvcStudentIndex,
        COUNT(DISTINCT ce.intCourseID)          AS intPassedCourses,
        SUM(DISTINCT c.intECTS)                 AS intTotalECTS
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID           = ps.intPersonID
    INNER JOIN  dbo.tblStudentEnrollment        se  ON  se.intStudentID         = ps.intStudentID
    INNER JOIN  dbo.tblEnrollmentResult         er  ON  er.intEnrollmentID      = se.intEnrollmentID
    INNER JOIN  dbo.tblCourseEdition            ce  ON  ce.intCourseEditionID   = se.intCourseEditionID
    INNER JOIN  dbo.tblCourse                   c   ON  c.intCourseID           = ce.intCourseID
    WHERE       er.bPassed = 1
    GROUP BY
        ps.intStudentID,
        p.nvcFirstName,
        p.nvcLastName,
        ps.nvcStudentIndex;
GO

------------------------------------------------
--  Scheduling & Resource Views

------------------------------------------------
-- vwRoomSchedule
-- Shows the complete weekly schedule for each room
------------------------------------------------
CREATE VIEW dbo.vwRoomSchedule AS
    SELECT
        r.intRoomID,
        r.nvcRoomName,
        r.intCapacity,
        dw.nvcDayName,
        ts.tStartTime,
        ts.tEndTime,
        c.nvcCourseName,
        ct.nvcCourseTypeName,
        cl.nvcClassName,
        g.nvcGroupName,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcLecturerFullName
    FROM        dbo.tblRoom                     r
    INNER JOIN  dbo.tblSchedule                 sch     ON  sch.intRoomID           = r.intRoomID
    INNER JOIN  dbo.tblTimeSlot                 ts      ON  ts.intTimeSlotID        = sch.intTimeSlotID
    INNER JOIN  dbo.tblDayOfWeek               dw      ON  dw.intDayOfWeekID       = sch.intDayOfWeekID
    INNER JOIN  dbo.tblClass                    cl      ON  cl.intClassID           = sch.intClassID
    INNER JOIN  dbo.tblCourseType               ct      ON  ct.intCourseTypeID      = cl.intCourseTypeID
    INNER JOIN  dbo.tblCourseEdition            ce      ON  ce.intCourseEditionID   = cl.intCourseEditionID
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblGroup                    g       ON  g.intGroupID            = ce.intGroupID
    LEFT JOIN   dbo.tblClassLecturer            clec    ON  clec.intClassID         = cl.intClassID
    LEFT JOIN   dbo.tblPersonLecturer           lec     ON  lec.intLecturerID       = clec.intLecturerID
    LEFT JOIN   dbo.tblPerson                   p       ON  p.intPersonID           = lec.intPersonID;
GO

------------------------------------------------
-- vwRoomUtilization
-- Calculates room utilization: how many time slots
-- are scheduled vs total available, and fill rate by capacity
------------------------------------------------
CREATE VIEW dbo.vwRoomUtilization AS
    WITH cteClassEnrollment AS (
        -- Pre-aggregate enrollment count per class
        SELECT
            cl.intClassID,
            COUNT(se.intEnrollmentID)   AS intEnrollmentCount
        FROM        dbo.tblClass                cl
        LEFT JOIN   dbo.tblStudentEnrollment    se  ON  se.intCourseEditionID = cl.intCourseEditionID
        GROUP BY    cl.intClassID
    )
    SELECT
        r.intRoomID,
        r.nvcRoomName,
        r.intCapacity,
        COUNT(DISTINCT sch.intScheduleID)                   AS intScheduledSlots,
        COUNT(DISTINCT
            CAST(sch.intDayOfWeekID AS NVARCHAR) + '-' +
            CAST(sch.intTimeSlotID  AS NVARCHAR)
        )                                                   AS intUniqueSlotsCovered,
        CAST(AVG(
            CASE
                WHEN r.intCapacity = 0 THEN NULL
                ELSE 100.0 * ce.intEnrollmentCount / r.intCapacity
            END
        ) AS DECIMAL(5,2))                                  AS dcAvgCapacityUsedPct
    FROM        dbo.tblRoom                     r
    LEFT JOIN   dbo.tblSchedule                 sch ON  sch.intRoomID   = r.intRoomID
    LEFT JOIN   cteClassEnrollment              ce  ON  ce.intClassID   = sch.intClassID
    GROUP BY
        r.intRoomID,
        r.nvcRoomName,
        r.intCapacity;
GO

------------------------------------------------
-- vwAvailableRooms
-- Lists rooms that have no class scheduled
-- for at least one day/time slot combination
------------------------------------------------
CREATE VIEW dbo.vwAvailableRooms AS
    SELECT
        r.intRoomID,
        r.nvcRoomName,
        r.intCapacity,
        dw.intDayOfWeekID,
        dw.nvcDayName,
        ts.intTimeSlotID,
        ts.tStartTime,
        ts.tEndTime
    FROM        dbo.tblRoom         r
    CROSS JOIN  dbo.tblDayOfWeek    dw
    CROSS JOIN  dbo.tblTimeSlot     ts
    WHERE NOT EXISTS (
        SELECT 1
        FROM    dbo.tblSchedule sch
        WHERE   sch.intRoomID      = r.intRoomID
        AND     sch.intDayOfWeekID = dw.intDayOfWeekID
        AND     sch.intTimeSlotID  = ts.intTimeSlotID
    );
GO

------------------------------------------------
-- vwScheduleConflicts
-- Diagnostic view identifying potential schedule conflicts
-- across rooms, lecturers, and student groups
------------------------------------------------
CREATE VIEW dbo.vwScheduleConflicts AS
    -- Room conflicts: same room, day, time, different class
    SELECT
        'Room'                                          AS nvcConflictType,
        r.nvcRoomName                                   AS nvcConflictEntity,
        dw.nvcDayName,
        ts.tStartTime,
        ts.tEndTime,
        s1.intClassID                                   AS intClassID_A,
        s2.intClassID                                   AS intClassID_B
    FROM        dbo.tblSchedule     s1
    INNER JOIN  dbo.tblSchedule     s2  ON  s2.intRoomID      = s1.intRoomID
                                        AND s2.intDayOfWeekID  = s1.intDayOfWeekID
                                        AND s2.intTimeSlotID   = s1.intTimeSlotID
                                        AND s2.intScheduleID   > s1.intScheduleID
    INNER JOIN  dbo.tblRoom         r   ON  r.intRoomID        = s1.intRoomID
    INNER JOIN  dbo.tblDayOfWeek    dw  ON  dw.intDayOfWeekID  = s1.intDayOfWeekID
    INNER JOIN  dbo.tblTimeSlot     ts  ON  ts.intTimeSlotID   = s1.intTimeSlotID

    UNION ALL

    -- Lecturer conflicts: same lecturer, day, time, different class
    SELECT
        'Lecturer'                                      AS nvcConflictType,
        p.nvcFirstName + ' ' + p.nvcLastName            AS nvcConflictEntity,
        dw.nvcDayName,
        ts.tStartTime,
        ts.tEndTime,
        s1.intClassID                                   AS intClassID_A,
        s2.intClassID                                   AS intClassID_B
    FROM        dbo.tblSchedule         s1
    INNER JOIN  dbo.tblSchedule         s2      ON  s2.intDayOfWeekID   = s1.intDayOfWeekID
                                                AND s2.intTimeSlotID    = s1.intTimeSlotID
                                                AND s2.intScheduleID    > s1.intScheduleID
    INNER JOIN  dbo.tblClassLecturer    cl1     ON  cl1.intClassID      = s1.intClassID
    INNER JOIN  dbo.tblClassLecturer    cl2     ON  cl2.intClassID      = s2.intClassID
                                                AND cl2.intLecturerID   = cl1.intLecturerID
    INNER JOIN  dbo.tblPersonLecturer   lec     ON  lec.intLecturerID   = cl1.intLecturerID
    INNER JOIN  dbo.tblPerson           p       ON  p.intPersonID       = lec.intPersonID
    INNER JOIN  dbo.tblDayOfWeek        dw      ON  dw.intDayOfWeekID   = s1.intDayOfWeekID
    INNER JOIN  dbo.tblTimeSlot         ts      ON  ts.intTimeSlotID    = s1.intTimeSlotID

    UNION ALL

    -- Group conflicts: same group, day, time, different class
    SELECT
        'Group'                                         AS nvcConflictType,
        g.nvcGroupName                                  AS nvcConflictEntity,
        dw.nvcDayName,
        ts.tStartTime,
        ts.tEndTime,
        s1.intClassID                                   AS intClassID_A,
        s2.intClassID                                   AS intClassID_B
    FROM        dbo.tblSchedule         s1
    INNER JOIN  dbo.tblSchedule         s2      ON  s2.intDayOfWeekID       = s1.intDayOfWeekID
                                                AND s2.intTimeSlotID        = s1.intTimeSlotID
                                                AND s2.intScheduleID        > s1.intScheduleID
    INNER JOIN  dbo.tblClass            c1      ON  c1.intClassID           = s1.intClassID
    INNER JOIN  dbo.tblClass            c2      ON  c2.intClassID           = s2.intClassID
    INNER JOIN  dbo.tblCourseEdition    ce1     ON  ce1.intCourseEditionID  = c1.intCourseEditionID
    INNER JOIN  dbo.tblCourseEdition    ce2     ON  ce2.intCourseEditionID  = c2.intCourseEditionID
                                                AND ce2.intGroupID          = ce1.intGroupID
    INNER JOIN  dbo.tblGroup            g       ON  g.intGroupID            = ce1.intGroupID
    INNER JOIN  dbo.tblDayOfWeek        dw      ON  dw.intDayOfWeekID       = s1.intDayOfWeekID
    INNER JOIN  dbo.tblTimeSlot         ts      ON  ts.intTimeSlotID        = s1.intTimeSlotID;
GO

------------------------------------------------
-- vwClassCapacity
-- Compares class maximum capacity against current
-- enrollment count and shows remaining available seats
------------------------------------------------
CREATE VIEW dbo.vwClassCapacity AS
    SELECT
        cl.intClassID,
        cl.nvcClassName,
        ct.nvcCourseTypeName,
        c.nvcCourseName,
        g.nvcGroupName,
        cl.intClassMaxStudents,
        COUNT(se.intEnrollmentID)               AS intCurrentEnrollment,
        CASE
            WHEN cl.intClassMaxStudents IS NULL THEN NULL
            ELSE cl.intClassMaxStudents - COUNT(se.intEnrollmentID)
        END                                     AS intRemainingSeats
    FROM        dbo.tblClass                    cl
    INNER JOIN  dbo.tblCourseType               ct  ON  ct.intCourseTypeID      = cl.intCourseTypeID
    INNER JOIN  dbo.tblCourseEdition            ce  ON  ce.intCourseEditionID   = cl.intCourseEditionID
    INNER JOIN  dbo.tblCourse                   c   ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblGroup                    g   ON  g.intGroupID            = ce.intGroupID
    LEFT JOIN   dbo.tblStudentEnrollment        se  ON  se.intCourseEditionID   = ce.intCourseEditionID
    GROUP BY
        cl.intClassID,
        cl.nvcClassName,
        ct.nvcCourseTypeName,
        c.nvcCourseName,
        g.nvcGroupName,
        cl.intClassMaxStudents;
GO

------------------------------------------------
--  Financial Views

------------------------------------------------
-- vwStudentPayments
-- Displays all payments per student with
-- individual and cumulative total amounts
------------------------------------------------
CREATE VIEW dbo.vwStudentPayments AS
    SELECT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        ps.nvcStudentIndex,
        pay.intPaymentID,
        pay.dcAmount,
        pay.dPaymentDate,
        SUM(pay.dcAmount) OVER (
            PARTITION BY ps.intStudentID
            ORDER BY pay.dPaymentDate
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                       AS dcRunningTotal
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID   = ps.intPersonID
    INNER JOIN  dbo.tblPayment                  pay ON  pay.intStudentID = ps.intStudentID;
GO

------------------------------------------------
-- vwOutstandingPayments
-- Identifies active students who have made no payments at all
------------------------------------------------
CREATE VIEW dbo.vwOutstandingPayments AS
    SELECT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        ps.nvcStudentIndex,
        fos.nvcFieldOfStudyName,
        g.nvcGroupName,
        ISNULL(SUM(pay.dcAmount), 0)            AS dcTotalPaid,
        COUNT(pay.intPaymentID)                 AS intPaymentCount
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID       = ps.intPersonID
    INNER JOIN  dbo.tblFieldOfStudy             fos ON  fos.intFieldOfStudyID = ps.intFieldOfStudyID
    INNER JOIN  dbo.tblGroup                    g   ON  g.intGroupID        = ps.intGroupID
    LEFT JOIN   dbo.tblPayment                  pay ON  pay.intStudentID    = ps.intStudentID
    WHERE       p.bStatus = 1
    GROUP BY
        ps.intStudentID,
        p.nvcFirstName,
        p.nvcLastName,
        ps.nvcStudentIndex,
        fos.nvcFieldOfStudyName,
        g.nvcGroupName
    HAVING      COUNT(pay.intPaymentID) = 0;
GO

------------------------------------------------
--  Administrative Views

------------------------------------------------
-- vwActiveStudents
-- Lists all active students with their assigned
-- group, field of study, and specialization
------------------------------------------------
CREATE VIEW dbo.vwActiveStudents AS
    SELECT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        ps.nvcStudentIndex,
        ps.nvcStudentEmail,
        fos.nvcFieldOfStudyName,
        g.nvcGroupName,
        f.nvcFacultyName
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID           = ps.intPersonID
    INNER JOIN  dbo.tblFieldOfStudy             fos ON  fos.intFieldOfStudyID   = ps.intFieldOfStudyID
    INNER JOIN  dbo.tblGroup                    g   ON  g.intGroupID            = ps.intGroupID
    INNER JOIN  dbo.tblFaculty                  f   ON  f.intFacultyID          = fos.intFacultyID
    WHERE       p.bStatus = 1;
GO

------------------------------------------------
-- vwAcademicStructure
-- Hierarchical view of the full academic structure:
-- faculty → field of study → specialization → group
------------------------------------------------
CREATE VIEW dbo.vwAcademicStructure AS
    SELECT
        f.intFacultyID,
        f.nvcFacultyName,
        fos.intFieldOfStudyID,
        fos.nvcFieldOfStudyName,
        sp.intSpecializationID,
        sp.nvcSpecializationName,
        g.intGroupID,
        g.nvcGroupName
    FROM        dbo.tblFaculty          f
    INNER JOIN  dbo.tblFieldOfStudy     fos ON  fos.intFacultyID        = f.intFacultyID
    LEFT JOIN   dbo.tblSpecialization   sp  ON  sp.intFieldOfStudyID    = fos.intFieldOfStudyID
    LEFT JOIN   dbo.tblGroup            g   ON  g.intFieldOfStudyID     = fos.intFieldOfStudyID;
GO

------------------------------------------------
-- vwCourseCatalog
-- Lists all available courses with ECTS value,
-- semesters they appear in, and assigned class types
------------------------------------------------
CREATE VIEW dbo.vwCourseCatalog AS
    SELECT DISTINCT
        c.intCourseID,
        c.nvcCourseName,
        c.intECTS,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        ct.nvcCourseTypeName
    FROM        dbo.tblCourse           c
    INNER JOIN  dbo.tblCourseEdition    ce  ON  ce.intCourseID      = c.intCourseID
    INNER JOIN  dbo.tblSemester         sem ON  sem.intSemesterID   = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear     ay  ON  ay.intAcademicYearID = sem.intAcademicYearID
    INNER JOIN  dbo.tblClass            cl  ON  cl.intCourseEditionID = ce.intCourseEditionID
    INNER JOIN  dbo.tblCourseType       ct  ON  ct.intCourseTypeID  = cl.intCourseTypeID;
GO

------------------------------------------------
--  Equipment & Infrastructure Views

------------------------------------------------
-- vwComputerInventory
-- Displays all computers with room assignment,
-- hostname, model, manufacturer, and current status
------------------------------------------------
CREATE VIEW dbo.vwComputerInventory AS
    SELECT
        comp.intComputerID,
        comp.nvcComputerHostname,
        cm.nvcModelName,
        cm.nvcManufacturer,
        eq.nvcEquipmentStatus,
        eq.dEquipmentPurchaseDate,
        r.nvcRoomName
    FROM        dbo.tblComputer         comp
    INNER JOIN  dbo.tblEquipment        eq  ON  eq.intEquipmentID   = comp.intComputerID
    INNER JOIN  dbo.tblComputerModel    cm  ON  cm.intModelID       = comp.intModelID
    LEFT JOIN   dbo.tblRoomEquipment    re  ON  re.intEquipmentID   = comp.intComputerID
    LEFT JOIN   dbo.tblRoom             r   ON  r.intRoomID         = re.intRoomID;
GO

------------------------------------------------
-- vwRoomEquipment
-- Lists all equipment assigned to each room
------------------------------------------------
CREATE VIEW dbo.vwRoomEquipment AS
    SELECT
        r.intRoomID,
        r.nvcRoomName,
        r.intCapacity,
        eq.intEquipmentID,
        eq.nvcEquipmentName,
        eq.nvcEquipmentType,
        eq.nvcEquipmentStatus,
        eq.dEquipmentPurchaseDate
    FROM        dbo.tblRoom             r
    INNER JOIN  dbo.tblRoomEquipment    re  ON  re.intRoomID        = r.intRoomID
    INNER JOIN  dbo.tblEquipment        eq  ON  eq.intEquipmentID   = re.intEquipmentID;
GO

------------------------------------------------
-- vwComputerComponents
-- Displays the effective hardware configuration for each computer,
-- merging model defaults with any per-instance overrides
------------------------------------------------
CREATE VIEW dbo.vwComputerComponents AS
    SELECT
        comp.intComputerID,
        comp.nvcComputerHostname,
        cm.nvcModelName,
        cmp.nvcComponentName,
        cmp.nvcComponentType,
        cmp.nvcManufacturer,
        cmp.nvcModel,
        -- override takes precedence over model default
        ISNULL(ov.intQuantity, md.intQuantity)  AS intEffectiveQuantity,
        CASE
            WHEN ov.intComputerID IS NOT NULL THEN 'Override'
            ELSE 'Default'
        END                                     AS nvcQuantitySource
    FROM        dbo.tblComputer                 comp
    INNER JOIN  dbo.tblComputerModel            cm  ON  cm.intModelID       = comp.intModelID
    INNER JOIN  dbo.tblModelComponentDefault    md  ON  md.intModelID       = comp.intModelID
    INNER JOIN  dbo.tblComponent                cmp ON  cmp.intComponentID  = md.intComponentID
    LEFT JOIN   dbo.tblComputerComponentOverride ov ON  ov.intComputerID    = comp.intComputerID
                                                   AND  ov.intComponentID   = md.intComponentID;
GO