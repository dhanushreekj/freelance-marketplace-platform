# Freelance Marketplace Platform

A full-stack web platform that connects **clients** who need work done with **freelancers** who bid on it. It covers the whole lifecycle: posting a project, bidding, hiring, chatting in real time, tracking milestones, paying through an escrow wallet and leaving reviews. Admins moderate users and reports from a dashboard.

**Tech stack:** React (Vite) · Node.js · Express · MySQL · Socket.io · JWT

---

## Features

**Clients**
- Post, edit and delete projects with a budget, deadline and required skills
- Review incoming bids, ranked by a smart score (price, rating, delivery speed)
- Get freelancer recommendations for a project (TF-IDF + cosine similarity)
- Accept a bid. The project is assigned and all other bids are rejected automatically
- Fund the project into escrow from a wallet; payment is released when the project completes

**Freelancers**
- Profile with title, bio, hourly rate, skills, resume and portfolio uploads
- Browse and filter open projects (skill, budget, search, sort, pagination)
- See recommended projects that match your skills
- Bid with a price suggestion based on similar past projects
- Track milestones and project progress, and receive payments in your wallet

**Everyone**
- Real-time one-to-one chat and live notifications (Socket.io)
- Ratings and reviews after a project is completed
- Public freelancer profiles

**Admin**
- Dashboard with charts: users by role, projects by status, monthly projects, top freelancers
- Block or unblock users (blocked users lose access on their very next request)
- View all projects and resolve user reports

**Security**
- Passwords hashed with bcrypt, JWT authentication with role-based access
- Login rate limiting, Helmet security headers, input validation with express-validator

---

## Project structure

```
backend/
  server.js              entry point (HTTP + Socket.io)
  schema.sql             database tables + starter skills
  src/
    config/db.js         MySQL connection pool
    controllers/         request handlers (auth, projects, bids, wallet ...)
    routes/              REST API routes under /api
    middleware/          JWT auth, file upload, validation
    services/            recommender (TF-IDF), wallet/escrow, notifications, mailer
    sockets/             real-time chat
  create-admin.js        creates the admin account
  seed-*.js              demo freelancers, projects and bids
frontend/
  src/
    pages/               Home, Browse, Project detail, Chat, Wallet, Admin ...
    components/          Navbar, panels for milestones, payments, reviews ...
    context/             auth, socket and toast state
docs/                    ER diagram and project scope
```

---

## Getting started

### Prerequisites
- Node.js 18+
- MySQL 8

### 1. Create the database
```bash
mysql -u root -p < backend/schema.sql
```
This creates the `freelance_marketplace` database, all tables and a starter list of skills.

### 2. Configure the backend
Create `backend/.env`:
```env
PORT=5000
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_mysql_password
DB_NAME=freelance_marketplace
JWT_SECRET=any_long_random_string
APP_URL=http://localhost:5173
```

### 3. Start the backend
```bash
cd backend
npm install
npm run dev
```
You should see `Server running on http://localhost:5000` and `MySQL connected`.

### 4. (Optional) Load demo data
```bash
node create-admin.js        # admin@test.com / admin123
node seed-freelancers.js    # 7 demo freelancers, password 123456
```
To load demo projects, first register a **client** account with the email `client@test.com` in the app, then run:
```bash
node seed-projects.js
node seed-bids.js
```

### 5. Start the frontend
In a second terminal:
```bash
cd frontend
npm install
npm run dev
```
Open **http://localhost:5173**.

---

## How the recommender works
Each project and each freelancer is turned into a text document (title, description or bio, and skills). Words are weighted with **TF-IDF**, so rare and specific terms count for more than common ones. The **cosine similarity** between a project vector and a freelancer vector gives a text-match score. Freelancers are then ranked by a weighted score:

| Factor | Weight |
|---|---|
| Skill match | 0.40 |
| TF-IDF text similarity | 0.25 |
| Average rating | 0.15 |
| Experience | 0.10 |
| Completed projects | 0.10 |

For freelancers, recommended projects use `0.6 × skill match + 0.4 × text similarity`. Bids on a project are ranked by `0.4 × price + 0.35 × rating + 0.25 × delivery speed`.

`backend/compare-recommender.js <projectId>` prints the TF-IDF ranking next to the older rule-based ranking, so the two can be compared.

---

## Database
17 tables: `users`, `freelancer_profiles`, `client_profiles`, `skills`, `freelancer_skills`, `projects`, `project_skills`, `bids`, `assigned_projects`, `milestones`, `reviews`, `payments`, `wallet_transactions`, `messages`, `notifications`, `portfolios`, `reports`. See [docs/docs/er-diagram.md](docs/docs/er-diagram.md) for the ER diagram.

## Future enhancements
- Real payment gateway integration
- Deployment (Render / Railway + hosted MySQL)
- Video calls and mobile app
