# Access rules, for approval

No role can write stored data directly; every change goes through a microflow that checks user, desk and state.

| Data | Agent | Clerk | Supervisor |
|---|---|---|---|
| Item, history | read all | read: own desk, or in transit to own desk | read all |
| Handover | none | read: items of own desk | read all |
| Loss report | read: registered by self | read: Open, registered by self, or its item at own desk | read all |
| Category | name, active | name, active | read all |
| Desk | read | read | read |
| Staff | own record | own record | own record |

Approval: PENDING. A person approves; the builder does not.
