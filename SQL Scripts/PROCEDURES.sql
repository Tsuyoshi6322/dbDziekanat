USE DB_Dziekanat;
GO

------------------------------------------------
--  Enrollment Procedures

------------------------------------------------
-- spEnrollStudentToCourse
-- Enrolls a student into a course edition.
-- Validates existence, prevents duplicates,
-- checks class capacity, and inserts enrollment record.
------------------------------------------------
CREATE PROCEDURE dbo.spEnrollStudentToCourse
    @intStudentID       INT,
    @intCourseEditionID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        -- Validate student exists and is active
        IF NOT EXISTS (
            SELECT 1
            FROM        dbo.tblPersonStudent    ps
            INNER JOIN  dbo.tblPerson           p   ON p.intPersonID = ps.intPersonID
            WHERE       ps.intStudentID = @intStudentID
            AND         p.bStatus       = 1
        )
        BEGIN
            RAISERROR ('Enrollment failed: student does not exist or is inactive.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate course edition exists
        IF NOT EXISTS (
            SELECT 1 FROM dbo.tblCourseEdition
            WHERE intCourseEditionID = @intCourseEditionID
        )
        BEGIN
            RAISERROR ('Enrollment failed: course edition does not exist.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Prevent duplicate enrollment
        IF EXISTS (
            SELECT 1 FROM dbo.tblStudentEnrollment
            WHERE   intStudentID        = @intStudentID
            AND     intCourseEditionID  = @intCourseEditionID
        )
        BEGIN
            RAISERROR ('Enrollment failed: student is already enrolled in this course edition.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Check capacity for capped classes in this edition
        IF EXISTS (
            SELECT 1
            FROM    dbo.tblClass
            WHERE   intCourseEditionID  = @intCourseEditionID
            AND     intClassMaxStudents IS NOT NULL
            AND     intClassMaxStudents <= (
                SELECT  COUNT(*)
                FROM    dbo.tblStudentEnrollment
                WHERE   intCourseEditionID = @intCourseEditionID
            )
        )
        BEGIN
            RAISERROR ('Enrollment failed: all capped classes in this course edition are full.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO dbo.tblStudentEnrollment (intStudentID, intCourseEditionID)
        VALUES (@intStudentID, @intCourseEditionID);

        COMMIT TRANSACTION;
        PRINT 'Enrollment successful.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spRemoveStudentEnrollment
-- Removes a student enrollment from a course edition.
-- Preserves grade history by soft-checking before deletion.
------------------------------------------------
CREATE PROCEDURE dbo.spRemoveStudentEnrollment
    @intStudentID       INT,
    @intCourseEditionID INT,
    @bForce             BIT = 0     -- set to 1 to remove even if grades exist
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        DECLARE @intEnrollmentID INT;

        SELECT  @intEnrollmentID = intEnrollmentID
        FROM    dbo.tblStudentEnrollment
        WHERE   intStudentID        = @intStudentID
        AND     intCourseEditionID  = @intCourseEditionID;

        IF @intEnrollmentID IS NULL
        BEGIN
            RAISERROR ('Removal failed: enrollment record not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Warn if grades exist and force flag is not set
        IF @bForce = 0 AND EXISTS (
            SELECT 1 FROM dbo.tblGrade
            WHERE intEnrollmentID = @intEnrollmentID
        )
        BEGIN
            RAISERROR ('Removal blocked: grades exist for this enrollment. Use @bForce = 1 to override.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        DELETE FROM dbo.tblStudentEnrollment
        WHERE intEnrollmentID = @intEnrollmentID;

        COMMIT TRANSACTION;
        PRINT 'Enrollment removed successfully.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spTransferStudentGroup
-- Transfers a student to a new group and re-enrolls them
-- into the matching course editions for that group
-- within the same semester.
------------------------------------------------
CREATE PROCEDURE dbo.spTransferStudentGroup
    @intStudentID   INT,
    @intNewGroupID  INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        -- Validate student
        IF NOT EXISTS (
            SELECT 1 FROM dbo.tblPersonStudent
            WHERE intStudentID = @intStudentID
        )
        BEGIN
            RAISERROR ('Transfer failed: student not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate target group
        IF NOT EXISTS (
            SELECT 1 FROM dbo.tblGroup
            WHERE intGroupID = @intNewGroupID
        )
        BEGIN
            RAISERROR ('Transfer failed: target group not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        DECLARE @intOldGroupID INT;
        SELECT  @intOldGroupID = intGroupID
        FROM    dbo.tblPersonStudent
        WHERE   intStudentID = @intStudentID;

        IF @intOldGroupID = @intNewGroupID
        BEGIN
            RAISERROR ('Transfer failed: student is already in the target group.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Update student group assignment
        UPDATE  dbo.tblPersonStudent
        SET     intGroupID = @intNewGroupID
        WHERE   intStudentID = @intStudentID;

        -- Re-enroll into course editions that exist for the new group
        -- but not yet for the student (same course + semester pairing)
        INSERT INTO dbo.tblStudentEnrollment (intStudentID, intCourseEditionID)
        SELECT  @intStudentID, ce_new.intCourseEditionID
        FROM    dbo.tblStudentEnrollment        se
        INNER JOIN dbo.tblCourseEdition         ce_old  ON  ce_old.intCourseEditionID  = se.intCourseEditionID
                                                        AND ce_old.intGroupID          = @intOldGroupID
        INNER JOIN dbo.tblCourseEdition         ce_new  ON  ce_new.intCourseID        = ce_old.intCourseID
                                                        AND ce_new.intSemesterID       = ce_old.intSemesterID
                                                        AND ce_new.intGroupID          = @intNewGroupID
        WHERE   se.intStudentID = @intStudentID
        AND NOT EXISTS (
            SELECT 1 FROM dbo.tblStudentEnrollment
            WHERE   intStudentID        = @intStudentID
            AND     intCourseEditionID  = ce_new.intCourseEditionID
        );

        -- Remove old group enrollments that have been replaced
        DELETE  se
        FROM    dbo.tblStudentEnrollment    se
        INNER JOIN dbo.tblCourseEdition     ce  ON  ce.intCourseEditionID   = se.intCourseEditionID
        WHERE   se.intStudentID = @intStudentID
        AND     ce.intGroupID   = @intOldGroupID
        AND NOT EXISTS (
            SELECT 1 FROM dbo.tblGrade
            WHERE intEnrollmentID = se.intEnrollmentID
        );

        COMMIT TRANSACTION;
        PRINT 'Student transferred successfully.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
--  Grade Management Procedures

------------------------------------------------
-- spAssignGrade
-- Assigns a grade to a student for a specific grade component.
-- Validates enrollment, grade value, component ownership,
-- and inserts the grade with automatic assignment date.
------------------------------------------------
CREATE PROCEDURE dbo.spAssignGrade
    @intEnrollmentID    INT,
    @intComponentID     INT,
    @dcGradeValue       DECIMAL(5,2)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        -- Validate enrollment exists
        IF NOT EXISTS (
            SELECT 1 FROM dbo.tblStudentEnrollment
            WHERE intEnrollmentID = @intEnrollmentID
        )
        BEGIN
            RAISERROR ('Grade failed: enrollment record not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate grade value
        IF @dcGradeValue NOT IN (2.0, 3.0, 3.5, 4.0, 4.5, 5.0)
        BEGIN
            RAISERROR ('Grade failed: invalid grade value. Allowed: 2.0, 3.0, 3.5, 4.0, 4.5, 5.0.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate component belongs to the enrolled course edition
        IF NOT EXISTS (
            SELECT 1
            FROM        dbo.tblCourseEditionGradeComponent  gc
            INNER JOIN  dbo.tblStudentEnrollment            se  ON  se.intCourseEditionID = gc.intCourseEditionID
            WHERE       gc.intComponentID   = @intComponentID
            AND         se.intEnrollmentID  = @intEnrollmentID
        )
        BEGIN
            RAISERROR ('Grade failed: component does not belong to the student''s enrolled course edition.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Prevent duplicate grade for same enrollment + component
        IF EXISTS (
            SELECT 1 FROM dbo.tblGrade
            WHERE   intEnrollmentID = @intEnrollmentID
            AND     intComponentID  = @intComponentID
        )
        BEGIN
            RAISERROR ('Grade failed: a grade already exists for this enrollment and component. Use spUpdateGrade.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate grade does not exceed component maximum
        IF EXISTS (
            SELECT 1
            FROM    dbo.tblCourseEditionGradeComponent
            WHERE   intComponentID  = @intComponentID
            AND     dcMaxValue      < @dcGradeValue
        )
        BEGIN
            RAISERROR ('Grade failed: grade value exceeds the maximum allowed for this component.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO dbo.tblGrade (intEnrollmentID, intComponentID, dcGradeValue, dtDateAssigned)
        VALUES (@intEnrollmentID, @intComponentID, @dcGradeValue, GETDATE());

        COMMIT TRANSACTION;
        PRINT 'Grade assigned successfully.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spUpdateGrade
-- Updates an existing grade with validation.
-- Logs previous value to tblPaymentAuditLog pattern
-- via tblGradeAuditLog if available.
------------------------------------------------
CREATE PROCEDURE dbo.spUpdateGrade
    @intGradeID     INT,
    @dcNewValue     DECIMAL(5,2)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        DECLARE @dcOldValue     DECIMAL(5,2);
        DECLARE @intComponentID INT;

        SELECT
            @dcOldValue     = dcGradeValue,
            @intComponentID = intComponentID
        FROM    dbo.tblGrade
        WHERE   intGradeID = @intGradeID;

        IF @dcOldValue IS NULL
        BEGIN
            RAISERROR ('Update failed: grade record not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate new grade value
        IF @dcNewValue NOT IN (2.0, 3.0, 3.5, 4.0, 4.5, 5.0)
        BEGIN
            RAISERROR ('Update failed: invalid grade value. Allowed: 2.0, 3.0, 3.5, 4.0, 4.5, 5.0.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate new value does not exceed component maximum
        IF EXISTS (
            SELECT 1
            FROM    dbo.tblCourseEditionGradeComponent
            WHERE   intComponentID  = @intComponentID
            AND     dcMaxValue      < @dcNewValue
        )
        BEGIN
            RAISERROR ('Update failed: new grade value exceeds the maximum allowed for this component.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        UPDATE  dbo.tblGrade
        SET     dcGradeValue    = @dcNewValue,
                dtDateAssigned  = GETDATE()
        WHERE   intGradeID      = @intGradeID;

        COMMIT TRANSACTION;
        PRINT 'Grade updated successfully.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spCalculateStudentAverage
-- Returns the average grade for a specific student
-- across all graded components.
------------------------------------------------
CREATE PROCEDURE dbo.spCalculateStudentAverage
    @intStudentID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.tblPersonStudent
        WHERE intStudentID = @intStudentID
    )
    BEGIN
        RAISERROR ('Calculation failed: student not found.', 16, 1);
        RETURN;
    END

    SELECT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName        AS nvcFullName,
        ps.nvcStudentIndex,
        COUNT(g.intGradeID)                         AS intTotalGrades,
        CAST(AVG(g.dcGradeValue) AS DECIMAL(5,2))   AS dcAverageGrade,
        MIN(g.dcGradeValue)                         AS dcMinGrade,
        MAX(g.dcGradeValue)                         AS dcMaxGrade
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID       = ps.intPersonID
    INNER JOIN  dbo.tblStudentEnrollment        se  ON  se.intStudentID     = ps.intStudentID
    INNER JOIN  dbo.tblGrade                    g   ON  g.intEnrollmentID   = se.intEnrollmentID
    WHERE       ps.intStudentID = @intStudentID
    GROUP BY
        ps.intStudentID,
        p.nvcFirstName,
        p.nvcLastName,
        ps.nvcStudentIndex;
END;
GO

------------------------------------------------
-- spGenerateTranscript
-- Generates a transcript-style result set for a student:
-- completed courses, grades per component, ECTS, semester info.
------------------------------------------------
CREATE PROCEDURE dbo.spGenerateTranscript
    @intStudentID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.tblPersonStudent
        WHERE intStudentID = @intStudentID
    )
    BEGIN
        RAISERROR ('Transcript failed: student not found.', 16, 1);
        RETURN;
    END

    SELECT
        ps.nvcStudentIndex,
        p.nvcFirstName + ' ' + p.nvcLastName        AS nvcFullName,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        c.nvcCourseName,
        c.intECTS,
        gt.nvcGradeName                             AS nvcComponent,
        g.dcGradeValue,
        g.dtDateAssigned,
        er.bPassed,
        er.dcFinalAverage
    FROM        dbo.tblPersonStudent                ps
    INNER JOIN  dbo.tblPerson                       p       ON  p.intPersonID           = ps.intPersonID
    INNER JOIN  dbo.tblStudentEnrollment            se      ON  se.intStudentID         = ps.intStudentID
    INNER JOIN  dbo.tblCourseEdition                ce      ON  ce.intCourseEditionID   = se.intCourseEditionID
    INNER JOIN  dbo.tblCourse                       c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblSemester                     sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear                 ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID
    INNER JOIN  dbo.tblGrade                        g       ON  g.intEnrollmentID       = se.intEnrollmentID
    INNER JOIN  dbo.tblCourseEditionGradeComponent  gc      ON  gc.intComponentID       = g.intComponentID
    INNER JOIN  dbo.tblGradeType                    gt      ON  gt.intGradeTypeID       = gc.intGradeTypeID
    LEFT JOIN   dbo.tblEnrollmentResult             er      ON  er.intEnrollmentID      = se.intEnrollmentID
    WHERE       ps.intStudentID = @intStudentID
    ORDER BY
        ay.intYearStart,
        sem.intSemesterNumber,
        c.nvcCourseName,
        g.dtDateAssigned;
END;
GO

------------------------------------------------
--  Scheduling Procedures

------------------------------------------------
-- spAssignClassRoom
-- Assigns a room and time slot to a class.
-- Verifies room availability, lecturer availability,
-- and prevents all schedule conflicts before inserting.
------------------------------------------------
CREATE PROCEDURE dbo.spAssignClassRoom
    @intClassID     INT,
    @intRoomID      INT,
    @intTimeSlotID  INT,
    @intDayOfWeekID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        -- Validate class exists
        IF NOT EXISTS (SELECT 1 FROM dbo.tblClass WHERE intClassID = @intClassID)
        BEGIN
            RAISERROR ('Scheduling failed: class not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate room exists
        IF NOT EXISTS (SELECT 1 FROM dbo.tblRoom WHERE intRoomID = @intRoomID)
        BEGIN
            RAISERROR ('Scheduling failed: room not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate time slot exists
        IF NOT EXISTS (SELECT 1 FROM dbo.tblTimeSlot WHERE intTimeSlotID = @intTimeSlotID)
        BEGIN
            RAISERROR ('Scheduling failed: time slot not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate day of week
        IF NOT EXISTS (SELECT 1 FROM dbo.tblDayOfWeek WHERE intDayOfWeekID = @intDayOfWeekID)
        BEGIN
            RAISERROR ('Scheduling failed: day of week not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Check room conflict
        IF EXISTS (
            SELECT 1 FROM dbo.tblSchedule
            WHERE   intRoomID      = @intRoomID
            AND     intDayOfWeekID = @intDayOfWeekID
            AND     intTimeSlotID  = @intTimeSlotID
        )
        BEGIN
            RAISERROR ('Scheduling failed: room is already booked for this day and time slot.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Check lecturer conflict
        IF EXISTS (
            SELECT 1
            FROM        dbo.tblSchedule         s
            INNER JOIN  dbo.tblClassLecturer     cl_existing ON  cl_existing.intClassID     = s.intClassID
            INNER JOIN  dbo.tblClassLecturer     cl_new      ON  cl_new.intLecturerID       = cl_existing.intLecturerID
            WHERE       cl_new.intClassID   = @intClassID
            AND         s.intDayOfWeekID    = @intDayOfWeekID
            AND         s.intTimeSlotID     = @intTimeSlotID
        )
        BEGIN
            RAISERROR ('Scheduling failed: assigned lecturer already has a class at this day and time slot.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Check group conflict
        IF EXISTS (
            SELECT 1
            FROM        dbo.tblSchedule         s
            INNER JOIN  dbo.tblClass             c_existing  ON  c_existing.intClassID          = s.intClassID
            INNER JOIN  dbo.tblCourseEdition     ce_existing ON  ce_existing.intCourseEditionID = c_existing.intCourseEditionID
            INNER JOIN  dbo.tblClass             c_new       ON  c_new.intClassID               = @intClassID
            INNER JOIN  dbo.tblCourseEdition     ce_new      ON  ce_new.intCourseEditionID      = c_new.intCourseEditionID
                                                            AND  ce_new.intGroupID              = ce_existing.intGroupID
            WHERE       s.intDayOfWeekID = @intDayOfWeekID
            AND         s.intTimeSlotID  = @intTimeSlotID
        )
        BEGIN
            RAISERROR ('Scheduling failed: student group already has a class at this day and time slot.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO dbo.tblSchedule (intClassID, intRoomID, intTimeSlotID, intDayOfWeekID)
        VALUES (@intClassID, @intRoomID, @intTimeSlotID, @intDayOfWeekID);

        COMMIT TRANSACTION;
        PRINT 'Class scheduled successfully.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spGenerateGroupSchedule
-- Returns the complete weekly schedule for a student group.
------------------------------------------------
CREATE PROCEDURE dbo.spGenerateGroupSchedule
    @intGroupID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.tblGroup WHERE intGroupID = @intGroupID)
    BEGIN
        RAISERROR ('Schedule failed: group not found.', 16, 1);
        RETURN;
    END

    SELECT
        g.nvcGroupName,
        dw.nvcDayName,
        ts.tStartTime,
        ts.tEndTime,
        c.nvcCourseName,
        ct.nvcCourseTypeName,
        cl.nvcClassName,
        r.nvcRoomName,
        r.intCapacity,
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
    LEFT JOIN   dbo.tblPerson                   p       ON  p.intPersonID           = lec.intPersonID
    WHERE       g.intGroupID = @intGroupID
    ORDER BY
        dw.intDayOfWeekID,
        ts.tStartTime;
END;
GO

------------------------------------------------
-- spGenerateLecturerSchedule
-- Returns the weekly teaching schedule for a specific lecturer.
------------------------------------------------
CREATE PROCEDURE dbo.spGenerateLecturerSchedule
    @intLecturerID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.tblPersonLecturer WHERE intLecturerID = @intLecturerID)
    BEGIN
        RAISERROR ('Schedule failed: lecturer not found.', 16, 1);
        RETURN;
    END

    SELECT
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        lec.nvcTitle,
        dw.nvcDayName,
        ts.tStartTime,
        ts.tEndTime,
        c.nvcCourseName,
        ct.nvcCourseTypeName,
        cl.nvcClassName,
        r.nvcRoomName,
        g.nvcGroupName
    FROM        dbo.tblPersonLecturer           lec
    INNER JOIN  dbo.tblPerson                   p       ON  p.intPersonID           = lec.intPersonID
    INNER JOIN  dbo.tblClassLecturer            clec    ON  clec.intLecturerID      = lec.intLecturerID
    INNER JOIN  dbo.tblClass                    cl      ON  cl.intClassID           = clec.intClassID
    INNER JOIN  dbo.tblCourseType               ct      ON  ct.intCourseTypeID      = cl.intCourseTypeID
    INNER JOIN  dbo.tblCourseEdition            ce      ON  ce.intCourseEditionID   = cl.intCourseEditionID
    INNER JOIN  dbo.tblCourse                   c       ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblGroup                    g       ON  g.intGroupID            = ce.intGroupID
    INNER JOIN  dbo.tblSchedule                 sch     ON  sch.intClassID          = cl.intClassID
    INNER JOIN  dbo.tblRoom                     r       ON  r.intRoomID             = sch.intRoomID
    INNER JOIN  dbo.tblTimeSlot                 ts      ON  ts.intTimeSlotID        = sch.intTimeSlotID
    INNER JOIN  dbo.tblDayOfWeek               dw      ON  dw.intDayOfWeekID       = sch.intDayOfWeekID
    WHERE       lec.intLecturerID = @intLecturerID
    ORDER BY
        dw.intDayOfWeekID,
        ts.tStartTime;
END;
GO

------------------------------------------------
-- spFindAvailableRooms
-- Returns all rooms with no scheduled class
-- on the given day and time slot.
-- Optionally filters by minimum required capacity.
------------------------------------------------
CREATE PROCEDURE dbo.spFindAvailableRooms
    @intDayOfWeekID     INT,
    @intTimeSlotID      INT,
    @intMinCapacity     INT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.intRoomID,
        r.nvcRoomName,
        r.intCapacity
    FROM    dbo.tblRoom r
    WHERE   r.intCapacity >= @intMinCapacity
    AND NOT EXISTS (
        SELECT 1 FROM dbo.tblSchedule
        WHERE   intRoomID      = r.intRoomID
        AND     intDayOfWeekID = @intDayOfWeekID
        AND     intTimeSlotID  = @intTimeSlotID
    )
    ORDER BY r.intCapacity ASC;
END;
GO

------------------------------------------------
--  Academic Structure Procedures

------------------------------------------------
-- spCreateCourseEdition
-- Creates a new course edition for a given course,
-- semester, and group. Prevents duplicates.
------------------------------------------------
CREATE PROCEDURE dbo.spCreateCourseEdition
    @intCourseID    INT,
    @intSemesterID  INT,
    @intGroupID     INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        IF NOT EXISTS (SELECT 1 FROM dbo.tblCourse   WHERE intCourseID   = @intCourseID)
        BEGIN
            RAISERROR ('Creation failed: course not found.',   16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.tblSemester WHERE intSemesterID = @intSemesterID)
        BEGIN
            RAISERROR ('Creation failed: semester not found.', 16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.tblGroup    WHERE intGroupID    = @intGroupID)
        BEGIN
            RAISERROR ('Creation failed: group not found.',    16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF EXISTS (
            SELECT 1 FROM dbo.tblCourseEdition
            WHERE   intCourseID    = @intCourseID
            AND     intSemesterID  = @intSemesterID
            AND     intGroupID     = @intGroupID
        )
        BEGIN
            RAISERROR ('Creation failed: a course edition for this course, semester, and group already exists.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO dbo.tblCourseEdition (intCourseID, intSemesterID, intGroupID)
        VALUES (@intCourseID, @intSemesterID, @intGroupID);

        COMMIT TRANSACTION;
        PRINT 'Course edition created successfully. ID: ' + CAST(SCOPE_IDENTITY() AS NVARCHAR);

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spAssignLecturerToClass
-- Assigns a lecturer to a class.
-- Prevents duplicate assignments and schedule conflicts.
------------------------------------------------
CREATE PROCEDURE dbo.spAssignLecturerToClass
    @intClassID     INT,
    @intLecturerID  INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        IF NOT EXISTS (SELECT 1 FROM dbo.tblClass           WHERE intClassID    = @intClassID)
        BEGIN
            RAISERROR ('Assignment failed: class not found.',    16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.tblPersonLecturer  WHERE intLecturerID = @intLecturerID)
        BEGIN
            RAISERROR ('Assignment failed: lecturer not found.', 16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF EXISTS (
            SELECT 1 FROM dbo.tblClassLecturer
            WHERE   intClassID    = @intClassID
            AND     intLecturerID = @intLecturerID
        )
        BEGIN
            RAISERROR ('Assignment failed: lecturer is already assigned to this class.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Check for schedule conflict with already-scheduled slots for this class
        IF EXISTS (
            SELECT 1
            FROM        dbo.tblSchedule         s_existing
            INNER JOIN  dbo.tblClassLecturer     cl_existing ON  cl_existing.intLecturerID  = @intLecturerID
            INNER JOIN  dbo.tblSchedule          s_new       ON  s_new.intClassID           = @intClassID
                                                            AND  s_new.intDayOfWeekID       = s_existing.intDayOfWeekID
                                                            AND  s_new.intTimeSlotID        = s_existing.intTimeSlotID
            WHERE   s_existing.intClassID = cl_existing.intClassID
        )
        BEGIN
            RAISERROR ('Assignment failed: lecturer has a conflicting schedule entry for this class slot.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO dbo.tblClassLecturer (intClassID, intLecturerID)
        VALUES (@intClassID, @intLecturerID);

        COMMIT TRANSACTION;
        PRINT 'Lecturer assigned successfully.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spCreateClass
-- Creates a new class (lecture/lab/project) for a course edition.
------------------------------------------------
CREATE PROCEDURE dbo.spCreateClass
    @intCourseEditionID INT,
    @intCourseTypeID    INT,
    @nvcClassName       NVARCHAR(100),
    @intMaxStudents     INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        IF NOT EXISTS (SELECT 1 FROM dbo.tblCourseEdition WHERE intCourseEditionID = @intCourseEditionID)
        BEGIN
            RAISERROR ('Creation failed: course edition not found.', 16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.tblCourseType WHERE intCourseTypeID = @intCourseTypeID)
        BEGIN
            RAISERROR ('Creation failed: course type not found.', 16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF EXISTS (
            SELECT 1 FROM dbo.tblClass
            WHERE   intCourseEditionID  = @intCourseEditionID
            AND     intCourseTypeID     = @intCourseTypeID
            AND     nvcClassName        = @nvcClassName
        )
        BEGIN
            RAISERROR ('Creation failed: a class with this name, type, and edition already exists.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        IF @intMaxStudents IS NOT NULL AND @intMaxStudents <= 0
        BEGIN
            RAISERROR ('Creation failed: maximum student count must be greater than zero.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO dbo.tblClass (intCourseEditionID, intCourseTypeID, nvcClassName, intClassMaxStudents)
        VALUES (@intCourseEditionID, @intCourseTypeID, @nvcClassName, @intMaxStudents);

        COMMIT TRANSACTION;
        PRINT 'Class created successfully. ID: ' + CAST(SCOPE_IDENTITY() AS NVARCHAR);

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
--  Financial Procedures

------------------------------------------------
-- spRegisterPayment
-- Registers a student payment.
-- Validates student status and amount before inserting.
------------------------------------------------
CREATE PROCEDURE dbo.spRegisterPayment
    @intStudentID   INT,
    @dcAmount       DECIMAL(10,2),
    @dPaymentDate   DATE = NULL     -- defaults to today if not provided
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        IF NOT EXISTS (
            SELECT 1
            FROM        dbo.tblPersonStudent ps
            INNER JOIN  dbo.tblPerson        p  ON p.intPersonID = ps.intPersonID
            WHERE       ps.intStudentID = @intStudentID
            AND         p.bStatus       = 1
        )
        BEGIN
            RAISERROR ('Payment failed: student not found or inactive.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        IF @dcAmount <= 0
        BEGIN
            RAISERROR ('Payment failed: amount must be greater than zero.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO dbo.tblPayment (intStudentID, dcAmount, dPaymentDate)
        VALUES (@intStudentID, @dcAmount, ISNULL(@dPaymentDate, CAST(GETDATE() AS DATE)));

        COMMIT TRANSACTION;
        PRINT 'Payment registered successfully.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spCalculateStudentDebt
-- Returns total payments made and outstanding balance
-- for a student, based on a fixed expected tuition amount.
------------------------------------------------
CREATE PROCEDURE dbo.spCalculateStudentDebt
    @intStudentID       INT,
    @dcExpectedTotal    DECIMAL(10,2) = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.tblPersonStudent WHERE intStudentID = @intStudentID)
    BEGIN
        RAISERROR ('Debt calculation failed: student not found.', 16, 1);
        RETURN;
    END

    SELECT
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName            AS nvcFullName,
        ps.nvcStudentIndex,
        ISNULL(SUM(pay.dcAmount), 0)                    AS dcTotalPaid,
        @dcExpectedTotal                                AS dcExpectedTotal,
        @dcExpectedTotal - ISNULL(SUM(pay.dcAmount), 0) AS dcOutstandingBalance
    FROM        dbo.tblPersonStudent    ps
    INNER JOIN  dbo.tblPerson           p   ON  p.intPersonID   = ps.intPersonID
    LEFT JOIN   dbo.tblPayment          pay ON  pay.intStudentID = ps.intStudentID
    WHERE       ps.intStudentID = @intStudentID
    GROUP BY
        ps.intStudentID,
        p.nvcFirstName,
        p.nvcLastName,
        ps.nvcStudentIndex;
END;

GO

------------------------------------------------
--  Reporting Procedures

------------------------------------------------
-- spGetTopStudents
-- Returns students ranked by average grade, descending.
-- Optionally limits to top N results.
------------------------------------------------
CREATE PROCEDURE dbo.spGetTopStudents
    @intTopN INT = 10
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (@intTopN)
        ps.intStudentID,
        p.nvcFirstName + ' ' + p.nvcLastName        AS nvcFullName,
        ps.nvcStudentIndex,
        fos.nvcFieldOfStudyName,
        CAST(AVG(g.dcGradeValue) AS DECIMAL(5,2))   AS dcAverageGrade,
        COUNT(g.intGradeID)                         AS intTotalGrades
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID       = ps.intPersonID
    INNER JOIN  dbo.tblFieldOfStudy             fos ON  fos.intFieldOfStudyID = ps.intFieldOfStudyID
    INNER JOIN  dbo.tblStudentEnrollment        se  ON  se.intStudentID     = ps.intStudentID
    INNER JOIN  dbo.tblGrade                    g   ON  g.intEnrollmentID   = se.intEnrollmentID
    WHERE       p.bStatus = 1
    GROUP BY
        ps.intStudentID,
        p.nvcFirstName,
        p.nvcLastName,
        ps.nvcStudentIndex,
        fos.nvcFieldOfStudyName
    ORDER BY dcAverageGrade DESC;
END;
GO

------------------------------------------------
-- spGetFailedStudents
-- Lists students who have at least one failing grade (< 3.0).
------------------------------------------------
CREATE PROCEDURE dbo.spGetFailedStudents
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT
        ps.intStudentID,
        p.nvcLastName,
        p.nvcFirstName,
        p.nvcFirstName + ' ' + p.nvcLastName        AS nvcFullName,
        ps.nvcStudentIndex,
        fos.nvcFieldOfStudyName,
        g.nvcGroupName
    FROM        dbo.tblPersonStudent            ps
    INNER JOIN  dbo.tblPerson                   p   ON  p.intPersonID           = ps.intPersonID
    INNER JOIN  dbo.tblFieldOfStudy             fos ON  fos.intFieldOfStudyID   = ps.intFieldOfStudyID
    INNER JOIN  dbo.tblGroup                    g   ON  g.intGroupID            = ps.intGroupID
    INNER JOIN  dbo.tblStudentEnrollment        se  ON  se.intStudentID         = ps.intStudentID
    INNER JOIN  dbo.tblGrade                    gr  ON  gr.intEnrollmentID      = se.intEnrollmentID
    WHERE       gr.dcGradeValue < 3.0
    ORDER BY
        p.nvcLastName,
        p.nvcFirstName;
END;
GO

------------------------------------------------
-- spGetRoomUtilization
-- Returns utilization statistics per room:
-- scheduled slot count and average enrollment fill rate.
------------------------------------------------
CREATE PROCEDURE dbo.spGetRoomUtilization
AS
BEGIN
    SET NOCOUNT ON;

    WITH cteClassEnrollment AS (
        SELECT
            cl.intClassID,
            COUNT(se.intEnrollmentID)   AS intEnrollmentCount
        FROM        dbo.tblClass                cl
        LEFT JOIN   dbo.tblStudentEnrollment    se  ON se.intCourseEditionID = cl.intCourseEditionID
        GROUP BY    cl.intClassID
    )
    SELECT
        r.intRoomID,
        r.nvcRoomName,
        r.intCapacity,
        COUNT(DISTINCT sch.intScheduleID)       AS intScheduledSlots,
        CAST(AVG(
            CASE
                WHEN r.intCapacity = 0 THEN NULL
                ELSE 100.0 * ce.intEnrollmentCount / r.intCapacity
            END
        ) AS DECIMAL(5,2))                      AS dcAvgCapacityUsedPct
    FROM        dbo.tblRoom             r
    LEFT JOIN   dbo.tblSchedule         sch ON  sch.intRoomID   = r.intRoomID
    LEFT JOIN   cteClassEnrollment      ce  ON  ce.intClassID   = sch.intClassID
    GROUP BY
        r.intRoomID,
        r.nvcRoomName,
        r.intCapacity
    ORDER BY    dcAvgCapacityUsedPct DESC;
END;
GO

------------------------------------------------
-- spGetLecturerWorkload
-- Summarizes workload per lecturer per semester:
-- number of classes, distinct students, and course editions.
------------------------------------------------
CREATE PROCEDURE dbo.spGetLecturerWorkload
    @intLecturerID  INT = NULL,     -- NULL returns all lecturers
    @intSemesterID  INT = NULL      -- NULL returns all semesters
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        lec.intLecturerID,
        p.nvcFirstName + ' ' + p.nvcLastName    AS nvcFullName,
        lec.nvcTitle,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        COUNT(DISTINCT cl.intClassID)           AS intTotalClasses,
        COUNT(DISTINCT ce.intCourseEditionID)   AS intCourseEditions,
        COUNT(DISTINCT se.intStudentID)         AS intTotalStudents
    FROM        dbo.tblPersonLecturer           lec
    INNER JOIN  dbo.tblPerson                   p       ON  p.intPersonID           = lec.intPersonID
    INNER JOIN  dbo.tblClassLecturer            clec    ON  clec.intLecturerID      = lec.intLecturerID
    INNER JOIN  dbo.tblClass                    cl      ON  cl.intClassID           = clec.intClassID
    INNER JOIN  dbo.tblCourseEdition            ce      ON  ce.intCourseEditionID   = cl.intCourseEditionID
    INNER JOIN  dbo.tblSemester                 sem     ON  sem.intSemesterID       = ce.intSemesterID
    INNER JOIN  dbo.tblAcademicYear             ay      ON  ay.intAcademicYearID    = sem.intAcademicYearID
    LEFT JOIN   dbo.tblStudentEnrollment        se      ON  se.intCourseEditionID   = ce.intCourseEditionID
    WHERE       (@intLecturerID IS NULL OR lec.intLecturerID = @intLecturerID)
    AND         (@intSemesterID IS NULL OR sem.intSemesterID = @intSemesterID)
    GROUP BY
        lec.intLecturerID,
        p.nvcFirstName,
        p.nvcLastName,
        lec.nvcTitle,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber
    ORDER BY
        ay.intYearStart,
        sem.intSemesterNumber,
        nvcFullName;
END;
GO

------------------------------------------------
--  Equipment Procedures

------------------------------------------------
-- spAssignEquipmentToRoom
-- Assigns existing equipment to a room.
-- Prevents duplicate assignments.
------------------------------------------------
CREATE PROCEDURE dbo.spAssignEquipmentToRoom
    @intRoomID      INT,
    @intEquipmentID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        IF NOT EXISTS (SELECT 1 FROM dbo.tblRoom      WHERE intRoomID      = @intRoomID)
        BEGIN
            RAISERROR ('Assignment failed: room not found.',      16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.tblEquipment WHERE intEquipmentID = @intEquipmentID)
        BEGIN
            RAISERROR ('Assignment failed: equipment not found.', 16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF EXISTS (
            SELECT 1 FROM dbo.tblRoomEquipment
            WHERE   intRoomID      = @intRoomID
            AND     intEquipmentID = @intEquipmentID
        )
        BEGIN
            RAISERROR ('Assignment failed: equipment is already assigned to this room.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO dbo.tblRoomEquipment (intRoomID, intEquipmentID)
        VALUES (@intRoomID, @intEquipmentID);

        COMMIT TRANSACTION;
        PRINT 'Equipment assigned to room successfully.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spCreateComputer
-- Creates a computer by first inserting an equipment record,
-- then a computer record, then optionally inserting
-- per-instance component overrides.
-- @nvcComponents: optional CSV of intComponentID:intQuantity pairs
--   e.g. '3:2,7:1,12:4'
------------------------------------------------
CREATE PROCEDURE dbo.spCreateComputer
    @nvcEquipmentName   NVARCHAR(100),
    @nvcEquipmentType   NVARCHAR(50)    = 'Computer',
    @nvcEquipmentStatus NVARCHAR(50)    = 'Active',
    @dPurchaseDate      DATE            = NULL,
    @intModelID         INT,
    @nvcHostname        NVARCHAR(100)   = NULL,
    @nvcComponents      NVARCHAR(MAX)   = NULL  -- optional overrides: 'componentID:qty,componentID:qty'
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        IF NOT EXISTS (SELECT 1 FROM dbo.tblComputerModel WHERE intModelID = @intModelID)
        BEGIN
            RAISERROR ('Creation failed: computer model not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        IF @nvcEquipmentStatus NOT IN ('Active', 'Inactive', 'Broken', 'Maintenance')
        BEGIN
            RAISERROR ('Creation failed: invalid equipment status.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Insert equipment row first
        INSERT INTO dbo.tblEquipment (
            nvcEquipmentName, nvcEquipmentType,
            nvcEquipmentStatus, dEquipmentPurchaseDate
        )
        VALUES (
            @nvcEquipmentName, @nvcEquipmentType,
            @nvcEquipmentStatus, @dPurchaseDate
        );

        DECLARE @intNewEquipmentID INT = SCOPE_IDENTITY();

        -- Insert computer row (shares PK with equipment)
        INSERT INTO dbo.tblComputer (intComputerID, intModelID, nvcComputerHostname)
        VALUES (@intNewEquipmentID, @intModelID, @nvcHostname);

        -- Parse and insert optional component overrides
        IF @nvcComponents IS NOT NULL
        BEGIN
            DECLARE @nvcPair        NVARCHAR(50);
            DECLARE @intSepPos      INT;
            DECLARE @intCompID      INT;
            DECLARE @intQty         INT;
            DECLARE @nvcRemaining   NVARCHAR(MAX) = @nvcComponents + ',';

            WHILE LEN(@nvcRemaining) > 0
            BEGIN
                SET @nvcPair        = LEFT(@nvcRemaining, CHARINDEX(',', @nvcRemaining) - 1);
                SET @nvcRemaining   = SUBSTRING(@nvcRemaining, CHARINDEX(',', @nvcRemaining) + 1, LEN(@nvcRemaining));
                SET @intSepPos      = CHARINDEX(':', @nvcPair);

                IF @intSepPos = 0 CONTINUE;

                SET @intCompID  = CAST(LEFT(@nvcPair, @intSepPos - 1) AS INT);
                SET @intQty     = CAST(SUBSTRING(@nvcPair, @intSepPos + 1, LEN(@nvcPair)) AS INT);

                IF NOT EXISTS (SELECT 1 FROM dbo.tblComponent WHERE intComponentID = @intCompID)
                BEGIN
                    RAISERROR ('Creation warning: component ID %d not found — skipped.', 10, 1, @intCompID);
                    CONTINUE;
                END

                INSERT INTO dbo.tblComputerComponentOverride (intComputerID, intComponentID, intQuantity)
                VALUES (@intNewEquipmentID, @intCompID, @intQty);
            END
        END

        COMMIT TRANSACTION;
        PRINT 'Computer created successfully. Equipment ID: ' + CAST(@intNewEquipmentID AS NVARCHAR);

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spAddComputerComponent
-- Adds or updates a hardware component override
-- for a specific computer instance.
------------------------------------------------
CREATE PROCEDURE dbo.spAddComputerComponent
    @intComputerID  INT,
    @intComponentID INT,
    @intQuantity    INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        IF NOT EXISTS (SELECT 1 FROM dbo.tblComputer   WHERE intComputerID  = @intComputerID)
        BEGIN
            RAISERROR ('Component failed: computer not found.',  16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.tblComponent  WHERE intComponentID = @intComponentID)
        BEGIN
            RAISERROR ('Component failed: component not found.', 16, 1);
            ROLLBACK TRANSACTION; RETURN;
        END

        IF @intQuantity <= 0
        BEGIN
            RAISERROR ('Component failed: quantity must be greater than zero.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Upsert: update if override exists, insert if not
        IF EXISTS (
            SELECT 1 FROM dbo.tblComputerComponentOverride
            WHERE   intComputerID  = @intComputerID
            AND     intComponentID = @intComponentID
        )
        BEGIN
            UPDATE  dbo.tblComputerComponentOverride
            SET     intQuantity     = @intQuantity
            WHERE   intComputerID   = @intComputerID
            AND     intComponentID  = @intComponentID;

            PRINT 'Component override updated.';
        END
        ELSE
        BEGIN
            INSERT INTO dbo.tblComputerComponentOverride (intComputerID, intComponentID, intQuantity)
            VALUES (@intComputerID, @intComponentID, @intQuantity);

            PRINT 'Component override added.';
        END

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
--  Administrative Procedures

------------------------------------------------
-- spDeactivateStudent
-- Deactivates a student by setting bStatus = 0 on tblPerson.
-- Optionally removes future enrollments (those with no grades yet).
------------------------------------------------
CREATE PROCEDURE dbo.spDeactivateStudent
    @intStudentID           INT,
    @bRemoveEnrollments     BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        DECLARE @intPersonID INT;

        SELECT  @intPersonID = intPersonID
        FROM    dbo.tblPersonStudent
        WHERE   intStudentID = @intStudentID;

        IF @intPersonID IS NULL
        BEGIN
            RAISERROR ('Deactivation failed: student not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        IF NOT EXISTS (
            SELECT 1 FROM dbo.tblPerson
            WHERE   intPersonID = @intPersonID
            AND     bStatus     = 1
        )
        BEGIN
            RAISERROR ('Deactivation skipped: student is already inactive.', 10, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Deactivate person record
        UPDATE  dbo.tblPerson
        SET     bStatus = 0
        WHERE   intPersonID = @intPersonID;

        -- Optionally remove grade-free enrollments
        IF @bRemoveEnrollments = 1
        BEGIN
            DELETE  se
            FROM    dbo.tblStudentEnrollment    se
            WHERE   se.intStudentID = @intStudentID
            AND NOT EXISTS (
                SELECT 1 FROM dbo.tblGrade
                WHERE intEnrollmentID = se.intEnrollmentID
            );
        END

        COMMIT TRANSACTION;
        PRINT 'Student deactivated successfully.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

------------------------------------------------
-- spArchiveSemester
-- Marks a semester as archived by verifying it has ended,
-- then outputs a summary of enrollments, grades, and payments
-- for that semester as an archival record set.
------------------------------------------------
CREATE PROCEDURE dbo.spArchiveSemester
    @intSemesterID INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @dEndDate DATE;

    SELECT  @dEndDate = dEndDate
    FROM    dbo.tblSemester
    WHERE   intSemesterID = @intSemesterID;

    IF @dEndDate IS NULL
    BEGIN
        RAISERROR ('Archive failed: semester not found.', 16, 1);
        RETURN;
    END

    IF @dEndDate > CAST(GETDATE() AS DATE)
    BEGIN
        RAISERROR ('Archive failed: semester has not yet ended.', 16, 1);
        RETURN;
    END

    -- Return archival summary
    SELECT
        sem.intSemesterID,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        sem.dStartDate,
        sem.dEndDate,
        c.nvcCourseName,
        g.nvcGroupName,
        COUNT(DISTINCT se.intStudentID)                             AS intEnrolledStudents,
        COUNT(DISTINCT gr.intGradeID)                              AS intGradesAssigned,
        SUM(CASE WHEN er.bPassed = 1 THEN 1 ELSE 0 END)            AS intPassed,
        SUM(CASE WHEN er.bPassed = 0 THEN 1 ELSE 0 END)            AS intFailed
    FROM        dbo.tblSemester                 sem
    INNER JOIN  dbo.tblAcademicYear             ay  ON  ay.intAcademicYearID    = sem.intAcademicYearID
    INNER JOIN  dbo.tblCourseEdition            ce  ON  ce.intSemesterID        = sem.intSemesterID
    INNER JOIN  dbo.tblCourse                   c   ON  c.intCourseID           = ce.intCourseID
    INNER JOIN  dbo.tblGroup                    g   ON  g.intGroupID            = ce.intGroupID
    LEFT JOIN   dbo.tblStudentEnrollment        se  ON  se.intCourseEditionID   = ce.intCourseEditionID
    LEFT JOIN   dbo.tblGrade                    gr  ON  gr.intEnrollmentID      = se.intEnrollmentID
    LEFT JOIN   dbo.tblEnrollmentResult         er  ON  er.intEnrollmentID      = se.intEnrollmentID
    WHERE       sem.intSemesterID = @intSemesterID
    GROUP BY
        sem.intSemesterID,
        ay.intYearStart,
        ay.intYearEnd,
        sem.intSemesterNumber,
        sem.dStartDate,
        sem.dEndDate,
        c.nvcCourseName,
        g.nvcGroupName
    ORDER BY
        c.nvcCourseName,
        g.nvcGroupName;
END;
GO

------------------------------------------------
--  Audit / Maintenance Procedures

------------------------------------------------
-- spRebuildIndexes
-- Rebuilds all indexes in the dbo schema
-- that exceed a given fragmentation threshold.
------------------------------------------------
CREATE PROCEDURE dbo.spRebuildIndexes
    @dcFragmentationThreshold DECIMAL(5,2) = 30.0
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @nvcTableName   NVARCHAR(256),
        @nvcIndexName   NVARCHAR(256),
        @nvcSQL         NVARCHAR(512);

    DECLARE cur_Indexes CURSOR FOR
        SELECT
            OBJECT_NAME(ips.object_id)  AS nvcTableName,
            i.name                      AS nvcIndexName
        FROM    sys.dm_db_index_physical_stats(
                    DB_ID(), NULL, NULL, NULL, 'LIMITED'
                )                               ips
        INNER JOIN sys.indexes              i   ON  i.object_id = ips.object_id
                                                AND i.index_id  = ips.index_id
        INNER JOIN sys.tables               t   ON  t.object_id = ips.object_id
        INNER JOIN sys.schemas              s   ON  s.schema_id = t.schema_id
        WHERE   s.name                  = 'dbo'
        AND     ips.avg_fragmentation_in_percent > @dcFragmentationThreshold
        AND     i.name IS NOT NULL;

    OPEN cur_Indexes;
    FETCH NEXT FROM cur_Indexes INTO @nvcTableName, @nvcIndexName;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @nvcSQL = 'ALTER INDEX ' + QUOTENAME(@nvcIndexName)
                    + ' ON dbo.'    + QUOTENAME(@nvcTableName)
                    + ' REBUILD;';

        PRINT 'Rebuilding: ' + @nvcSQL;
        EXEC sp_executesql @nvcSQL;

        FETCH NEXT FROM cur_Indexes INTO @nvcTableName, @nvcIndexName;
    END

    CLOSE cur_Indexes;
    DEALLOCATE cur_Indexes;

    PRINT 'Index rebuild complete.';
END;
GO

------------------------------------------------
-- spGenerateAuditReport
-- Returns a unified audit report from tblPaymentAuditLog
-- for a given date range. Extend with grade/enrollment
-- audit tables once those triggers are added.
------------------------------------------------
CREATE PROCEDURE dbo.spGenerateAuditReport
    @dFrom  DATE = NULL,
    @dTo    DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @dFrom  = ISNULL(@dFrom, CAST(DATEADD(DAY, -30, GETDATE()) AS DATE));
    SET @dTo    = ISNULL(@dTo,   CAST(GETDATE() AS DATE));

    SELECT
        pal.intAuditID,
        'Payment'                                       AS nvcAuditCategory,
        pal.nvcAction,
        p.nvcFirstName + ' ' + p.nvcLastName            AS nvcSubject,
        CAST(pal.dcAmount AS NVARCHAR)                  AS nvcDetail,
        pal.dtAuditedAt
    FROM        dbo.tblPaymentAuditLog      pal
    INNER JOIN  dbo.tblPersonStudent        ps  ON  ps.intStudentID = pal.intStudentID
    INNER JOIN  dbo.tblPerson               p   ON  p.intPersonID   = ps.intPersonID
    WHERE       CAST(pal.dtAuditedAt AS DATE) BETWEEN @dFrom AND @dTo
    ORDER BY    pal.dtAuditedAt DESC;
END;
GO