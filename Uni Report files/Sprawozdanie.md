# System dziekanatowy — projekt bazy danych SQL Server

## Strona tytułowa

**Przedmiot:** Bazy Danych  
**Temat Projektu:** System dziekanatowy — relacyjna baza danych uczelni wyższej  
**Autor:** Gerard Kalinowski 79605  \
**Technologia:** Microsoft SQL Server / T-SQL  
**Rok akademicki:** 2025/2026  

---

# 1. Wprowadzenie

Celem projektu było zaprojektowanie oraz implementacja kompletnego relacyjnego systemu dziekanatowego w środowisku Microsoft SQL Server z wykorzystaniem języka T-SQL.

Projekt odwzorowuje rzeczywiste procesy zachodzące na uczelni wyższej, w szczególności:

- zarządzanie studentami i wykładowcami,
- organizację kierunków i specjalizacji,
- obsługę harmonogramów zajęć,
- zarządzanie zapisami studentów,
- przechowywanie ocen i wyników zaliczeń,
- obsługę płatności,
- zarządzanie wyposażeniem laboratoriów komputerowych.

Założeniem projektu było maksymalne przeniesienie logiki biznesowej do warstwy bazy danych poprzez zastosowanie:

- kluczy głównych i obcych,
- ograniczeń CHECK i UNIQUE,
- triggerów,
- widoków,
- procedur składowanych.

Takie podejście pozwala zapewnić spójność danych niezależnie od aplikacji korzystającej z bazy danych.

---

# 2. Architektura i założenia projektowe

Projekt został wykonany jako w pełni relacyjna baza danych zgodna z zasadami normalizacji.

Najważniejsze założenia projektowe:

- eliminacja redundancji danych,
- zachowanie integralności referencyjnej,
- możliwość łatwej rozbudowy systemu,
- separacja logiki biznesowej od aplikacji klienckiej,
- możliwość obsługi wielu semestrów i historii danych,
- obsługa konfliktów harmonogramów na poziomie bazy danych.

W projekcie zastosowano między innymi wzorzec:

## Table-per-type inheritance

Wzorzec ten został wykorzystany dla tabel:

- `tblPerson`
- `tblPersonStudent`
- `tblPersonLecturer`

oraz:

- `tblEquipment`
- `tblComputer`

Podejście to umożliwia:

- uniknięcie duplikacji danych,
- rozszerzanie wspólnej encji o dodatkowe informacje,
- zachowanie wysokiej elastyczności modelu.

---

# 3. Struktura bazy danych

## 3.1 Struktura akademicka

### Tabele

| Tabela | Opis |
|---|---|
| `tblFaculty` | Wydziały uczelni |
| `tblFieldOfStudy` | Kierunki studiów |
| `tblSpecialization` | Specjalizacje |
| `tblGroup` | Grupy studenckie |
| `tblAcademicYear` | Lata akademickie |
| `tblSemester` | Semestry |

## Uzasadnienie

Rozdzielenie struktury akademickiej na osobne tabele umożliwia:

- zachowanie poprawnej hierarchii danych,
- eliminację powtarzalności nazw,
- łatwiejsze filtrowanie studentów według wydziałów i kierunków,
- możliwość rozbudowy systemu o kolejne jednostki organizacyjne.

Tabela `tblSemester` zawiera daty rozpoczęcia i zakończenia semestru, co umożliwia wykonywanie dynamicznych zapytań dotyczących bieżącego semestru bez konieczności ręcznej zmiany parametrów.

---

## 3.2 Struktura osób

### Tabele

| Tabela | Opis |
|---|---|
| `tblPerson` | Dane podstawowe osoby |
| `tblPersonStudent` | Rozszerzenie studenta |
| `tblPersonLecturer` | Rozszerzenie wykładowcy |

## Uzasadnienie

Zastosowanie wspólnej tabeli `tblPerson` pozwala uniknąć powielania danych takich jak:

- imię,
- nazwisko,
- e-mail,
- numer telefonu.

Rozszerzenia dla studentów i wykładowców zostały wydzielone do osobnych tabel, ponieważ zawierają specyficzne informacje zależne od roli użytkownika.

Takie rozwiązanie jest bardziej elastyczne i zgodne z zasadami normalizacji niż przechowywanie wszystkich danych w jednej dużej tabeli.

---

## 3.3 Harmonogram i zajęcia

### Tabele

| Tabela | Opis |
|---|---|
| `tblCourse` | Przedmioty |
| `tblCourseEdition` | Edycje przedmiotów |
| `tblClass` | Zajęcia |
| `tblSchedule` | Harmonogram |
| `tblTimeSlot` | Bloki godzinowe |
| `tblRoom` | Sale |

## Uzasadnienie

Rozdzielenie przedmiotu od jego edycji umożliwia:

- prowadzenie tego samego przedmiotu w wielu semestrach,
- przypisywanie różnych wykładowców,
- obsługę wielu grup jednocześnie,
- przechowywanie historii poprzednich edycji.

