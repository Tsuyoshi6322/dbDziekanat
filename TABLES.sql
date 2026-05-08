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
--
--  Person / Student / Lecturer
--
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
--
--  Room / Equipment
--  Computer / ComputerComponent
--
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