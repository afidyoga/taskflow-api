<div align="center">

<img src="https://img.shields.io/badge/Ruby-3.3.0-CC342D?style=for-the-badge&logo=ruby&logoColor=white" />
<img src="https://img.shields.io/badge/Rails-7.1-CC0000?style=for-the-badge&logo=ruby-on-rails&logoColor=white" />
<img src="https://img.shields.io/badge/PostgreSQL-16-316192?style=for-the-badge&logo=postgresql&logoColor=white" />
<img src="https://img.shields.io/badge/Redis-7-DC382D?style=for-the-badge&logo=redis&logoColor=white" />
<img src="https://img.shields.io/badge/Docker-Ready-2496ED?style=for-the-badge&logo=docker&logoColor=white" />
<img src="https://img.shields.io/badge/Coverage-95%25+-4c1?style=for-the-badge" />

# 🚀 TaskFlow API

**Production-grade REST API for project & task management**  
Built with Ruby on Rails 7.1 · JWT Auth · Sidekiq · Full Test Coverage

[Features](#-features) · [Architecture](#-architecture) · [Quick Start](#-quick-start) · [API Docs](#-api-documentation) · [Deployment](#-deployment)

</div>

---

## 📌 Overview

TaskFlow API is a **fully-featured project management REST API** built to demonstrate production-ready Rails engineering. It powers a multi-user task management platform with real-time updates, background job processing, and a clean, versioned API design.

This project showcases **5 years of Rails experience** through:

- Clean **service object architecture** with the Interactor pattern
- **Policy-based authorization** using Pundit
- **Comprehensive test suite** with RSpec (~95% coverage)
- **Docker + CI/CD pipeline** ready for production deployment
- **Performance-optimized** queries with N+1 prevention

---

## ✨ Features

| Feature            | Details                                               |
| ------------------ | ----------------------------------------------------- |
| 🔐 Authentication  | JWT via `devise-jwt`, token revocation, refresh       |
| 👥 Multi-tenancy   | Project workspaces with role-based membership         |
| ✅ Task Management | Subtasks, drag-and-drop ordering, tags, time tracking |
| 🔔 Notifications   | Real-time + email via `noticed` gem                   |
| ⚡ Background Jobs | Sidekiq + Redis with scheduled tasks                  |
| 📊 Analytics       | Dashboard overview, project stats, activity feed      |
| 🔍 Search & Filter | Ransack-powered full-text search and filtering        |
| 📃 API Docs        | Auto-generated Swagger UI via rswag                   |
| 🐳 Docker          | Full Docker + docker-compose setup                    |
| 🚦 CI/CD           | GitHub Actions — lint, test, build, deploy            |

---

## 🏗 Architecture

```
taskflow-api/
├── app/
│   ├── controllers/api/v1/   # Versioned API controllers
│   ├── models/               # ActiveRecord models with validations & scopes
│   ├── services/             # Business logic (Interactor pattern)
│   │   ├── auth/             # Login, register, password change
│   │   ├── tasks/            # Create, update, move
│   │   └── projects/         # Create, update, stats
│   ├── serializers/          # Blueprinter serializers with views
│   ├── policies/             # Pundit authorization policies
│   ├── workers/              # Sidekiq background workers
│   └── lib/                  # Shared modules & utilities
├── spec/
│   ├── models/               # Unit tests for models
│   ├── requests/api/v1/      # Integration/request specs
│   ├── services/             # Service object specs
│   └── factories/            # FactoryBot test factories
├── .github/workflows/        # CI/CD GitHub Actions
├── docker-compose.yml
└── Dockerfile
```

### Design Patterns Used

- **Service Objects** (Interactor) — encapsulate business logic, no fat models/controllers
- **Policy Objects** (Pundit) — clean authorization, easily testable
- **Serializer Views** (Blueprinter) — multiple response shapes per resource
- **Scopes & Query Objects** — readable, reusable ActiveRecord scopes
- **Background Processing** (Sidekiq) — non-blocking async operations

---

## ⚡ Quick Start

### Prerequisites

- Ruby 3.3.0
- PostgreSQL 16+
- Redis 7+
- Docker (optional but recommended)

### Option A — Docker (Recommended)

```bash
# 1. Clone the repo
git clone https://github.com/afidyoga/taskflow-api.git
cd taskflow-api

# 2. Copy environment variables
cp .env.example .env

# 3. Start everything
docker compose up --build

# API is live at http://localhost:3000
```

### Option B — Local Setup

```bash
# 1. Clone & install dependencies
git clone https://github.com/afidyoga/taskflow-api.git
cd taskflow-api
bundle install

# 2. Configure environment
cp .env.example .env
# Edit .env with your local database credentials

# 3. Setup database
bundle exec rails db:create db:migrate db:seed

# 4. Start Redis (in a separate terminal)
redis-server

# 5. Start Sidekiq (in a separate terminal)
bundle exec sidekiq

# 6. Start the server
bundle exec rails server

# API is live at http://localhost:3000
```

---

## 🧪 Running Tests

```bash
# Run all tests
bundle exec rspec

# Run with coverage report
COVERAGE=true bundle exec rspec

# Run specific specs
bundle exec rspec spec/models/
bundle exec rspec spec/requests/api/v1/projects_spec.rb

# Run with documentation format
bundle exec rspec --format documentation

# Security scan
bundle exec brakeman

# Linting
bundle exec rubocop
```

Expected output:

```
Finished in 12.34 seconds (files took 3.12 seconds to load)
187 examples, 0 failures, 2 pending

Coverage report generated. 95.2% covered.
```

---

## 📡 API Documentation

Interactive Swagger UI is available at:

```
http://localhost:3000/api-docs
```

### Authentication

All endpoints require a Bearer JWT token (except login/register):

```bash
# Register
curl -X POST http://localhost:3000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"user": {"email": "dev@example.com", "password": "SecurePass123!", "first_name": "Dev", "last_name": "User"}}'

# Login → get token
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"user": {"email": "dev@example.com", "password": "SecurePass123!"}}'
```

### Core Endpoints

```
# Auth
POST   /api/v1/auth/register
POST   /api/v1/auth/login
DELETE /api/v1/auth/logout
GET    /api/v1/auth/me
PATCH  /api/v1/auth/me

# Projects
GET    /api/v1/projects
POST   /api/v1/projects
GET    /api/v1/projects/:id
PATCH  /api/v1/projects/:id
DELETE /api/v1/projects/:id
PATCH  /api/v1/projects/:id/archive
GET    /api/v1/projects/:id/members
POST   /api/v1/projects/:id/members/:user_id
DELETE /api/v1/projects/:id/members/:user_id

# Tasks
GET    /api/v1/projects/:project_id/tasks
POST   /api/v1/projects/:project_id/tasks
GET    /api/v1/projects/:project_id/tasks/:id
PATCH  /api/v1/projects/:project_id/tasks/:id
DELETE /api/v1/projects/:project_id/tasks/:id
PATCH  /api/v1/projects/:project_id/tasks/:id/move
PATCH  /api/v1/projects/:project_id/tasks/:id/assign

# Dashboard
GET    /api/v1/dashboard/overview
GET    /api/v1/dashboard/my_tasks
GET    /api/v1/dashboard/activity_feed
GET    /api/v1/dashboard/statistics

# Notifications
GET    /api/v1/notifications
PATCH  /api/v1/notifications/:id
PATCH  /api/v1/notifications/mark_all_read

# Search
GET    /api/v1/search?q=keyword
```

### Response Format

All responses follow a consistent JSON structure:

```json
// Success
{
  "data": { ... },
  "meta": {
    "timestamp": "2024-09-15T10:30:00Z",
    "pagination": { "count": 50, "page": 1, "items": 25, "pages": 2 }
  }
}

// Error
{
  "error": {
    "code": "VALIDATION_FAILED",
    "message": "Validation failed",
    "details": { "name": ["can't be blank"] }
  }
}
```

---

## 🔒 Security

- **JWT Authentication** with revocation on logout (JTI strategy)
- **Pundit Policies** — every action is explicitly authorized
- **Brakeman** static analysis in CI pipeline
- **CORS** configured per environment
- **Input validation** using `dry-validation` schemas
- **SQL Injection protection** via ActiveRecord parameterized queries
- **Rack rate limiting** (configurable)

---

## 🚀 Deployment

### Fly.io

```bash
# Install flyctl
curl -L https://fly.io/install.sh | sh

# Deploy
flyctl launch
flyctl deploy

# Set secrets
flyctl secrets set SECRET_KEY_BASE=$(rails secret)
flyctl secrets set JWT_SECRET_KEY=$(openssl rand -hex 64)
flyctl secrets set DATABASE_URL=postgresql://...
```

### Render

1. Connect your GitHub repo to Render
2. Create a **Web Service** with `bundle exec puma -C config/puma.rb`
3. Create a **Background Worker** with `bundle exec sidekiq`
4. Add PostgreSQL and Redis add-ons
5. Set environment variables from `.env.example`

### Environment Variables for Production

```bash
SECRET_KEY_BASE=   # rails secret
JWT_SECRET_KEY=    # openssl rand -hex 64
DATABASE_URL=      # PostgreSQL connection string
REDIS_URL=         # Redis connection string
RAILS_ENV=production
RAILS_LOG_TO_STDOUT=true
```

---

## 📈 Performance

- **Database Indexes** on all foreign keys, frequently filtered columns
- **Bullet gem** in development to detect N+1 queries
- **Eager loading** with `includes` in all collection endpoints
- **Pagy** for efficient pagination (no COUNT(\*) on every request)
- **Redis caching** for frequently accessed data
- **Connection pooling** for both DB and Redis

---

## 🛠 Tech Stack

| Layer            | Technology                          |
| ---------------- | ----------------------------------- |
| Language         | Ruby 3.3.0                          |
| Framework        | Rails 7.1 (API mode)                |
| Database         | PostgreSQL 16                       |
| Cache/Jobs       | Redis 7 + Sidekiq 7                 |
| Auth             | Devise + devise-jwt                 |
| Authorization    | Pundit                              |
| Serialization    | Blueprinter                         |
| Validation       | dry-validation                      |
| Service Objects  | Interactor                          |
| Notifications    | Noticed                             |
| Testing          | RSpec, FactoryBot, Shoulda-Matchers |
| Coverage         | SimpleCov (≥80% enforced)           |
| Security         | Brakeman                            |
| Linting          | RuboCop + extensions                |
| Containerization | Docker + docker-compose             |
| CI/CD            | GitHub Actions                      |

---

## 👨‍💻 About the Author

Built with ❤️ by **Yoga Pratama** — Ruby on Rails Engineer with 5 years of experience building production APIs.

- 💼 [LinkedIn](https://linkedin.com/in/https://www.linkedin.com/in/mohamad-afid-yoga-pratama-putra-a446271a6/)
- 🐙 [GitHub](https://github.com/afidyoga)
- 📧 afidyoga45dr@gmail.com

---

<div align="center">
  <sub>⭐ If you found this helpful, please star the repo!</sub>
</div>
