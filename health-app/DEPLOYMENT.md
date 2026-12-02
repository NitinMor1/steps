# Deploy the Health API and connect the mobile app

The API is packaged as a Docker image. The mobile app already accepts its API
base URL through Flutter's `API_URL` compile-time define.

## Backend container

Build the image from the backend directory:

```sh
docker build -t health-app-api ./health-app-backend
```

Run it with production environment variables supplied by the hosting provider:

- `NODE_ENV=production`
- `PORT` (use the port provided by the host; defaults to `3000`)
- `DATABASE_URL` (PostgreSQL connection URL)
- `JWT_ACCESS_SECRET` and `JWT_REFRESH_SECRET` (generate separate, random secrets)
- `JWT_ACCESS_EXPIRES_IN=15m`
- `JWT_REFRESH_EXPIRES_IN=30d`
- `GOOGLE_CLIENT_ID` if Google sign-in is enabled

Do not copy the development `.env` file to a server or commit production secrets.
The API listens on `0.0.0.0` and exposes Swagger at `/api/docs`.

## Database migration

Before switching production traffic, verify the target database's Prisma
migration history and take a backup. Then run the migration command once as a
release step using the same image and production `DATABASE_URL`:

```sh
npx prisma migrate deploy
```

The new profile health migration adds profile fields and the weight-record
table. Do not run it against a production database until its existing schema
and migration history have been checked.

## Flutter connection

Build the Android app with the deployed HTTPS API base URL, including the API
prefix:

```sh
flutter build apk --release --dart-define=API_URL=https://YOUR_API_HOST/api/v1
```

For local development, the existing `192.168.31.61` default remains in place.
Use the same deployed URL for profile, weight history, activity and auth calls.
