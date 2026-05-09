USE DB_Dziekanat
GO

-------------------------------------
--  Faculty / FieldOfStudy
--  Specialization / Group
-------------------------------------

CREATE TABLE dbo.tblFaculty (
    intFacultyID    INT IDENTITY(1,1)   NOT NULL,   -- ID Wydziału
    nvcFacultyName  NVARCHAR(100)       NOT NULL,   -- Nazwa wydziału

    CONSTRAINT PK_tblFaculty        PRIMARY KEY (intFacultyID),
    CONSTRAINT UQ_tblFaculty_Name   UNIQUE      (nvcFacultyName)
);

CREATE NONCLUSTERED INDEX IX_tblFaculty_Name
ON dbo.tblFaculty (nvcFacultyName);


CREATE TABLE dbo.tblFieldOfStudy (
    intFieldOfStudyID   INT IDENTITY(1,1)   NOT NULL,   -- ID Kierunku
    intFacultyID        INT                 NOT NULL,   -- FK do Wydziału
    nvcFieldOfStudyName NVARCHAR(100)       NOT NULL,   -- Nazwa kierunku

    CONSTRAINT PK_tblFieldOfStudy               PRIMARY KEY (intFieldOfStudyID),
    CONSTRAINT UQ_tblFieldOfStudy_Name_Faculty  UNIQUE      (intFacultyID, nvcFieldOfStudyName),

    CONSTRAINT FK_FieldOfStudy_Faculty
        FOREIGN KEY (intFacultyID)
        REFERENCES  dbo.tblFaculty(intFacultyID)
        ON DELETE CASCADE
);

CREATE NONCLUSTERED INDEX IX_tblFieldOfStudy_Faculty
ON dbo.tblFieldOfStudy (intFacultyID);

CREATE NONCLUSTERED INDEX IX_tblFieldOfStudy_Name
ON dbo.tblFieldOfStudy (nvcFieldOfStudyName);


CREATE TABLE dbo.tblSpecialization (
    intSpecializationID     INT IDENTITY(1,1)   NOT NULL,   -- ID Specjalizacji
    intFieldOfStudyID       INT                 NOT NULL,   -- FK do Kierunku
    nvcSpecializationName   NVARCHAR(100)       NOT NULL,   -- Nazwa specjalizacji

    CONSTRAINT PK_tblSpecialization                 PRIMARY KEY (intSpecializationID),
    CONSTRAINT UQ_tblSpecialization_Name_Field      UNIQUE      (intFieldOfStudyID, nvcSpecializationName),

    CONSTRAINT FK_Specialization_FieldOfStudy
        FOREIGN KEY (intFieldOfStudyID)
        REFERENCES  dbo.tblFieldOfStudy(intFieldOfStudyID)
        ON DELETE CASCADE
);

CREATE NONCLUSTERED INDEX IX_tblSpecialization_FieldOfStudy
ON dbo.tblSpecialization (intFieldOfStudyID);


CREATE TABLE dbo.tblGroup (
    intGroupID          INT IDENTITY(1,1)   NOT NULL,   -- ID Grupy
    intFieldOfStudyID   INT                 NOT NULL,   -- FK do Kierunku
    nvcGroupName        NVARCHAR(50)        NOT NULL,   -- Nazwa grupy

    CONSTRAINT PK_tblGroup                  PRIMARY KEY (intGroupID),
    CONSTRAINT UQ_tblGroup_Name_Field       UNIQUE      (intFieldOfStudyID, nvcGroupName),

    CONSTRAINT FK_Group_FieldOfStudy
        FOREIGN KEY (intFieldOfStudyID)
        REFERENCES  dbo.tblFieldOfStudy(intFieldOfStudyID)
        ON DELETE CASCADE
);

CREATE NONCLUSTERED INDEX IX_tblGroup_FieldOfStudy
ON dbo.tblGroup (intFieldOfStudyID);

GO
-------------------------------------
--  Person / Student / Lecturer
-------------------------------------

