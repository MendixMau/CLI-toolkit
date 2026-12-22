# TEST-PLAN

| Id | Module | Kind | Run | Requirement | Positive control |
|---|---|---|---|---|---|
| T-01 | Desk | journey |  | A clerk registers a parcel of 10 kg at fee 5.00; the viewer reads it | T-02's fee differs |
| T-02 | Desk | journey |  | Over 10 kg the fee is 12.50 | T-01's fee differs |
| T-03 | Desk | journey |  | A parcel without a code is refused | T-01 is accepted |
| T-04 | Desk | journey |  | lane filler: register and read back | - |
| T-05 | Desk | journey |  | lane filler: register and read back | - |
| T-06 | Desk | journey |  | lane filler: register and read back | - |
| T-07 | Desk | journey |  | lane filler: register and read back | - |
| T-08 | Desk | journey |  | lane filler: register and read back | - |
| T-09 | Desk | journey |  | lane filler: register and read back | - |
| T-10 | Desk | journey |  | lane filler: register and read back | - |
| T-11 | Desk | testflow | `bash bin/warm-app.sh test Desk` | The fee rule on its own | 10 kg and 10.01 kg differ |
| T-12 | Desk | restart | `bash tests/restart.sh` | Parcels survive a restart | the count before is 1 or more |
