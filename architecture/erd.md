# Entities

```mermaid
erDiagram
    AppUser }o--|| District : ""
    Establishment }o--|| District : ""
    ContactLink }o--|| AppUser : ""
    ContactLink }o--|| Establishment : ""
    Conflict }o--|| AppUser : ""
    Conflict }o--|| Establishment : ""
    ChecklistQuestion }o--|| ChecklistVersion : ""
    Inspection }o--|| Establishment : ""
    Inspection }o--|| AppUser : ""
    Inspection }o--|| ChecklistVersion : ""
    Answer }o--|| Inspection : ""
    Answer }o--|| ChecklistQuestion : ""
    Sample }o--|| Inspection : ""
    LabLogLine }o--|| Sample : ""
    CorrectiveAction }o--|| Inspection : ""
    ExtensionRequest }o--|| CorrectiveAction : ""
    Penalty }o--|| Inspection : ""
```