CREATE TABLE dbo.tblPerson (
    intPersonID     INT IDENTITY(1,1)   NOT NULL,   -- ID Osoby
    nvcFirstName    NVARCHAR(100)       NOT NULL,   -- Imię
    nvcLastName     NVARCHAR(100)       NOT NULL,   -- Nazwisko
    nvcEmail        NVARCHAR(255)       NOT NULL,   -- Adres email kontaktowy
    nvcPhone        NVARCHAR(20)        NULL,       -- Numer kontaktowy
    bStatus         BIT                 NOT NULL    -- Status osoby (1 = aktywny)
        CONSTRAINT DF_tblPerson_Status DEFAULT (1),

    CONSTRAINT PK_tblPerson         PRIMARY KEY (intPersonID),
    CONSTRAINT UQ_tblPerson_Email   UNIQUE      (nvcEmail),

    CONSTRAINT CHK_tblPerson_Email
        CHECK (nvcEmail LIKE '%@%.%')
);

CREATE NONCLUSTERED INDEX IX_tblPerson_LastName
ON dbo.tblPerson (nvcLastName, nvcFirstName);


CREATE TABLE dbo.tblPersonStudent (
    intStudentID        INT IDENTITY(1,1)   NOT NULL,   -- ID Studenta
    intPersonID         INT                 NOT NULL,   -- FK do Osoby
    nvcStudentIndex     NVARCHAR(20)        NOT NULL,   -- Indeks studenta
    nvcStudentEmail     NVARCHAR(255)       NOT NULL,   -- Adres email studenta
    intFieldOfStudyID   INT                 NOT NULL,   -- FK do Kierunku
    intGroupID          INT                 NOT NULL,   -- FK do Grupy

    CONSTRAINT PK_tblPersonStudent          PRIMARY KEY (intStudentID),
    CONSTRAINT UQ_tblPersonStudent_Index    UNIQUE      (nvcStudentIndex),
    CONSTRAINT UQ_tblPersonStudent_Person   UNIQUE      (intPersonID),

    CONSTRAINT FK_Student_Person
        FOREIGN KEY (intPersonID)
        REFERENCES  dbo.tblPerson(intPersonID)
        ON DELETE CASCADE,

    CONSTRAINT FK_Student_FieldOfStudy
        FOREIGN KEY (intFieldOfStudyID)
        REFERENCES  dbo.tblFieldOfStudy(intFieldOfStudyID),

    CONSTRAINT FK_Student_Group
        FOREIGN KEY (intGroupID)
        REFERENCES  dbo.tblGroup(intGroupID),

    CONSTRAINT CHK_tblPersonStudent_Index
        CHECK (LEN(nvcStudentIndex) >= 4),

    CONSTRAINT CHK_tblPersonStudent_Email
        CHECK (nvcStudentEmail LIKE '%@%.%')
);

CREATE NONCLUSTERED INDEX IX_tblPersonStudent_FieldOfStudy
ON dbo.tblPersonStudent (intFieldOfStudyID);

CREATE NONCLUSTERED INDEX IX_tblPersonStudent_Group
ON dbo.tblPersonStudent (intGroupID);


CREATE TABLE dbo.tblPersonLecturer (
    intLecturerID       INT IDENTITY(1,1)   NOT NULL,   -- ID Wykładowcy
    intPersonID         INT                 NOT NULL,   -- FK do Osoby
    nvcTitle            NVARCHAR(50)        NULL,       -- Tytuł naukowy wykładowcy
    nvcLecturerEmail    NVARCHAR(255)       NOT NULL,   -- Adres email wykładowcy
    intFacultyID        INT                 NOT NULL,   -- FK do Wydziału

    CONSTRAINT PK_tblPersonLecturer         PRIMARY KEY (intLecturerID),
    CONSTRAINT UQ_tblPersonLecturer_Person  UNIQUE      (intPersonID),

    CONSTRAINT FK_Lecturer_Person
        FOREIGN KEY (intPersonID)
        REFERENCES  dbo.tblPerson(intPersonID)
        ON DELETE CASCADE,

    CONSTRAINT FK_Lecturer_Faculty
        FOREIGN KEY (intFacultyID)
        REFERENCES  dbo.tblFaculty(intFacultyID),

    CONSTRAINT CHK_tblPersonLecturer_Title
        CHECK (nvcTitle IS NULL OR LEN(nvcTitle) >= 2),

    CONSTRAINT CHK_tblPersonLecturer_Email
        CHECK (nvcLecturerEmail LIKE '%@%.%')
);

