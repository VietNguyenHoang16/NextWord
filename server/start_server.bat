@echo off
set DATABASE_URL=postgresql://neondb_owner:npg_1gnbvOemXB6K@ep-autumn-truth-aoin9kgu-pooler.c-2.ap-southeast-1.aws.neon.tech/neondb?sslmode=require
set PORT=8080
cd /d "C:\Users\ASUS\Desktop\Ung dung\nextword\server"
echo NextWord API starting on http://localhost:8080...
dart run bin/nextword_server.dart
