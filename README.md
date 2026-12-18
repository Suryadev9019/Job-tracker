# Jobtogether

**Live Demo:** https://jobstogether.midmint.com *(includes a 1-Click Demo Account)*

An AI-assisted job application tracker, resume coach, and interview prep workspace built with **Ruby on Rails 8**, **PostgreSQL**, **Tailwind CSS v4**, **Google Gemini API**, and **Kamal 2**.

## Key Features

- **Application Pipeline & 1-Click Controls:** Track applications across stages (`Pending`, `Interview`, `Offer`, `Rejected`) with instant status filter pills, inline status switching on job cards, full-text search across notes/companies/locations, and 1-click **CSV export**.
- **Analytics Dashboard:** Real-time KPI cards (total jobs, interviews, conversion rate), visual pipeline breakdown bar, and a 30-day application & interview trend chart.
- **Gemini AI Quick-Fill (`/jobs/new`):** Paste raw text copied from LinkedIn, Naukri, email, or recruiter messages and automatically extract Title, Company, Location, and a clean summary.
- **Gemini AI Resume Coach (`/resumes/:id`):** Upload PDF or DOCX resumes (`pdf-reader`, `docx`, Active Storage) for automated document health checks plus recruiter-level Gemini critiques and concrete **Before → After** bullet rewrites persisted in PostgreSQL (`jsonb`).
- **Gemini AI Job Fit & Interview Prep (`/jobs/:id`):** Automatically matches stack-specific interview study resources to every job, and runs Gemini analysis for fit score (`0–100%`), skill gaps, tailored study plans, 5 role-specific interview questions, and a custom cover letter.
- **Live Remote Job Discovery (`/jobs/offers`):** Fetches live remote roles via public job board APIs, ranks them against extracted resume keywords, and saves applications in one click.
- **Production Safeguards:** Devise authentication, Pundit authorization, Rails 8 `rate_limit` on all AI endpoints, and **38 automated Minitest tests**.

## Tech Stack

- **Backend:** Ruby `3.4.4`, Rails `8.0.2`, PostgreSQL (`jsonb`), Devise, Pundit, Solid Cache / Solid Queue / Solid Cable
- **Frontend:** Hotwire (Turbo + Stimulus), Tailwind CSS v4, Chartkick
- **AI:** Google Gemini REST API (`gemini-3.5-flash-lite`, zero external SDK dependencies, structured JSON outputs)
- **Deployment:** Multi-stage ARM64 Docker + **Kamal 2** (`ghcr.io`) behind Traefik v3 with automatic Let's Encrypt HTTPS on Ubuntu 24.04

## Local Setup

```bash
bundle install
bin/rails db:prepare
```

Create a local `.env` file (gitignored) to enable live Gemini AI features:

```env
GEMINI_API_KEY=your_gemini_api_key
```

Start the development server (Rails + Tailwind watcher):

```bash
bin/dev
```

Run the test suite:

```bash
bin/rails test
```