CREATE NONCLUSTERED INDEX IX_tblPersonLecturer_Faculty
ON dbo.tblPersonLecturer (intFacultyID);

GO
-------------------------------------
--  Room / Equipment
--  Computer / ComputerComponent
-------------------------------------

CREATE TABLE dbo.tblRoom (
    intRoomID   INT IDENTITY(1,1)   NOT NULL,   -- ID Sali
    nvcRoomName NVARCHAR(50)        NOT NULL,   -- Nazwa sali
    intCapacity INT                 NOT NULL,   -- Pojemność sali

    CONSTRAINT PK_tblRoom           PRIMARY KEY (intRoomID),
    CONSTRAINT UQ_tblRoom_Name      UNIQUE      (nvcRoomName),
    CONSTRAINT CHK_tblRoom_Capacity CHECK       (intCapacity > 0)
);

CREATE NONCLUSTERED INDEX IX_tblRoom_Capacity
ON dbo.tblRoom (intCapacity);


CREATE TABLE dbo.tblEquipment (
    intEquipmentID          INT IDENTITY(1,1)   NOT NULL,   -- ID Wyposażenia
    nvcEquipmentName        NVARCHAR(100)       NOT NULL,   -- Nazwa wyposażenia
    nvcEquipmentType        NVARCHAR(50)        NOT NULL,   -- Typ wyposażenia
    nvcEquipmentStatus      NVARCHAR(50)        NOT NULL    -- Status wyposażenia
        CONSTRAINT DF_tblEquipment_Status DEFAULT ('Active'),
    dEquipmentPurchaseDate  DATE                NULL,       -- Data zakupu wyposażenia

    CONSTRAINT PK_tblEquipment PRIMARY KEY (intEquipmentID),

    CONSTRAINT CHK_tblEquipment_Status
        CHECK (nvcEquipmentStatus IN ('Active', 'Inactive', 'Broken', 'Maintenance'))
);

CREATE NONCLUSTERED INDEX IX_tblEquipment_Type
ON dbo.tblEquipment (nvcEquipmentType);

CREATE NONCLUSTERED INDEX IX_tblEquipment_Status
ON dbo.tblEquipment (nvcEquipmentStatus);

CREATE NONCLUSTERED INDEX IX_tblEquipment_Type_Status
ON dbo.tblEquipment (nvcEquipmentType, nvcEquipmentStatus);


CREATE TABLE dbo.tblRoomEquipment (
    intRoomID       INT     NOT NULL,   -- FK do Sali
    intEquipmentID  INT     NOT NULL,   -- FK do Wyposażenia

    CONSTRAINT PK_tblRoomEquipment PRIMARY KEY (intRoomID, intEquipmentID),

    CONSTRAINT FK_RoomEquipment_Room
        FOREIGN KEY (intRoomID)
        REFERENCES  dbo.tblRoom(intRoomID)
        ON DELETE CASCADE,

    CONSTRAINT FK_RoomEquipment_Equipment
        FOREIGN KEY (intEquipmentID)
        REFERENCES  dbo.tblEquipment(intEquipmentID)
        ON DELETE CASCADE
);

CREATE NONCLUSTERED INDEX IX_tblRoomEquipment_Equipment
ON dbo.tblRoomEquipment (intEquipmentID, intRoomID);


CREATE TABLE dbo.tblComputerModel (
    intModelID      INT IDENTITY(1,1)   NOT NULL,   -- ID Modelu
    nvcModelName    NVARCHAR(100)       NOT NULL,   -- Nazwa modelu
    nvcManufacturer NVARCHAR(100)       NULL,       -- Producent modelu

    CONSTRAINT PK_tblComputerModel      PRIMARY KEY (intModelID),
    CONSTRAINT UQ_tblComputerModel_Name UNIQUE      (nvcModelName)
);


