# UpGuard — AI-Powered Real-Time Website Monitoring Platform

<div align="center">

![UpGuard Banner](https://img.shields.io/badge/UpGuard-AI%20Powered%20Monitoring-00f09a?style=for-the-badge&logo=heartbeat)
![Status](https://img.shields.io/badge/Status-Active-00f09a?style=for-the-badge)
![Node](https://img.shields.io/badge/Node.js-18%2B-339933?style=for-the-badge&logo=node.js)
![React](https://img.shields.io/badge/React-18-61DAFB?style=for-the-badge&logo=react)
![TypeScript](https://img.shields.io/badge/TypeScript-5-3178C6?style=for-the-badge&logo=typescript)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-14%2B-336791?style=for-the-badge&logo=postgresql)

**UpGuard** monitors your websites 24/7 across 5 global regions, detects anomalies using machine learning, predicts failures before they happen, and sends instant alerts via Email, Discord, and Slack.

</div>

---

## 📁 Monorepo Structure

```
Upgurd-Monitor/
├── Backend/          # Node.js + TypeScript API, Workers & AI/ML Engine
├── Frontend/         # React 18 + Vite Dashboard
├── start.ps1         # One-click startup script (Windows)
├── stop.ps1          # One-click stop script
├── .env.example      # Environment variables template
├── PROJECT_ARCHITECTURE_GUIDE.md
├── UPGUARD_AI_ML_VERIFICATION_AND_PRESENTATION_GUIDE.md
└── RUN_ME_AIML_GUIDE.txt
```

---

## 🤖 AI/ML Engines

UpGuard includes **5 proprietary machine learning algorithms** that run silently in the background:

| # | Algorithm | What it does |
|---|---|---|
| 1 | **Decision Tree Classifier** | Diagnoses WHY a website failed (DNS, TLS, Port Blocked, Server Error) |
| 2 | **Dual Anomaly Detector** | Z-Score + IQR stats filter to catch latency spikes with zero false alerts |
| 3 | **Isolation Forest** | Multi-dimensional outlier detection across latency, body size, and status code |
| 4 | **ARIMA Capacity Forecaster** | Predicts how many days until your server gets overloaded |
| 5 | **K-Means Incident Clustering** | Groups related outages to suppress notification spam |

> 🧠 Visit the **AI/ML Brain Engine Dashboard** at `/ai-dashboard` to see live data and animated visual simulators for all 5 models!

---

## ⚡ Quick Start (Full Setup)

### Prerequisites
- [Node.js v18+](https://nodejs.org/)
- [PostgreSQL 14+](https://www.postgresql.org/download/) running locally

---

### Step 1 — Clone the repo
```bash
git clone https://github.com/vinay-clutch/Upgurd-Monitor.git
cd Upgurd-Monitor
```

---

### Step 2 — Set up Backend

```bash
cd Backend
npm install
```

Create your `.env` file:
```bash
copy .env.example .env
```

Open `.env` and fill in your values:
```env
CLIENT_URL="http://localhost:5173"
DATABASE_URL="postgresql://postgres@localhost:5432/upguard?sslmode=disable"
JWT="any_long_random_secret_here"
Mail_API="re_your_resend_api_key"
NODE_ENV="development"
PORT="8080"
REDIS_URL="rediss://default:password@your-upstash-host:6379"
REGION_ID="us-east-1"
SESSION_SECRET="any_long_random_secret_here"
WORKER_ID="worker-1"
GOOGLE_CLIENT_ID="your_google_client_id.apps.googleusercontent.com"
GOOGLE_CLIENT_SECRET="your_google_client_secret"
```

Set up your local database:
```bash
# Create the database
psql -U postgres -c "CREATE DATABASE upguard;"

# Push the schema
npx prisma db push

# Seed monitoring regions
npm run seed
```

---

### Step 3 — Set up Frontend

Open a **new terminal**:
```bash
cd Frontend
npm install
```

---

### Step 4 — Start Everything

**Option A — One-click (Windows PowerShell):**
```powershell
# From the root folder
.\start.ps1
```
This auto-launches 4 separate terminal windows for you.

**Option B — Manual (4 terminals):**

```bash
# Terminal 1 — Backend API (port 8080)
cd Backend
npm run dev

# Terminal 2 — Website Monitor Worker
cd Backend
npm run worker

# Terminal 3 — AI/ML Analytics Worker
cd Backend
npm run analytics

# Terminal 4 — Frontend (port 5173)
cd Frontend
npm run dev
```

---

### Step 5 — Open in browser
```
http://localhost:5173
```

Register an account → Add your first website → Watch the AI start working! 🎉

---

## 🖥️ Pages & Navigation

| URL | Page | Description |
|---|---|---|
| `/` | Landing | Marketing homepage |
| `/dashboard` | Dashboard | All monitored websites with live status |
| `/ai-dashboard` | 🧠 AI/ML Engine | Visual simulator for all 5 ML algorithms |
| `/website/:id` | Website Details | Full detail view + AI root cause + forecast |
| `/websites/:id/analytics` | Analytics | Enable RUM + tracker script |
| `/websites/:id/rum` | RUM Live Feed | Live visitors + frontend exception tracker |
| `/websites/:id/incidents` | Incidents | Full incident history |
| `/websites/:id/security` | Security Scan | HTTP security header analysis |
| `/status/:username` | Public Status | Share uptime status publicly |
| `/profile` | Profile | Account settings + Discord/Slack integrations |

---

## 🔌 Backend API Reference

| Method | Endpoint | Description |
|---|---|---|
| POST | `/auth/register` | Create account |
| POST | `/auth/login` | Login and get JWT |
| GET | `/websites` | List all monitored websites |
| POST | `/websites` | Add a website to monitor |
| GET | `/websites/:id/status` | Full website status with AI data |
| GET | `/websites/:id/ssl` | SSL certificate analysis |
| GET | `/websites/:id/security` | HTTP security headers scan |
| GET | `/websites/:id/incidents` | Incident history |
| GET | `/websites/aiml/stats` | AI/ML dashboard live data |
| GET | `/websites/remediation/suggest` | Smart fix recommendations |
| GET | `/analytics/:id/live-count` | Live visitor count (RUM) |

---

## 🏗️ Tech Stack

| Layer | Technology |
|---|---|
| Frontend | React 18, Vite, Framer Motion, Tailwind CSS |
| Backend | Node.js, TypeScript, Express.js |
| Database | PostgreSQL + Prisma ORM |
| Real-time | Socket.IO |
| Queue | Upstash Redis + BullMQ |
| Email | Resend API |
| Auth | JWT + Google OAuth 2.0 |
| AI/ML | Custom algorithms in `aimlService.ts` |

---

## 🧪 Verify AI/ML is Working

After running the AI analytics worker for a few minutes, connect to your PostgreSQL database and run:

```sql
-- See detected latency anomalies
SELECT * FROM "AnomalyEvent";

-- See capacity saturation forecasts
SELECT * FROM "CapacityForecast";

-- See correlated outage clusters
SELECT * FROM "IncidentCluster";
```

Or just visit the live **AI/ML Brain Engine Dashboard** at: `http://localhost:5173/ai-dashboard`

---

## 📜 Backend npm Scripts

```bash
npm run dev        # Start API server with hot reload
npm run build      # Compile TypeScript
npm run worker     # Website monitoring worker (checks sites every 30s)
npm run analytics  # AI/ML analytics worker (runs every 10s)
npm run pusher     # Redis queue pusher
npm run seed       # Seed monitoring regions to database
```

---

## 🔑 Getting API Keys (Free Tiers Available)

| Service | Purpose | Get Key |
|---|---|---|
| [Resend](https://resend.com) | Email alerts | Free 3000 emails/month |
| [Upstash](https://upstash.com) | Redis queue | Free 10k commands/day |
| [Google Cloud](https://console.cloud.google.com) | OAuth login | Free |
| [Neon](https://neon.tech) | Cloud PostgreSQL (optional) | Free 0.5GB |

---

## 📄 License

MIT — Free to use, modify, and distribute.