Tabela `tblSchedule` została oddzielona od tabeli zajęć, ponieważ jeden przedmiot może posiadać wiele terminów zajęć.

Wprowadzenie tabeli `tblTimeSlot` zamiast przechowywania godzin bezpośrednio w harmonogramie umożliwia:

- centralne zarządzanie blokami godzinowymi,
- wykrywanie konfliktów czasowych,
- standaryzację planu zajęć.

---

## 3.4 Oceny i zaliczenia

### Tabele

| Tabela | Opis |
|---|---|
| `tblStudentEnrollment` | Zapisy studentów |
| `tblGradeType` | Typy ocen |
| `tblGrade` | Oceny |
| `tblEnrollmentResult` | Wyniki końcowe |

## Uzasadnienie

Rozdzielenie zapisów od ocen umożliwia:

- przechowywanie wielu ocen cząstkowych,
- analizę wyników studentów,
- automatyczne wyliczanie statusu zaliczenia.

Tabela `tblEnrollmentResult` została wydzielona w celu:

- przyspieszenia raportowania,
- uproszczenia zapytań,
- ograniczenia konieczności wielokrotnego przeliczania wyników.

---

## 3.5 Płatności

### Tabele

| Tabela | Opis |
|---|---|
| `tblPayment` | Płatności studentów |
| `tblPaymentAuditLog` | Historia zmian płatności |

## Uzasadnienie

Wydzielenie tabeli audytowej pozwala zachować pełną historię operacji finansowych.

Dzięki triggerowi `trg_PaymentAudit` możliwe jest automatyczne rejestrowanie:

- dodania płatności,
- modyfikacji płatności,
- usunięcia płatności.

Rozwiązanie zwiększa bezpieczeństwo danych oraz umożliwia późniejszą analizę zmian.

---