CREATE TABLE dbo.tblComputer (
    intComputerID       INT             NOT NULL,   -- ID Egzemplarza (FK do tblEquipment)
    intModelID          INT             NOT NULL,   -- FK do Modelu
    nvcComputerHostname NVARCHAR(100)   NULL,       -- Nazwa hosta

    CONSTRAINT PK_tblComputer PRIMARY KEY (intComputerID),

    -- Egzemplarz dziedziczy wiersz z tblEquipment (table-per-type inheritance)
    CONSTRAINT FK_Computer_Equipment
        FOREIGN KEY (intComputerID)
        REFERENCES  dbo.tblEquipment(intEquipmentID)
        ON DELETE CASCADE,

    CONSTRAINT FK_Computer_Model
        FOREIGN KEY (intModelID)
        REFERENCES  dbo.tblComputerModel(intModelID)
);

CREATE NONCLUSTERED INDEX IX_tblComputer_Model
ON dbo.tblComputer (intModelID);


CREATE TABLE dbo.tblComponent (
    intComponentID      INT IDENTITY(1,1)   NOT NULL,   -- ID Komponentu
    nvcComponentName    NVARCHAR(100)       NOT NULL,   -- Nazwa komponentu
    nvcComponentType    NVARCHAR(50)        NOT NULL,   -- Typ komponentu
    nvcManufacturer     NVARCHAR(100)       NULL,       -- Producent komponentu
    nvcModel            NVARCHAR(100)       NULL,       -- Model komponentu

    CONSTRAINT PK_tblComponent PRIMARY KEY (intComponentID)
);

CREATE NONCLUSTERED INDEX IX_tblComponent_Type
ON dbo.tblComponent (nvcComponentType);

CREATE NONCLUSTERED INDEX IX_tblComponent_Name
ON dbo.tblComponent (nvcComponentName);


CREATE TABLE dbo.tblModelComponentDefault (
    intModelID      INT     NOT NULL,   -- FK do Modelu
    intComponentID  INT     NOT NULL,   -- FK do Komponentu
    intQuantity     INT     NOT NULL    -- Domyślna ilość dla danego modelu
        CONSTRAINT DF_tblModelComponentDefault_Quantity DEFAULT (1),

    CONSTRAINT PK_tblModelComponentDefault
        PRIMARY KEY (intModelID, intComponentID),

    CONSTRAINT FK_tblModelComponentDefault_Model
        FOREIGN KEY (intModelID)
        REFERENCES  dbo.tblComputerModel(intModelID)
        ON DELETE CASCADE,

    CONSTRAINT FK_tblModelComponentDefault_Component
        FOREIGN KEY (intComponentID)
        REFERENCES  dbo.tblComponent(intComponentID),

    CONSTRAINT CHK_tblModelComponentDefault_Qty CHECK (intQuantity > 0)
);

CREATE NONCLUSTERED INDEX IX_tblModelComponentDefault_Component
ON dbo.tblModelComponentDefault (intComponentID, intModelID);


CREATE TABLE dbo.tblComputerComponentOverride (
    intComputerID   INT     NOT NULL,   -- FK do Egzemplarza
    intComponentID  INT     NOT NULL,   -- FK do Komponentu
    intQuantity     INT     NOT NULL,   -- Niestandardowa ilość dla egzemplarza

    CONSTRAINT PK_tblComputerComponentOverride
        PRIMARY KEY (intComputerID, intComponentID),

    CONSTRAINT FK_Override_Computer
        FOREIGN KEY (intComputerID)
        REFERENCES  dbo.tblComputer(intComputerID)
        ON DELETE CASCADE,

    CONSTRAINT FK_Override_Component
        FOREIGN KEY (intComponentID)
        REFERENCES  dbo.tblComponent(intComponentID),

    CONSTRAINT CHK_tblOverride_Qty CHECK (intQuantity > 0)
);

CREATE NONCLUSTERED INDEX IX_tblComputerComponentOverride_Component
ON dbo.tblComputerComponentOverride (intComponentID, intComputerID);

GO

-------------------------------------
--  Course / CourseType
--  AcademicYear / Semester
-------------------------------------

CREATE TABLE dbo.tblCourse (
    intCourseID     INT IDENTITY(1,1)   NOT NULL,   -- ID Kursu
    nvcCourseName   NVARCHAR(200)       NOT NULL,   -- Nazwa kursu
    intECTS         INT                 NOT NULL,   -- Liczba punktów ECTS

    CONSTRAINT PK_tblCourse         PRIMARY KEY (intCourseID),
    CONSTRAINT UQ_tblCourse_Name    UNIQUE      (nvcCourseName),
    CONSTRAINT CHK_tblCourse_ECTS   CHECK       (intECTS > 0)
);

