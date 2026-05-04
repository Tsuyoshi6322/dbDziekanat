-------------------------------------
--
--  Person/Student/Lecturer
--
-------------------------------------

CREATE TABLE dbo.tblPerson (
    intPersonID     INT IDENTITY(1,1)   NOT NULL,   -- ID
    nvcFirstName    NVARCHAR(100)       NOT NULL,   -- Imię
    nvcLastName     NVARCHAR(100)       NOT NULL,   -- Nazwisko
    nvcEmail        NVARCHAR(255)       NOT NULL,   -- Adres email kontaktowy
    nvcPhone        NVARCHAR(20)        NULL,       -- Numer kontaktowy
    bStatus         BIT                 NOT NULL    -- Status osoby
    
    CONSTRAINT DF_Person_Status DEFAULT (1),

    CONSTRAINT PK_tblPerson         PRIMARY KEY (intPersonID),
    CONSTRAINT UQ_tblPerson_Email   UNIQUE  (nvcEmail),

    CONSTRAINT CHK_tblPerson_Email 
        CHECK (nvcEmail LIKE '%@%.%')
);


CREATE TABLE dbo.tblPersonStudent (
    intStudentID        INT IDENTITY(1,1)   NOT NULL,   -- ID
    intPersonID         INT                 NOT NULL,   -- FK do PersonID
    nvcStudentIndex     NVARCHAR(20)        NOT NULL,   -- Indeks studenta
    nvcStudentEmail     NVARCHAR(20)        NOT NULL,   -- Adres email studenta
    intFieldOfStudyID   INT                 NOT NULL,   -- FK do Kierunku
    intGroupID          INT                 NOT NULL,   -- FK do Grupy

    CONSTRAINT PK_tblPersonStudent  PRIMARY KEY (intStudentID),

    CONSTRAINT UQ_tblPersonStudent_Index    UNIQUE  (nvcStudentIndex),
    CONSTRAINT UQ_tblPersonStudent_Person   UNIQUE  (intPersonID),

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


CREATE TABLE dbo.tblPersonLecturer (
    intLecturerID       INT IDENTITY(1,1)   NOT NULL,   -- ID
    intPersonID         INT                 NOT NULL,   -- FK do PersonID
    nvcTitle            NVARCHAR(50)        NULL,       -- Tytuł wykładowcy
    nvcLecturerEmail    NVARCHAR(20)        NOT NULL,   -- Adres email wykładowcy
    intFacultyID        INT                 NOT NULL,   -- FK do Działu

    CONSTRAINT PK_tblPersonLecturer PRIMARY KEY (intLecturerID),

    CONSTRAINT UQ_tblPersonLecturer_Person  UNIQUE   (intPersonID),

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