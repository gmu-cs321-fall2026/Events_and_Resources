## Asked
Asked Claude what was left to integrate Subsystem 3 with the other teams, and to fix what it could on our side.

## Produced
- NotificationsClient: when Notifications' /api/notifications/template answers 404 (it doesn't exist on their main), send the same confirmation text to their existing POST /api/inbox/notifications instead.
- WebConfig + application.properties: CORS so Tracker (localhost:8083) and Admin (localhost:9000) pages can GET /users/** and /events/** from the browser. Origins come from CORS_ALLOWED_ORIGINS.
- NotificationClientTest: 3 tests (404 falls back to the inbox, failing inbox returns false, other errors don't fall back).

## Changed or rejected
- Ran ./mvnw test locally: 148 tests pass.