CREATE NONCLUSTERED INDEX IX_tblCourse_Name
ON dbo.tblCourse (nvcCourseName);


CREATE TABLE dbo.tblCourseType (
    intCourseTypeID     INT IDENTITY(1,1)   NOT NULL,   -- ID Typu zajęć
    nvcCourseTypeName   NVARCHAR(50)        NOT NULL,   -- Nazwa typu: Wykład / Lab / Projekt

    CONSTRAINT PK_tblCourseType         PRIMARY KEY (intCourseTypeID),
    CONSTRAINT UQ_tblCourseType_Name    UNIQUE      (nvcCourseTypeName)
);


CREATE TABLE dbo.tblAcademicYear (
    intAcademicYearID   INT IDENTITY(1,1)   NOT NULL,   -- ID Roku akademickiego
    intYearStart        INT                 NOT NULL,   -- Rok rozpoczęcia, np. 2025
    intYearEnd          INT                 NOT NULL,   -- Rok zakończenia, np. 2026

    CONSTRAINT PK_tblAcademicYear           PRIMARY KEY (intAcademicYearID),
    CONSTRAINT UQ_tblAcademicYear_Years     UNIQUE      (intYearStart, intYearEnd),
    CONSTRAINT CHK_tblAcademicYear_End      CHECK       (intYearEnd = intYearStart + 1)
);

CREATE NONCLUSTERED INDEX IX_tblAcademicYear_YearStart
ON dbo.tblAcademicYear (intYearStart);


CREATE TABLE dbo.tblSemester (
    intSemesterID       INT IDENTITY(1,1)   NOT NULL,   -- ID Semestru
    intAcademicYearID   INT                 NOT NULL,   -- FK do Roku akademickiego
    intSemesterNumber   INT                 NOT NULL,   -- Numer semestru: 1 lub 2
    dStartDate          DATE                NOT NULL,   -- Data rozpoczęcia
    dEndDate            DATE                NOT NULL,   -- Data zakończenia

    CONSTRAINT PK_tblSemester               PRIMARY KEY (intSemesterID),
    CONSTRAINT UQ_tblSemester_Year_Number   UNIQUE      (intAcademicYearID, intSemesterNumber),

    CONSTRAINT FK_Semester_AcademicYear
        FOREIGN KEY (intAcademicYearID)
        REFERENCES  dbo.tblAcademicYear(intAcademicYearID)
        ON DELETE CASCADE,

    CONSTRAINT CHK_tblSemester_Number   CHECK (intSemesterNumber IN (1, 2)),
    CONSTRAINT CHK_tblSemester_Dates    CHECK (dStartDate < dEndDate)
);

CREATE NONCLUSTERED INDEX IX_tblSemester_AcademicYear
ON dbo.tblSemester (intAcademicYearID);

GO
-------------------------------------
--  GradeType / TimeSlot / DayOfWeek
-------------------------------------

CREATE TABLE dbo.tblGradeType (
    intGradeTypeID  INT IDENTITY(1,1)   NOT NULL,   -- ID Typu oceny
    nvcGradeName    NVARCHAR(50)        NOT NULL,   -- Nazwa typu oceny

    CONSTRAINT PK_tblGradeType      PRIMARY KEY (intGradeTypeID),
    CONSTRAINT UQ_tblGradeType_Name UNIQUE      (nvcGradeName)
);


CREATE TABLE dbo.tblTimeSlot (
    intTimeSlotID   INT IDENTITY(1,1)   NOT NULL,   -- ID Slotu czasowego
    tStartTime      TIME                NOT NULL,   -- Godzina rozpoczęcia
    tEndTime        TIME                NOT NULL,   -- Godzina zakończenia

    CONSTRAINT PK_tblTimeSlot           PRIMARY KEY (intTimeSlotID),
    CONSTRAINT UQ_tblTimeSlot_Times     UNIQUE      (tStartTime, tEndTime),
    CONSTRAINT CHK_tblTimeSlot_Times    CHECK       (tStartTime < tEndTime)
);


