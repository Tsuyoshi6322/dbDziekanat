USE DB_Dziekanat;
GO

------------------------------------------------
--  tblSchedule Triggers

------------------------------------------------
-- trg_RoomConflict
-- Prevents two classes from being assigned
-- to the same room at the same day/time slot
------------------------------------------------
CREATE TRIGGER trg_RoomConflict
ON dbo.tblSchedule
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM        dbo.tblSchedule s
        INNER JOIN  inserted        i
            ON  s.intRoomID      = i.intRoomID
            AND s.intDayOfWeekID = i.intDayOfWeekID
            AND s.intTimeSlotID  = i.intTimeSlotID
            AND s.intScheduleID <> i.intScheduleID
    )
    BEGIN
        RAISERROR ('Room conflict: this room is already booked for this day and time slot.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

------------------------------------------------
-- trg_LecturerScheduleConflict
-- Prevents a lecturer from being assigned
-- to two classes at the same day/time slot
------------------------------------------------
CREATE TRIGGER trg_LecturerScheduleConflict
ON dbo.tblSchedule
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM        inserted                i
        INNER JOIN  dbo.tblClassLecturer    cl  ON  cl.intClassID       = i.intClassID
        INNER JOIN  dbo.tblSchedule         s   ON  s.intDayOfWeekID    = i.intDayOfWeekID
                                                AND s.intTimeSlotID     = i.intTimeSlotID
                                                AND s.intScheduleID    <> i.intScheduleID
        INNER JOIN  dbo.tblClassLecturer    cl2 ON  cl2.intClassID      = s.intClassID
                                                AND cl2.intLecturerID   = cl.intLecturerID
    )
    BEGIN
        RAISERROR ('Lecturer conflict: this lecturer is already assigned to another class at this day and time slot.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

------------------------------------------------
-- trg_GroupScheduleConflict
-- Prevents a student group from having
-- two overlapping classes at the same day/time slot
------------------------------------------------

CREATE TRIGGER trg_GroupScheduleConflict
ON dbo.tblSchedule
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM        inserted                i
        INNER JOIN  dbo.tblClass            c   ON  c.intClassID        = i.intClassID
        INNER JOIN  dbo.tblCourseEdition    ce  ON  ce.intCourseEditionID = c.intCourseEditionID
        INNER JOIN  dbo.tblSchedule         s   ON  s.intDayOfWeekID    = i.intDayOfWeekID
                                                AND s.intTimeSlotID     = i.intTimeSlotID
                                                AND s.intScheduleID    <> i.intScheduleID
        INNER JOIN  dbo.tblClass            c2  ON  c2.intClassID       = s.intClassID
        INNER JOIN  dbo.tblCourseEdition    ce2 ON  ce2.intCourseEditionID = c2.intCourseEditionID
                                                AND ce2.intGroupID      = ce.intGroupID
    )
    BEGIN
        RAISERROR ('Group conflict: this student group already has a class scheduled at this day and time slot.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

------------------------------------------------
--  tblStudentEnrollment Triggers

------------------------------------------------
-- trg_MaxStudentsReached
-- Prevents enrollment into a class that
-- has already reached its maximum student capacity
------------------------------------------------
CREATE TRIGGER trg_MaxStudentsReached
ON dbo.tblStudentEnrollment
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM        inserted                i
        INNER JOIN  dbo.tblClass            c   ON  c.intCourseEditionID    = i.intCourseEditionID
        WHERE       c.intClassMaxStudents   IS NOT NULL
        AND (
            SELECT  COUNT(*)
            FROM    dbo.tblStudentEnrollment se
            WHERE   se.intCourseEditionID = i.intCourseEditionID
        ) > c.intClassMaxStudents
    )
    BEGIN
        RAISERROR ('Enrollment rejected: this class has reached its maximum student capacity.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

------------------------------------------------
-- trg_DuplicatePassedCourse
-- Prevents a student from enrolling into
-- a course they have already passed in a previous semester
------------------------------------------------
CREATE TRIGGER trg_DuplicatePassedCourse
ON dbo.tblStudentEnrollment
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM        inserted                        i

        -- course being enrolled into
        INNER JOIN  dbo.tblCourseEdition            ce_new  ON  ce_new.intCourseEditionID  = i.intCourseEditionID

        -- previous enrollments of the same student
        INNER JOIN  dbo.tblStudentEnrollment        se_old  ON  se_old.intStudentID        = i.intStudentID
                                                            AND se_old.intEnrollmentID     <> i.intEnrollmentID

        -- previous edition of the same course
        INNER JOIN  dbo.tblCourseEdition            ce_old  ON  ce_old.intCourseEditionID  = se_old.intCourseEditionID
                                                            AND ce_old.intCourseID         = ce_new.intCourseID

        -- must be a different (earlier) semester
        INNER JOIN  dbo.tblSemester                 s_old   ON  s_old.intSemesterID        = ce_old.intSemesterID
        INNER JOIN  dbo.tblSemester                 s_new   ON  s_new.intSemesterID        = ce_new.intSemesterID
        WHERE       s_old.dStartDate < s_new.dStartDate

        -- student must have received a passing grade in ALL components
        AND NOT EXISTS (
            SELECT 1
            FROM        dbo.tblCourseEditionGradeComponent  gc
            LEFT JOIN   dbo.tblGrade                        g
                ON  g.intComponentID  = gc.intComponentID
                AND g.intEnrollmentID = se_old.intEnrollmentID
            WHERE   gc.intCourseEditionID = ce_old.intCourseEditionID
            AND     (g.dcGradeValue IS NULL OR g.dcGradeValue < 3.0)
        )
    )
    BEGIN
        RAISERROR ('Enrollment rejected: student has already passed this course in a previous semester.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

------------------------------------------------
--  tblGrade Triggers

------------------------------------------------
-- trg_GradeExceedsComponentMaximum
-- Prevents a grade (as a point score) from
-- exceeding the maximum value defined for that component
------------------------------------------------

CREATE TRIGGER trg_GradeExceedsComponentMaximum
ON dbo.tblGrade
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM        inserted                            i
        INNER JOIN  dbo.tblCourseEditionGradeComponent  gc  ON  gc.intComponentID = i.intComponentID
        WHERE       i.dcGradeValue > gc.dcMaxValue
    )
    BEGIN
        RAISERROR ('Grade rejected: grade value exceeds the maximum allowed for this component.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

------------------------------------------------
-- trg_FinalCourseStatus
-- After every grade insert/update, recalculates
-- whether the student has passed the course edition
-- and writes the result to tblEnrollmentResult
--
-- Requires: tblEnrollmentResult:

CREATE TABLE dbo.tblEnrollmentResult (
    intEnrollmentID     INT             NOT NULL,
    bPassed             BIT             NOT NULL,
    dcFinalAverage      DECIMAL(5,2)    NULL,
    dtCalculatedAt      DATETIME2       NOT NULL
        CONSTRAINT DF_tblEnrollmentResult_CalculatedAt DEFAULT GETDATE(),

    CONSTRAINT PK_tblEnrollmentResult
        PRIMARY KEY (intEnrollmentID),

    CONSTRAINT FK_EnrollmentResult_Enrollment
        FOREIGN KEY (intEnrollmentID)
        REFERENCES  dbo.tblStudentEnrollment(intEnrollmentID)
        ON DELETE CASCADE
);
GO
------------------------------------------------
CREATE TRIGGER trg_FinalCourseStatus
ON dbo.tblGrade
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Recalculate result for every enrollment touched by this batch
    WITH cteResult AS (
        SELECT
            g.intEnrollmentID,

            -- passed = every component has a grade >= 3.0
            CASE WHEN COUNT(gc.intComponentID) = SUM(
                CASE WHEN g2.dcGradeValue >= 3.0 THEN 1 ELSE 0 END
            ) THEN 1 ELSE 0 END                         AS bPassed,

            AVG(g2.dcGradeValue)                        AS dcFinalAverage

        FROM        inserted                            i
        INNER JOIN  dbo.tblGrade                        g   ON  g.intEnrollmentID   = i.intEnrollmentID
        INNER JOIN  dbo.tblStudentEnrollment            se  ON  se.intEnrollmentID  = g.intEnrollmentID
        INNER JOIN  dbo.tblCourseEditionGradeComponent  gc  ON  gc.intCourseEditionID = se.intCourseEditionID
        LEFT JOIN   dbo.tblGrade                        g2
            ON  g2.intComponentID   = gc.intComponentID
            AND g2.intEnrollmentID  = g.intEnrollmentID
        GROUP BY    g.intEnrollmentID
    )
    MERGE dbo.tblEnrollmentResult   AS target
    USING cteResult                 AS source
        ON target.intEnrollmentID   = source.intEnrollmentID
    WHEN MATCHED THEN
        UPDATE SET
            bPassed             = source.bPassed,
            dcFinalAverage      = source.dcFinalAverage,
            dtCalculatedAt      = GETDATE()
    WHEN NOT MATCHED THEN
        INSERT (intEnrollmentID, bPassed, dcFinalAverage, dtCalculatedAt)
        VALUES (source.intEnrollmentID, source.bPassed, source.dcFinalAverage, GETDATE());
END;
GO

------------------------------------------------
--  tblPayment Triggers

------------------------------------------------
-- trg_PaymentAudit
-- Logs all inserts, updates, and deletes
-- on tblPayment into tblPaymentAuditLog
--
-- Requires: tblPaymentAuditLog:

CREATE TABLE dbo.tblPaymentAuditLog (
    intAuditID      INT IDENTITY(1,1)   NOT NULL,
    intPaymentID    INT                 NOT NULL,
    nvcAction       NVARCHAR(10)        NOT NULL,   -- INSERT / UPDATE / DELETE
    intStudentID    INT                 NULL,
    dcAmount        DECIMAL(10,2)       NULL,
    dPaymentDate    DATE                NULL,
    dtAuditedAt     DATETIME2           NOT NULL
        CONSTRAINT DF_tblPaymentAuditLog_AuditedAt DEFAULT GETDATE(),

    CONSTRAINT PK_tblPaymentAuditLog PRIMARY KEY (intAuditID)
);
GO
------------------------------------------------
CREATE TRIGGER trg_PaymentAudit
ON dbo.tblPayment
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Log deleted / pre-update rows
    INSERT INTO dbo.tblPaymentAuditLog (intPaymentID, nvcAction, intStudentID, dcAmount, dPaymentDate, dtAuditedAt)
    SELECT
        intPaymentID,
        CASE WHEN EXISTS (SELECT 1 FROM inserted) THEN 'UPDATE' ELSE 'DELETE' END,
        intStudentID,
        dcAmount,
        dPaymentDate,
        GETDATE()
    FROM deleted;

    -- Log inserted / post-update rows
    INSERT INTO dbo.tblPaymentAuditLog (intPaymentID, nvcAction, intStudentID, dcAmount, dPaymentDate, dtAuditedAt)
    SELECT
        intPaymentID,
        CASE WHEN EXISTS (SELECT 1 FROM deleted) THEN 'UPDATE' ELSE 'INSERT' END,
        intStudentID,
        dcAmount,
        dPaymentDate,
        GETDATE()
    FROM inserted;
END;
GO

------------------------------------------------
--  tblSemester Triggers

------------------------------------------------
-- trg_SemesterDateOverlap
-- Prevents a new semester from having a date range
-- that overlaps with an existing semester in the same academic year
------------------------------------------------
CREATE TRIGGER trg_SemesterDateOverlap
ON dbo.tblSemester
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM        inserted        i
        INNER JOIN  dbo.tblSemester s    ON  s.intAcademicYearID  = i.intAcademicYearID
                                         AND s.intSemesterID     <> i.intSemesterID
        WHERE       s.dStartDate <  i.dEndDate
        AND         s.dEndDate   >  i.dStartDate
    )
    BEGIN
        RAISERROR ('Semester conflict: date range overlaps with an existing semester in this academic year.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO
------------------------------------------------
--  tblTimeSlot Triggers

------------------------------------------------
-- trg_TimeSlotOverlap
-- Prevents a new time slot from partially or
-- fully overlapping an existing time slot
------------------------------------------------
CREATE TRIGGER trg_TimeSlotOverlap
ON dbo.tblTimeSlot
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM        inserted        i
        INNER JOIN  dbo.tblTimeSlot ts  ON  ts.intTimeSlotID <> i.intTimeSlotID
        WHERE       ts.tStartTime <  i.tEndTime
        AND         ts.tEndTime   >  i.tStartTime
    )
    BEGIN
        RAISERROR ('Time slot conflict: this time slot overlaps with an existing time slot.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

------------------------------------------------
--  tblPersonStudent Triggers

------------------------------------------------
-- trg_GenerateStudentEmail
-- Automatically generates an institutional email
-- for a new student based on their index number:
-- s<index>@university.edu
------------------------------------------------
CREATE TRIGGER trg_GenerateStudentEmail
ON dbo.tblPersonStudent
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE  dbo.tblPersonStudent
    SET     nvcStudentEmail = LOWER('s' + i.nvcStudentIndex + '@university.edu')
    FROM    dbo.tblPersonStudent    ps
    INNER JOIN inserted             i   ON i.intStudentID = ps.intStudentID;
END;
GO

------------------------------------------------
-- trg_StudentStatusCleanup
-- When a student's status is set to inactive (bStatus = 0),
-- removes all future schedule assignments for their enrolled classes
------------------------------------------------
CREATE TRIGGER trg_StudentStatusCleanup
ON dbo.tblPerson
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(bStatus)
    BEGIN
        DELETE  sch
        FROM    dbo.tblSchedule             sch
        INNER JOIN  dbo.tblClass            c   ON  c.intClassID            = sch.intClassID
        INNER JOIN  dbo.tblStudentEnrollment se  ON  se.intCourseEditionID   = c.intCourseEditionID
        INNER JOIN  dbo.tblPersonStudent    ps  ON  ps.intStudentID         = se.intStudentID
        INNER JOIN  inserted                i   ON  i.intPersonID           = ps.intPersonID
        WHERE       i.bStatus = 0;
    END
END;
GO

------------------------------------------------
--  tblEquipment / tblComputer Triggers

------------------------------------------------
-- trg_ComputerRequiresComponents
-- After a computer is inserted, verifies that
-- its model has at least CPU, RAM, and Storage
-- defined in tblModelComponentDefault
------------------------------------------------
CREATE TRIGGER trg_ComputerRequiresComponents
ON dbo.tblComputer
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM    inserted i
        WHERE   NOT EXISTS (
            SELECT 1
            FROM    dbo.tblModelComponentDefault    mcd
            INNER JOIN  dbo.tblComponent            c   ON  c.intComponentID    = mcd.intComponentID
            WHERE   mcd.intModelID          = i.intModelID
            AND     c.nvcComponentType      = 'CPU'
        )
        OR NOT EXISTS (
            SELECT 1
            FROM    dbo.tblModelComponentDefault    mcd
            INNER JOIN  dbo.tblComponent            c   ON  c.intComponentID    = mcd.intComponentID
            WHERE   mcd.intModelID          = i.intModelID
            AND     c.nvcComponentType      = 'RAM'
        )
        OR NOT EXISTS (
            SELECT 1
            FROM    dbo.tblModelComponentDefault    mcd
            INNER JOIN  dbo.tblComponent            c   ON  c.intComponentID    = mcd.intComponentID
            WHERE   mcd.intModelID          = i.intModelID
            AND     c.nvcComponentType      = 'Storage'
        )
    )
    BEGIN
        RAISERROR ('Computer rejected: model must have at least CPU, RAM, and Storage defined in component defaults.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO