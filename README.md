# README

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

- **Application Pipeline & Search:** Track job applications across stages (`Pending`, `Interview`, `Offer`, `Rejected`) with full-text search across titles, companies, locations, descriptions, and notes.
- **Analytics Dashboard:** Real-time KPI cards (total jobs, interviews, conversion rate) and a 30-day application & interview trend chart powered by Chartkick.
- **PDF & DOCX Resume Parsing:** Upload resumes via Active Storage (`pdf-reader` and `docx`) with automated document health scoring (structure, contact signals, metrics, action verbs, and skill coverage).
- **Gemini AI Resume Coach:** Recruiter-level critique, strengths, gaps, and concrete **Before → After** bullet rewrites using `gemini-3.5-flash-lite` with strict JSON responses and response caching.
- **Gemini AI Job Fit & Interview Prep:** Compare any uploaded resume against a tracked role to generate a fit score, matching/missing skills, 5 tailored interview questions, and a custom cover letter.
- **Live Remote Job Matching:** Fetches live remote roles via public job board APIs, ranks them against extracted resume keywords, and tracks applications in one click.
- **1-Click Demo Workspace:** Pre-seeded demo account so reviewers can test every workflow immediately without creating an account.

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...
