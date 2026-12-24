# Hand-over

One document per use case, each with the data, the roles by page, what is built and not built, open questions and a backlog.

1. [Reading and commenting](01-read-and-comment.md)
2. [Accounts and membership](02-accounts-and-membership.md)
3. [Writing entries](03-writing.md)
4. [Comments, categories and blogroll](04-moderation-categories-links.md)
5. [Media files](05-media.md)
6. [Themes, stylesheet and templates](06-design.md)
7. [Settings, pings and maintenance](07-weblog-settings.md)
8. [Administration and tasks](08-administration.md)

How to run the app: [RUN.md](../../RUN.md).

## Before this app goes to real users

- Remove the demo users: start without `DEMO_PW` on an empty database, so that none are made. `run/start.sh` always asks for it, so production needs its own start.
- Set a password rule, get a runtime licence, and connect sign-in and mail.
- The person responsible has not approved the access rules yet. See "Security check" in `PROJECT.md`.

## Not reachable from the screens

These rules are on the server, but no screen lets a user break them, so the journey does not test them:

- The first user of an empty server becomes administrator: the demo data is always there first.
- A user name over 30 characters, and texts longer than their field: the field stops the typing.
- Deleting the default media directory: its screen has no button for it.

## Steps of the full process that a proof of concept skips

The intake interview, a style gallery page, microflow tests (`mendix app test`), the five-step journey proof and the stage gates.