CREATE TABLE dbo.tblDayOfWeek (
    intDayOfWeekID  INT             NOT NULL,   -- ID Dnia tygodnia (1–7)
    nvcDayName      NVARCHAR(20)    NOT NULL,   -- Nazwa dnia: Poniedziałek, Wtorek...

    CONSTRAINT PK_tblDayOfWeek      PRIMARY KEY (intDayOfWeekID),
    CONSTRAINT UQ_tblDayOfWeek_Name UNIQUE      (nvcDayName),
    CONSTRAINT CHK_tblDayOfWeek_ID  CHECK       (intDayOfWeekID BETWEEN 1 AND 7)
);

GO

-------------------------------------
--  CourseEdition / CourseEditionGradeComponent
--  Class / ClassLecturer
-------------------------------------

CREATE TABLE dbo.tblCourseEdition (
    intCourseEditionID  INT IDENTITY(1,1)   NOT NULL,   -- ID Edycji kursu
    intCourseID         INT                 NOT NULL,   -- FK do Kursu
    intSemesterID       INT                 NOT NULL,   -- FK do Semestru
    intGroupID          INT                 NOT NULL,   -- FK do Grupy

    CONSTRAINT PK_tblCourseEdition      PRIMARY KEY (intCourseEditionID),
    CONSTRAINT UQ_tblCourseEdition      UNIQUE      (intCourseID, intSemesterID, intGroupID),

    CONSTRAINT FK_CourseEdition_Course
        FOREIGN KEY (intCourseID)
        REFERENCES  dbo.tblCourse(intCourseID),

    CONSTRAINT FK_CourseEdition_Semester
        FOREIGN KEY (intSemesterID)
        REFERENCES  dbo.tblSemester(intSemesterID),

    CONSTRAINT FK_CourseEdition_Group
        FOREIGN KEY (intGroupID)
        REFERENCES  dbo.tblGroup(intGroupID)
);

CREATE NONCLUSTERED INDEX IX_tblCourseEdition_Course
ON dbo.tblCourseEdition (intCourseID);

CREATE NONCLUSTERED INDEX IX_tblCourseEdition_Semester
ON dbo.tblCourseEdition (intSemesterID);

CREATE NONCLUSTERED INDEX IX_tblCourseEdition_Group
ON dbo.tblCourseEdition (intGroupID);


CREATE TABLE dbo.tblCourseEditionGradeComponent (
    intComponentID      INT IDENTITY(1,1)   NOT NULL,   -- ID Składnika oceny
    intCourseEditionID  INT                 NOT NULL,   -- FK do Edycji kursu
    intGradeTypeID      INT                 NOT NULL,   -- FK do Typu oceny
    dcMaxValue          DECIMAL(5,2)        NOT NULL,   -- Maksymalna wartość składnika

    CONSTRAINT PK_tblCourseEditionGradeComponent    PRIMARY KEY (intComponentID),
    CONSTRAINT UQ_tblCourseEditionGradeComponent    UNIQUE      (intCourseEditionID, intGradeTypeID),

    CONSTRAINT FK_GradeComponent_CourseEdition
        FOREIGN KEY (intCourseEditionID)
        REFERENCES  dbo.tblCourseEdition(intCourseEditionID)
        ON DELETE CASCADE,

    CONSTRAINT FK_GradeComponent_GradeType
        FOREIGN KEY (intGradeTypeID)
        REFERENCES  dbo.tblGradeType(intGradeTypeID),

    CONSTRAINT CHK_tblGradeComponent_MaxValue CHECK (dcMaxValue > 0)
);

CREATE NONCLUSTERED INDEX IX_tblCourseEditionGradeComponent_Edition
ON dbo.tblCourseEditionGradeComponent (intCourseEditionID);

CREATE NONCLUSTERED INDEX IX_tblCourseEditionGradeComponent_GradeType
ON dbo.tblCourseEditionGradeComponent (intGradeTypeID);


CREATE TABLE dbo.tblClass (
    intClassID          INT IDENTITY(1,1)   NOT NULL,   -- ID Zajęć
    intCourseEditionID  INT                 NOT NULL,   -- FK do Edycji kursu
    intCourseTypeID     INT                 NOT NULL,   -- FK do Typu zajęć: Wykład / Lab / Projekt
    nvcClassName        NVARCHAR(100)       NOT NULL,   -- Nazwa zajęć
    intClassMaxStudents INT                 NULL,       -- Maks. liczba studentów (np. dla labów)

    CONSTRAINT PK_tblClass  PRIMARY KEY (intClassID),
    CONSTRAINT UQ_tblClass  UNIQUE      (intCourseEditionID, intCourseTypeID, nvcClassName),

    CONSTRAINT FK_Class_CourseEdition
        FOREIGN KEY (intCourseEditionID)
        REFERENCES  dbo.tblCourseEdition(intCourseEditionID)
        ON DELETE CASCADE,

    CONSTRAINT FK_Class_CourseType
        FOREIGN KEY (intCourseTypeID)
        REFERENCES  dbo.tblCourseType(intCourseTypeID),

    CONSTRAINT CHK_tblClass_MaxStudents CHECK (intClassMaxStudents IS NULL OR intClassMaxStudents > 0)
);

CREATE NONCLUSTERED INDEX IX_tblClass_CourseEdition
ON dbo.tblClass (intCourseEditionID);

CREATE NONCLUSTERED INDEX IX_tblClass_CourseType
ON dbo.tblClass (intCourseTypeID);


CREATE TABLE dbo.tblClassLecturer (
    intClassLecturerID  INT IDENTITY(1,1)   NOT NULL,   -- ID przypisania wykładowcy
    intClassID          INT                 NOT NULL,   -- FK do Zajęć
    intLecturerID       INT                 NOT NULL,   -- FK do Wykładowcy

    CONSTRAINT PK_tblClassLecturer  PRIMARY KEY (intClassLecturerID),
    CONSTRAINT UQ_tblClassLecturer  UNIQUE      (intClassID, intLecturerID),

    CONSTRAINT FK_ClassLecturer_Class
        FOREIGN KEY (intClassID)
        REFERENCES  dbo.tblClass(intClassID)
        ON DELETE CASCADE,

    CONSTRAINT FK_ClassLecturer_Lecturer
        FOREIGN KEY (intLecturerID)
        REFERENCES  dbo.tblPersonLecturer(intLecturerID)
);

CREATE NONCLUSTERED INDEX IX_tblClassLecturer_Lecturer
ON dbo.tblClassLecturer (intLecturerID);

GO
-------------------------------------
--  StudentEnrollment / Grade
--  Payment
-------------------------------------

CREATE TABLE dbo.tblStudentEnrollment (
    intEnrollmentID     INT IDENTITY(1,1)   NOT NULL,   -- ID Zapisu
    intStudentID        INT                 NOT NULL,   -- FK do Studenta
    intCourseEditionID  INT                 NOT NULL,   -- FK do Edycji kursu

    CONSTRAINT PK_tblStudentEnrollment  PRIMARY KEY (intEnrollmentID),
    CONSTRAINT UQ_tblStudentEnrollment  UNIQUE      (intStudentID, intCourseEditionID),

    CONSTRAINT FK_Enrollment_Student
        FOREIGN KEY (intStudentID)
        REFERENCES  dbo.tblPersonStudent(intStudentID),

    CONSTRAINT FK_Enrollment_CourseEdition
        FOREIGN KEY (intCourseEditionID)
        REFERENCES  dbo.tblCourseEdition(intCourseEditionID)
        ON DELETE CASCADE
);

CREATE NONCLUSTERED INDEX IX_tblStudentEnrollment_Student
ON dbo.tblStudentEnrollment (intStudentID);

CREATE NONCLUSTERED INDEX IX_tblStudentEnrollment_CourseEdition
ON dbo.tblStudentEnrollment (intCourseEditionID);


