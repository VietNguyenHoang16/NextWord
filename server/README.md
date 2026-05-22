# NextWord API

This small Dart API is the safe bridge between Flutter clients and PostgreSQL.
Do not put the PostgreSQL connection string inside Flutter builds.

## Run locally

PowerShell:

```powershell
$env:DATABASE_URL="postgresql://USER:PASSWORD@HOST/neondb?sslmode=require&channel_binding=require"
dart run server/bin/nextword_server.dart
```

Then run the desktop/web app against the API:

```powershell
flutter run -d windows --dart-define=NEXTWORD_API_URL=http://localhost:8080
```

For web:

```powershell
flutter run -d chrome --dart-define=NEXTWORD_API_URL=http://localhost:8080
```