# 4. Diagram ERD
```mermaid
erDiagram

    %% =========================
    %% TABLES
    %% =========================

    tblFaculty {
        INT intFacultyID PK
        NVARCHAR nvcFacultyName
    }

    tblFieldOfStudy {
        INT intFieldOfStudyID PK
        INT intFacultyID FK
        NVARCHAR nvcFieldOfStudyName
    }

    tblSpecialization {
        INT intSpecializationID PK
        INT intFieldOfStudyID FK
        NVARCHAR nvcSpecializationName
    }

    tblGroup {
        INT intGroupID PK
        INT intFieldOfStudyID FK
        NVARCHAR nvcGroupName
    }

    tblPerson {
        INT intPersonID PK
        NVARCHAR nvcFirstName
        NVARCHAR nvcLastName
        NVARCHAR nvcEmail
        BIT bStatus
    }

    tblPersonStudent {
        INT intStudentID PK
        INT intPersonID FK
        NVARCHAR nvcStudentIndex
        NVARCHAR nvcStudentEmail
        INT intFieldOfStudyID FK
        INT intGroupID FK
    }

    tblPersonLecturer {
        INT intLecturerID PK
        INT intPersonID FK
        NVARCHAR nvcTitle
        INT intFacultyID FK
    }

    tblRoom {
        INT intRoomID PK
        NVARCHAR nvcRoomName
        INT intCapacity
    }

    tblEquipment {
        INT intEquipmentID PK
        NVARCHAR nvcEquipmentName
        NVARCHAR nvcEquipmentType
        NVARCHAR nvcEquipmentStatus
    }

    tblRoomEquipment {
        INT intRoomID FK
        INT intEquipmentID FK
    }

    tblComputerModel {
        INT intModelID PK
        NVARCHAR nvcModelName
    }

    tblComputer {
        INT intComputerID PK
        INT intModelID FK
    }

    tblComponent {
        INT intComponentID PK
        NVARCHAR nvcComponentName
        NVARCHAR nvcComponentType
    }

    tblModelComponentDefault {
        INT intModelID FK
        INT intComponentID FK
        INT intQuantity
    }

    tblComputerComponentOverride {
        INT intComputerID FK
        INT intComponentID FK
        INT intQuantity
    }

    tblCourse {
        INT intCourseID PK
        NVARCHAR nvcCourseName
        INT intECTS
    }

    tblCourseType {
        INT intCourseTypeID PK
        NVARCHAR nvcCourseTypeName
    }

    tblAcademicYear {
        INT intAcademicYearID PK
        INT intYearStart
        INT intYearEnd
    }

    tblSemester {
        INT intSemesterID PK
        INT intAcademicYearID FK
        INT intSemesterNumber
    }

    tblGradeType {
        INT intGradeTypeID PK
        NVARCHAR nvcGradeName
    }

    tblTimeSlot {
        INT intTimeSlotID PK
        TIME tStartTime
        TIME tEndTime
    }

    tblDayOfWeek {
        INT intDayOfWeekID PK
        NVARCHAR nvcDayName
    }

    tblCourseEdition {
        INT intCourseEditionID PK
        INT intCourseID FK
        INT intSemesterID FK
        INT intGroupID FK
    }

    tblCourseEditionGradeComponent {
        INT intComponentID PK
        INT intCourseEditionID FK
        INT intGradeTypeID FK
    }

    tblClass {
        INT intClassID PK
        INT intCourseEditionID FK
        INT intCourseTypeID FK
    }

    tblClassLecturer {
        INT intClassLecturerID PK
        INT intClassID FK
        INT intLecturerID FK
    }

    tblStudentEnrollment {
        INT intEnrollmentID PK
        INT intStudentID FK
        INT intCourseEditionID FK
    }

    tblGrade {
        INT intGradeID PK
        INT intEnrollmentID FK
        INT intComponentID FK
        DECIMAL dcGradeValue
    }

    tblEnrollmentResult {
        INT intEnrollmentID PK
        BIT bPassed
        DECIMAL dcFinalAverage
    }

    tblPayment {
        INT intPaymentID PK
        INT intStudentID FK
        DECIMAL dcAmount
    }

    tblPaymentAuditLog {
        INT intAuditID PK
        INT intPaymentID
        NVARCHAR nvcAction
    }

    tblSchedule {
        INT intScheduleID PK
        INT intClassID FK
        INT intRoomID FK
        INT intTimeSlotID FK
        INT intDayOfWeekID FK
    }

    %% =========================
    %% RELATIONS
    %% =========================

    tblFaculty ||--o{ tblFieldOfStudy : contains
    tblFieldOfStudy ||--o{ tblSpecialization : contains
    tblFieldOfStudy ||--o{ tblGroup : contains

    tblPerson ||--|| tblPersonStudent : extends
    tblPerson ||--|| tblPersonLecturer : extends

    tblFieldOfStudy ||--o{ tblPersonStudent : assigned
    tblGroup ||--o{ tblPersonStudent : belongs
    tblFaculty ||--o{ tblPersonLecturer : employs

    tblRoom ||--o{ tblRoomEquipment : contains
    tblEquipment ||--o{ tblRoomEquipment : assigned

    tblEquipment ||--|| tblComputer : extends
    tblComputerModel ||--o{ tblComputer : defines

    tblComputerModel ||--o{ tblModelComponentDefault : has
    tblComponent ||--o{ tblModelComponentDefault : default

    tblComputer ||--o{ tblComputerComponentOverride : overrides
    tblComponent ||--o{ tblComputerComponentOverride : component

    tblAcademicYear ||--o{ tblSemester : contains

    tblCourse ||--o{ tblCourseEdition : offered
    tblSemester ||--o{ tblCourseEdition : semester
    tblGroup ||--o{ tblCourseEdition : assigned

    tblCourseEdition ||--o{ tblCourseEditionGradeComponent : defines
    tblGradeType ||--o{ tblCourseEditionGradeComponent : typed

    tblCourseEdition ||--o{ tblClass : contains
    tblCourseType ||--o{ tblClass : type

    tblClass ||--o{ tblClassLecturer : assigned
    tblPersonLecturer ||--o{ tblClassLecturer : teaches

    tblPersonStudent ||--o{ tblStudentEnrollment : enrolls
    tblCourseEdition ||--o{ tblStudentEnrollment : contains

    tblStudentEnrollment ||--o{ tblGrade : receives
    tblCourseEditionGradeComponent ||--o{ tblGrade : evaluates

    tblStudentEnrollment ||--|| tblEnrollmentResult : result

    tblPersonStudent ||--o{ tblPayment : pays

    tblClass ||--o{ tblSchedule : scheduled
    tblRoom ||--o{ tblSchedule : hosted
    tblTimeSlot ||--o{ tblSchedule : slot
    tblDayOfWeek ||--o{ tblSchedule : occurs

    %% =========================
    %% TRIGGERS
    %% =========================

    trg_RoomConflict {
        AFTER INSERT_UPDATE
        "Prevents room conflicts"
    }

    trg_LecturerScheduleConflict {
        AFTER INSERT_UPDATE
        "Prevents lecturer overlap"
    }

    trg_GroupScheduleConflict {
        AFTER INSERT_UPDATE
        "Prevents group overlap"
    }

    trg_MaxStudentsReached {
        AFTER INSERT
        "Checks class capacity"
    }

    trg_DuplicatePassedCourse {
        AFTER INSERT
        "Blocks passed course reenrollment"
    }

    trg_GradeExceedsComponentMaximum {
        AFTER INSERT_UPDATE
        "Checks grade max value"
    }

    trg_FinalCourseStatus {
        AFTER INSERT_UPDATE
        "Calculates pass/fail status"
    }

    trg_PaymentAudit {
        AFTER I_U_D
        "Logs payment operations"
    }

    trg_SemesterDateOverlap {
        AFTER INSERT_UPDATE
        "Prevents semester overlap"
    }

    trg_TimeSlotOverlap {
        AFTER INSERT_UPDATE
        "Prevents slot overlap"
    }

    trg_GenerateStudentEmail {
        AFTER INSERT
        "Generates student email"
    }

    trg_StudentStatusCleanup {
        AFTER UPDATE
        "Removes inactive student schedules"
    }

    trg_ComputerRequiresComponents {
        AFTER INSERT
        "Validates required components"
    }

    %% =========================
    %% TRIGGER CONNECTIONS
    %% =========================

    tblSchedule ||--|| trg_RoomConflict : fires
    tblSchedule ||--|| trg_LecturerScheduleConflict : fires
    tblSchedule ||--|| trg_GroupScheduleConflict : fires

    tblStudentEnrollment ||--|| trg_MaxStudentsReached : fires
    tblStudentEnrollment ||--|| trg_DuplicatePassedCourse : fires

    tblGrade ||--|| trg_GradeExceedsComponentMaximum : fires
    tblGrade ||--|| trg_FinalCourseStatus : fires

    tblPayment ||--|| trg_PaymentAudit : fires

    tblSemester ||--|| trg_SemesterDateOverlap : fires

    tblTimeSlot ||--|| trg_TimeSlotOverlap : fires

    tblPersonStudent ||--|| trg_GenerateStudentEmail : fires

    tblPerson ||--|| trg_StudentStatusCleanup : fires

    tblComputer ||--|| trg_ComputerRequiresComponents : fires

```
```mermaid
---
config:
  layout: elk
---
classDiagram
direction TB

class spEnrollStudentToCourse {
    <<PROCEDURE>>
    +Enroll student into course edition
}

class spRemoveStudentEnrollment {
    <<PROCEDURE>>
    +Remove enrollment
}

class spTransferStudentGroup {
    <<PROCEDURE>>
    +Transfer student between groups
}

class spAssignGrade {
    <<PROCEDURE>>
    +Assign grade
}

class spUpdateGrade {
    <<PROCEDURE>>
    +Update grade
}

class spCalculateStudentAverage {
    <<PROCEDURE>>
    +Calculate student average
}

class spGenerateTranscript {
    <<PROCEDURE>>
    +Generate transcript
}

class spAssignClassRoom {
    <<PROCEDURE>>
    +Schedule class
}

class spGenerateGroupSchedule {
    <<PROCEDURE>>
    +Generate group schedule
}

class spGenerateLecturerSchedule {
    <<PROCEDURE>>
    +Generate lecturer schedule
}

class spFindAvailableRooms {
    <<PROCEDURE>>
    +Find available rooms
}

class spCreateCourseEdition {
    <<PROCEDURE>>
    +Create course edition
}

class spAssignLecturerToClass {
    <<PROCEDURE>>
    +Assign lecturer to class
}

class spCreateClass {
    <<PROCEDURE>>
    +Create class
}

class spRegisterPayment {
    <<PROCEDURE>>
    +Register payment
}

class spCalculateStudentDebt {
    <<PROCEDURE>>
    +Calculate student debt
}

class spGetTopStudents {
    <<PROCEDURE>>
    +Generate top students report
}

class spGetFailedStudents {
    <<PROCEDURE>>
    +Generate failed students report
}

class spGetRoomUtilization {
    <<PROCEDURE>>
    +Generate room utilization report
}

class spGetLecturerWorkload {
    <<PROCEDURE>>
    +Generate lecturer workload report
}

class spAssignEquipmentToRoom {
    <<PROCEDURE>>
    +Assign equipment to room
}

class spCreateComputer {
    <<PROCEDURE>>
    +Create computer
}

class spAddComputerComponent {
    <<PROCEDURE>>
    +Add computer component override
}

class spDeactivateStudent {
    <<PROCEDURE>>
    +Deactivate student
}

class spArchiveSemester {
    <<PROCEDURE>>
    +Archive semester
}

class spRebuildIndexes {
    <<PROCEDURE>>
    +Rebuild fragmented indexes
}

class spGenerateAuditReport {
    <<PROCEDURE>>
    +Generate audit report
}

spEnrollStudentToCourse --> tblStudentEnrollment
spEnrollStudentToCourse --> tblPersonStudent
spEnrollStudentToCourse --> tblCourseEdition
spEnrollStudentToCourse --> tblClass

spRemoveStudentEnrollment --> tblStudentEnrollment
spRemoveStudentEnrollment --> tblGrade

spTransferStudentGroup --> tblPersonStudent
spTransferStudentGroup --> tblStudentEnrollment
spTransferStudentGroup --> tblCourseEdition

spAssignGrade --> tblGrade
spAssignGrade --> tblStudentEnrollment
spAssignGrade --> tblCourseEditionGradeComponent

spUpdateGrade --> tblGrade
spUpdateGrade --> tblCourseEditionGradeComponent

spCalculateStudentAverage --> tblGrade
spCalculateStudentAverage --> tblStudentEnrollment
spCalculateStudentAverage --> tblPersonStudent

spGenerateTranscript --> tblGrade
spGenerateTranscript --> tblEnrollmentResult
spGenerateTranscript --> tblCourseEdition
spGenerateTranscript --> tblSemester

spAssignClassRoom --> tblSchedule
spAssignClassRoom --> tblRoom
spAssignClassRoom --> tblClass
spAssignClassRoom --> tblClassLecturer

spGenerateGroupSchedule --> tblSchedule
spGenerateGroupSchedule --> tblGroup
spGenerateGroupSchedule --> tblRoom

spGenerateLecturerSchedule --> tblSchedule
spGenerateLecturerSchedule --> tblClassLecturer
spGenerateLecturerSchedule --> tblPersonLecturer

spFindAvailableRooms --> tblRoom
spFindAvailableRooms --> tblSchedule

spCreateCourseEdition --> tblCourseEdition
spCreateCourseEdition --> tblCourse
spCreateCourseEdition --> tblSemester
spCreateCourseEdition --> tblGroup

spAssignLecturerToClass --> tblClassLecturer
spAssignLecturerToClass --> tblSchedule

spCreateClass --> tblClass
spCreateClass --> tblCourseEdition
spCreateClass --> tblCourseType

spRegisterPayment --> tblPayment
spRegisterPayment --> tblPersonStudent

spCalculateStudentDebt --> tblPayment
spCalculateStudentDebt --> tblPersonStudent

spGetTopStudents --> tblGrade
spGetTopStudents --> tblStudentEnrollment

spGetFailedStudents --> tblGrade
spGetFailedStudents --> tblPersonStudent

spGetRoomUtilization --> tblRoom
spGetRoomUtilization --> tblSchedule
spGetRoomUtilization --> tblStudentEnrollment

spGetLecturerWorkload --> tblClassLecturer
spGetLecturerWorkload --> tblStudentEnrollment

spAssignEquipmentToRoom --> tblRoomEquipment
spAssignEquipmentToRoom --> tblRoom
spAssignEquipmentToRoom --> tblEquipment

spCreateComputer --> tblEquipment
spCreateComputer --> tblComputer
spCreateComputer --> tblComputerComponentOverride

spAddComputerComponent --> tblComputerComponentOverride
spAddComputerComponent --> tblComponent

spDeactivateStudent --> tblPerson
spDeactivateStudent --> tblStudentEnrollment

spArchiveSemester --> tblSemester
spArchiveSemester --> tblEnrollmentResult
spArchiveSemester --> tblStudentEnrollment

spRebuildIndexes --> tblStudentEnrollment
spRebuildIndexes --> tblGrade
spRebuildIndexes --> tblSchedule

spGenerateAuditReport --> tblPaymentAuditLog
```
```mermaid
---
config:
  layout: elk
---
classDiagram
direction TB

class vwStudentCurrentCourses {
    <<VIEW>>
    +intPersonID
    +nvcFullName
    +nvcStudentIndex
    +nvcCourseName
    +intYearStart
    +intYearEnd
    +intSemesterNumber
    +nvcGroupName
    +nvcCourseTypeName
    +nvcClassName
    +nvcLecturerFullName
    +nvcTitle
}

class vwStudentGrades {
    <<VIEW>>
    +intStudentID
    +nvcFullName
    +nvcStudentIndex
    +nvcCourseName
    +nvcGradeComponentType
    +dcGradeValue
    +dtDateAssigned
}

class vwStudentAverageGrade {
    <<VIEW>>
    +intStudentID
    +nvcFullName
    +dcAverageGrade
    +intTotalGrades
}

class vwStudentsAtRisk {
    <<VIEW>>
    +intStudentID
    +nvcFullName
    +bHasFailingGrade
    +bNoPaymentOnRecord
}

class vwStudentSchedule {
    <<VIEW>>
    +intGroupID
    +nvcGroupName
    +nvcCourseName
    +nvcCourseTypeName
    +nvcClassName
    +nvcRoomName
    +nvcDayName
    +tStartTime
    +tEndTime
}

class vwLecturerSchedule {
    <<VIEW>>
    +intLecturerID
    +nvcFullName
    +nvcCourseName
    +nvcCourseTypeName
    +nvcClassName
    +nvcRoomName
    +nvcDayName
    +tStartTime
    +tEndTime
}

class vwLecturerWorkload {
    <<VIEW>>
    +intLecturerID
    +nvcFullName
    +intTotalClasses
    +intUniqueCourses
    +intTotalGroups
}

class vwCourseEditions {
    <<VIEW>>
    +intCourseEditionID
    +nvcCourseName
    +intECTS
    +nvcGroupName
    +nvcClassName
    +nvcCourseTypeName
}

class vwCourseCompletionRates {
    <<VIEW>>
    +intCourseEditionID
    +nvcCourseName
    +intTotalEnrolled
    +intPassed
    +intFailed
    +dcPassRatePct
}

class vwCourseGradeDistribution {
    <<VIEW>>
    +intCourseEditionID
    +nvcCourseName
    +dcAverageGrade
    +dcMinGrade
    +dcMaxGrade
    +intFailedCount
}

class vwECTSSummary {
    <<VIEW>>
    +intStudentID
    +nvcFullName
    +intPassedCourses
    +intTotalECTS
}

class vwRoomSchedule {
    <<VIEW>>
    +intRoomID
    +nvcRoomName
    +nvcDayName
    +tStartTime
    +tEndTime
    +nvcCourseName
}

class vwRoomUtilization {
    <<VIEW>>
    +intRoomID
    +nvcRoomName
    +intScheduledSlots
    +dcAvgCapacityUsedPct
}

class vwAvailableRooms {
    <<VIEW>>
    +intRoomID
    +nvcRoomName
    +nvcDayName
    +tStartTime
    +tEndTime
}

class vwScheduleConflicts {
    <<VIEW>>
    +nvcConflictType
    +nvcConflictEntity
    +nvcDayName
    +tStartTime
    +tEndTime
    +intClassID_A
    +intClassID_B
}

class vwClassCapacity {
    <<VIEW>>
    +intClassID
    +nvcClassName
    +intClassMaxStudents
    +intCurrentEnrollment
    +intRemainingSeats
}

class vwStudentPayments {
    <<VIEW>>
    +intStudentID
    +nvcFullName
    +dcAmount
    +dPaymentDate
    +dcRunningTotal
}

class vwOutstandingPayments {
    <<VIEW>>
    +intStudentID
    +nvcFullName
    +dcTotalPaid
    +intPaymentCount
}

class vwActiveStudents {
    <<VIEW>>
    +intStudentID
    +nvcFullName
    +nvcStudentIndex
    +nvcStudentEmail
    +nvcFieldOfStudyName
    +nvcGroupName
    +nvcFacultyName
}
```
## Opis diagramu

Diagram ERD przedstawia pełną strukturę relacyjną systemu dziekanatowego wraz z:

- kluczami głównymi,
- kluczami obcymi,
- relacjami jeden-do-wielu,
- relacjami wiele-do-wielu.

Najważniejsze relacje:

- Faculty → FieldOfStudy → Specialization → Group
- Student → Enrollment → Grade
- CourseEdition → Class → Schedule
- Room → RoomEquipment
- Equipment → Computer

## Uzasadnienie

Diagram ERD umożliwia:

- wizualną analizę zależności,
- szybsze wykrywanie błędów projektowych,
- dokumentację architektury systemu,
- łatwiejszą rozbudowę projektu.

W projekcie zastosowano pełną integralność referencyjną przy pomocy kluczy obcych.
> Z powodu ogromu bazy danych zalecane jest przeglądanie diagramu przy użyciu wybranego programu do diagramów Mermaid

---

# 5. Widoki (Views)

## 5.1 Widok aktywnych studentów

### Widok

`vwActiveStudents`

### Cel

Wyświetlanie wszystkich aktywnych studentów wraz z:

- numerem indeksu,
- kierunkiem,
- grupą,
- wydziałem.

### Uzasadnienie

Widok został utworzony w celu:

- uproszczenia często wykonywanych zapytań,
- oddzielenia logiki JOIN od użytkownika końcowego,
- poprawy czytelności kodu.

Widok realizuje wymaganie projektowe dotyczące listy aktywnych studentów.

### Przykładowe użycie

```sql
SELECT      *
FROM        vwActiveStudents
ORDER BY    FieldOfStudy, 
            LastName, 
            FirstName;
```

---

## 5.2 Widok harmonogramu studentów

### Widok

`vwStudentSchedule`

### Cel

Prezentacja pełnego harmonogramu zajęć studentów.

### Uzasadnienie

Widok agreguje dane pochodzące z wielu tabel:

- grup,
- sal,
- przedmiotów,
- wykładowców,
- harmonogramu.

Dzięki temu użytkownik końcowy nie musi samodzielnie tworzyć złożonych zapytań JOIN.

---

## 5.3 Widok ocen studentów

### Widok

`vwStudentGrades`

### Cel

Prezentacja ocen studentów wraz z kontekstem przedmiotu i semestru.

### Uzasadnienie

Widok upraszcza raportowanie oraz analizę wyników studentów.

---

# 6. Zapytania SELECT

## 6.1 Lista aktywnych studentów

### Zapytanie

```sql
SELECT
    ps.vcIndexNumber,
    p.vcFirstName,
    p.vcLastName,
    fos.vcName AS FieldOfStudy

FROM tblPerson p

INNER JOIN tblPersonStudent ps    ON p.intPersonID          = ps.intPersonID
INNER JOIN tblFieldOfStudy fos    ON ps.intFieldOfStudyID   = fos.intFieldOfStudyID

WHERE p.bitIsActive = 1

ORDER BY fos.vcName, p.vcLastName, p.vcFirstName;
```

### Uzasadnienie

Zapytanie realizuje wymaganie projektowe dotyczące listy aktywnych studentów.

Sortowanie po kierunku, nazwisku i imieniu poprawia czytelność danych oraz ułatwia pracę dziekanatu.

---

## 6.2 Harmonogram zajęć dla podgrupy IV semestru Informatyki

### Zapytanie

```sql
SELECT
    g.vcGroupName,
    c.vcCourseName,
    d.vcDayName,
    ts.tStartTime,
    ts.tEndTime,
    r.vcRoomNumber

FROM tblSchedule s

INNER JOIN tblClass cl          ON s.intClassID             = cl.intClassID
INNER JOIN tblCourseEdition ce  ON cl.intCourseEditionID    = ce.intCourseEditionID
INNER JOIN tblCourse c          ON ce.intCourseID           = c.intCourseID
INNER JOIN tblGroup g           ON ce.intGroupID            = g.intGroupID
INNER JOIN tblSemester sem      ON ce.intSemesterID         = sem.intSemesterID
INNER JOIN tblFieldOfStudy fos  ON g.intFieldOfStudyID      = fos.intFieldOfStudyID
INNER JOIN tblDayOfWeek d       ON s.intDayOfWeekID         = d.intDayOfWeekID
INNER JOIN tblTimeSlot ts       ON s.intTimeSlotID          = ts.intTimeSlotID
INNER JOIN tblRoom r            ON s.intRoomID              = r.intRoomID

WHERE fos.vcName = 'Informatyka'
    AND g.intStudySemester = 4
    AND GETDATE() BETWEEN sem.dStartDate AND sem.dEndDate
    AND g.vcGroupName = 'INF-4A'

ORDER BY d.intDayOfWeekID, ts.tStartTime;
```

