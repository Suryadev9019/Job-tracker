# Jobtogether

An AI-assisted job application tracker and resume coaching workspace built with **Ruby on Rails 8**, **PostgreSQL**, **Tailwind CSS**, **Google Gemini API**, and **Kamal 2**.

## Features

- **Application Pipeline & Search:** Track job applications across stages (`Pending`, `Interview`, `Offer`, `Rejected`) with full-text search across titles, companies, locations, descriptions, and notes.
- **Analytics Dashboard:** Real-time KPI cards (total jobs, interviews, conversion rate) and a 30-day application & interview trend chart powered by Chartkick.
- **PDF & DOCX Resume Parsing:** Upload resumes via Active Storage (`pdf-reader` and `docx`) with automated document health scoring (structure, contact signals, metrics, action verbs, and skill coverage).
- **Gemini AI Resume Coach:** Recruiter-level critique, strengths, gaps, and concrete **Before → After** bullet rewrites using `gemini-3.5-flash-lite` with strict JSON responses and response caching.
- **Gemini AI Job Fit & Interview Prep:** Compare any uploaded resume against a tracked role to generate a fit score, matching/missing skills, 5 tailored interview questions, and a custom cover letter.
- **Live Remote Job Matching:** Fetches live remote roles via public job board APIs, ranks them against extracted resume keywords, and tracks applications in one click.
- **1-Click Demo Workspace:** Pre-seeded demo account so reviewers can test every workflow immediately without creating an account.

## Tech Stack

- **Backend:** Ruby `3.4.4`, Rails `8.0.2`, PostgreSQL, Devise, Pundit, Solid Cache / Solid Queue / Solid Cable
- **Frontend:** Hotwire (Turbo + Stimulus), Tailwind CSS v4, Chartkick
- **AI:** Google Gemini REST API (`GeminiAiService`, zero external SDK dependencies)
- **Deployment:** Docker + Kamal 2 (zero-downtime container deploys with automatic HTTPS)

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