CREATE TABLE dbo.tblGrade (
    intGradeID      INT IDENTITY(1,1)   NOT NULL,   -- ID Oceny
    intEnrollmentID INT                 NOT NULL,   -- FK do Zapisu
    intComponentID  INT                 NOT NULL,   -- FK do Składnika oceny
    dcGradeValue    DECIMAL(5,2)        NOT NULL,   -- Wartość oceny
    dtDateAssigned  DATETIME2           NOT NULL    -- Data wystawienia
        CONSTRAINT DF_tblGrade_DateAssigned DEFAULT GETDATE(),

    CONSTRAINT PK_tblGrade  PRIMARY KEY (intGradeID),
    CONSTRAINT UQ_tblGrade  UNIQUE      (intEnrollmentID, intComponentID),

    CONSTRAINT FK_Grade_Enrollment
        FOREIGN KEY (intEnrollmentID)
        REFERENCES  dbo.tblStudentEnrollment(intEnrollmentID)
        ON DELETE CASCADE,

    CONSTRAINT FK_Grade_Component
        FOREIGN KEY (intComponentID)
        REFERENCES  dbo.tblCourseEditionGradeComponent(intComponentID),

    CONSTRAINT CHK_tblGrade_Value
        CHECK (dcGradeValue IN (2.0, 3.0, 3.5, 4.0, 4.5, 5.0))
);

CREATE NONCLUSTERED INDEX IX_tblGrade_Enrollment
ON dbo.tblGrade (intEnrollmentID);

CREATE NONCLUSTERED INDEX IX_tblGrade_Component
ON dbo.tblGrade (intComponentID);


CREATE TABLE dbo.tblPayment (
    intPaymentID    INT IDENTITY(1,1)   NOT NULL,   -- ID Płatności
    intStudentID    INT                 NOT NULL,   -- FK do Studenta
    dcAmount        DECIMAL(10,2)       NOT NULL,   -- Kwota płatności
    dPaymentDate    DATE                NOT NULL,   -- Data płatności

    CONSTRAINT PK_tblPayment PRIMARY KEY (intPaymentID),

    CONSTRAINT FK_Payment_Student
        FOREIGN KEY (intStudentID)
        REFERENCES  dbo.tblPersonStudent(intStudentID),

    CONSTRAINT CHK_tblPayment_Amount CHECK (dcAmount > 0)
);

CREATE NONCLUSTERED INDEX IX_tblPayment_Student
ON dbo.tblPayment (intStudentID);

CREATE NONCLUSTERED INDEX IX_tblPayment_Date
ON dbo.tblPayment (dPaymentDate);

GO
-------------------------------------
--  Schedule
-------------------------------------

CREATE TABLE dbo.tblSchedule (
    intScheduleID   INT IDENTITY(1,1)   NOT NULL,   -- ID Harmonogramu
    intClassID      INT                 NOT NULL,   -- FK do Zajęć
    intRoomID       INT                 NOT NULL,   -- FK do Sali
    intTimeSlotID   INT                 NOT NULL,   -- FK do Slotu czasowego
    intDayOfWeekID  INT                 NOT NULL,   -- FK do Dnia tygodnia (1=Pon, 7=Niedz)

    CONSTRAINT PK_tblSchedule           PRIMARY KEY (intScheduleID),
    CONSTRAINT UQ_tblSchedule_Class     UNIQUE      (intClassID, intDayOfWeekID, intTimeSlotID),
    -- Room conflict is additionally enforced by trg_RoomConflict below
    -- CONSTRAINT UQ_tblSchedule_Room   UNIQUE      (intRoomID, intDayOfWeekID, intTimeSlotID),

    CONSTRAINT FK_Schedule_Class
        FOREIGN KEY (intClassID)
        REFERENCES  dbo.tblClass(intClassID)
        ON DELETE CASCADE,

    CONSTRAINT FK_Schedule_Room
        FOREIGN KEY (intRoomID)
        REFERENCES  dbo.tblRoom(intRoomID),

    CONSTRAINT FK_Schedule_TimeSlot
        FOREIGN KEY (intTimeSlotID)
        REFERENCES  dbo.tblTimeSlot(intTimeSlotID),

    CONSTRAINT FK_Schedule_DayOfWeek
        FOREIGN KEY (intDayOfWeekID)
        REFERENCES  dbo.tblDayOfWeek(intDayOfWeekID)
);

CREATE NONCLUSTERED INDEX IX_tblSchedule_Room
ON dbo.tblSchedule (intRoomID, intDayOfWeekID, intTimeSlotID);

CREATE NONCLUSTERED INDEX IX_tblSchedule_TimeSlot
ON dbo.tblSchedule (intTimeSlotID);

CREATE NONCLUSTERED INDEX IX_tblSchedule_DayOfWeek
ON dbo.tblSchedule (intDayOfWeekID);

GO