### Uzasadnienie

Zapytanie zostało zaprojektowane jako uniwersalne.

Zastosowanie warunku:

```sql
GETDATE() BETWEEN sem.dStartDate AND sem.dEndDate
```

umożliwia automatyczne pobieranie wyłącznie bieżącego semestru bez konieczności ręcznej modyfikacji zapytania.

Takie rozwiązanie pozwala zachować pełną historię harmonogramów przy jednoczesnym pobieraniu wyłącznie aktualnych danych.

---

## 6.3 Studenci Psychologii z niezerowym saldem

### Zapytanie

```sql
SELECT
    ps.vcIndexNumber,
    p.vcFirstName,
    p.vcLastName,
    SUM(pay.decAmount) AS Balance

FROM tblPerson p

INNER JOIN tblPersonStudent ps    ON p.intPersonID          = ps.intPersonID
INNER JOIN tblFieldOfStudy fos    ON ps.intFieldOfStudyID   = fos.intFieldOfStudyID
LEFT JOIN tblPayment pay          ON p.intPersonID          = pay.intStudentID

WHERE fos.vcName = 'Psychologia'

GROUP BY
    ps.vcIndexNumber,
    p.vcFirstName,
    p.vcLastName
HAVING SUM(pay.decAmount) <> 0;
```

### Uzasadnienie

Zapytanie wykorzystuje:

- agregację,
- grupowanie,
- klauzulę HAVING.

Pozwala ono wyświetlić wyłącznie studentów posiadających niezerowe saldo opłat.

---

## 6.4 Studenci z niezaliczonym przedmiotem

### Zapytanie

```sql
SELECT
    fos.vcName AS FieldOfStudy,
    sem.intSemesterNumber,
    ps.vcIndexNumber,
    p.vcFirstName,
    p.vcLastName,
    g.intStudySemester,
    c.vcCourseName

FROM tblEnrollmentResult er

INNER JOIN tblStudentEnrollment e   ON er.intEnrollmentID   = e.intEnrollmentID
INNER JOIN tblPersonStudent ps      ON e.intStudentID       = ps.intPersonID
INNER JOIN tblPerson p              ON ps.intPersonID       = p.intPersonID
INNER JOIN tblGroup g               ON ps.intGroupID        = g.intGroupID
INNER JOIN tblFieldOfStudy fos      ON g.intFieldOfStudyID  = fos.intFieldOfStudyID
INNER JOIN tblCourseEdition ce      ON e.intCourseEditionID = ce.intCourseEditionID
INNER JOIN tblCourse c              ON ce.intCourseID       = c.intCourseID
INNER JOIN tblSemester sem          ON ce.intSemesterID     = sem.intSemesterID

WHERE er.bitPassed = 0

ORDER BY
    fos.vcName,
    g.intStudySemester,
    p.vcLastName,
    p.vcFirstName;
```

### Uzasadnienie

Zapytanie pozwala szybko identyfikować studentów posiadających niezaliczone przedmioty.

W praktyce może być wykorzystywane przez:

- dziekanat,
- opiekunów kierunków,
- systemy raportowania.

---

# 7. Triggery

## 7.1 Trigger `trg_RoomConflict`

### Cel

Blokowanie konfliktów sal.

### Uzasadnienie

Trigger uniemożliwia zapisanie dwóch zajęć w tej samej sali, w tym samym terminie.

Logika została umieszczona w bazie danych, aby:

- zapewnić integralność niezależnie od aplikacji,
- uniemożliwić obejście walidacji,
- zwiększyć bezpieczeństwo danych.

---

## 7.2 Trigger `trg_LecturerScheduleConflict`

### Cel

Blokowanie konfliktów harmonogramów wykładowców.

### Uzasadnienie

Trigger zapobiega przypisaniu wykładowcy do dwóch zajęć odbywających się jednocześnie.

