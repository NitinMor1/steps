# All-in-One Health & Wellness Tracker – Backend API

NestJS + TypeScript + Prisma + PostgreSQL + Redis backend.

## Tech Stack
- **NestJS** (Modular architecture)
- **PostgreSQL** (Primary database)
- **Prisma ORM** (Schema, Migrations & Seed data)
- **Redis + Bull** (Scheduled jobs & cache)
- **JWT & bcrypt** (Authentication & password security)
- **Swagger / OpenAPI** (Interactive documentation)

## Running the Backend
1. `npm install`
2. `docker-compose up -d postgres redis`
3. `npx prisma db push` or `npx prisma migrate dev --name init`
4. `npm run prisma:seed`
5. `npm run start:dev`

Visit:
- **API**: http://localhost:3000/api/v1
- **Swagger UI**: http://localhost:3000/api/docs