---

## 7.3 Trigger `trg_GroupScheduleConflict`

### Cel

Blokowanie konfliktów harmonogramów grup studenckich.

### Uzasadnienie

Trigger uniemożliwia sytuację, w której grupa posiada dwa zajęcia jednocześnie.

---

## 7.4 Trigger `trg_FinalCourseStatus`

### Cel

Automatyczne wyliczanie statusu zaliczenia.

### Uzasadnienie

Po dodaniu lub aktualizacji ocen trigger automatycznie aktualizuje tabelę `tblEnrollmentResult`.

Dzięki temu:

- wyniki studentów są zawsze aktualne,
- ograniczona zostaje redundancja logiki aplikacyjnej,
- poprawiona zostaje wydajność raportowania.

---

## 7.5 Trigger `trg_PaymentAudit`

### Cel

Automatyczne logowanie zmian płatności.

### Uzasadnienie

Mechanizm audytu zwiększa bezpieczeństwo systemu oraz umożliwia analizę zmian historycznych.

---

# 8. Stored Procedures

## 8.1 `spEnrollStudentToCourse`

### Cel

Zapis studenta na przedmiot.

### Funkcjonalność

Procedura:

- sprawdza limit miejsc,
- wykrywa duplikaty zapisów,
- zapisuje dane do tabeli enrollment.

### Uzasadnienie

Zastosowanie procedury składowanej pozwala:

- centralizować logikę biznesową,
- ograniczyć błędy aplikacji klienckiej,
- poprawić bezpieczeństwo operacji.

---

## 8.2 `spAssignGrade`

### Cel

Przypisanie oceny studentowi.

### Funkcjonalność

Procedura:

- waliduje ocenę,
- zapisuje dane,
- uruchamia logikę triggerów.

### Uzasadnienie

Oddzielenie operacji oceniania do procedury zwiększa spójność systemu.

---

## 8.3 `spGenerateTranscript`

### Cel

Generowanie pełnego wykazu ocen studenta.

### Uzasadnienie

Procedura agreguje dane z wielu tabel i umożliwia wygenerowanie kompletnego raportu akademickiego.

---

## 8.4 `spFindAvailableRooms`

### Cel

Wyszukiwanie wolnych sal.

### Uzasadnienie

Procedura umożliwia automatyczne wyszukiwanie dostępnych zasobów uczelni.

---

# 9. Indeksy i optymalizacja

## Zastosowane indeksy

```sql
CREATE INDEX IX_Enrollment_Student  ON tblStudentEnrollment (intStudentID);

CREATE INDEX IX_Grade_Enrollment    ON tblGrade             (intEnrollmentID);

CREATE INDEX IX_Schedule_Class      ON tblSchedule          (intClassID);
```

> Wszystkie indexy są zawarte w dokumentacji rozwiązania

## Uzasadnienie

Indeksy zostały utworzone głównie na kluczach obcych wykorzystywanych w:

- JOIN,
- raportach,
- triggerach,
- procedurach składowanych.

Pozwala to:

- zmniejszyć liczbę skanów tabel,
- przyspieszyć zapytania,
- poprawić wydajność raportowania.

---

# 10. Przykładowa modyfikacja tabeli

## Modyfikowana tabela

`tblGroup`

## Zakres modyfikacji

Do tabeli dodano kolumnę:

```sql
intStudySemester TINYINT NOT NULL
```

wraz z ograniczeniem:

```sql
CHECK (intStudySemester BETWEEN 1 AND 10)
```

## Uzasadnienie modyfikacji

Początkowo tabela przechowywała jedynie nazwę grupy.

W trakcie realizacji projektu zauważono jednak konieczność rozróżnienia:

- semestru akademickiego,
- semestru toku studiów.

Dodanie kolumny `intStudySemester` umożliwiło:

- poprawne filtrowanie harmonogramów,
- realizację wymagań projektowych,
- identyfikację grup według semestru studiów,
- łatwiejsze raportowanie.

Rozwiązanie to jest bardziej elastyczne i pozwala uniknąć kodowania numeru semestru bezpośrednio w nazwie grupy.

---

# 11. Podsumowanie

Projekt przedstawia kompletny relacyjny system dziekanatowy zaimplementowany w Microsoft SQL Server.

Najważniejsze elementy projektu:

- pełna integralność referencyjna,
- zastosowanie triggerów i procedur składowanych,
- dynamiczne harmonogramy,
- rozbudowane raportowanie,
- mechanizmy audytu,
- optymalizacja przy pomocy indeksów.

Projekt został zaprojektowany w sposób umożliwiający:

- dalszą rozbudowę,
- integrację z aplikacją webową lub desktopową,
- obsługę wielu lat akademickich,
- przechowywanie historii danych.

Zastosowane rozwiązania odpowiadają rzeczywistym problemom występującym w systemach akademickich i pozwalają zachować wysoki poziom spójności oraz bezpieczeństwa danych.

> Pełna zawartość rozwiązania jest rozpisana w dokumentacji w repozytorium.