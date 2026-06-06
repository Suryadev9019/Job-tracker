# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

require "stringio"

demo_user = User.find_or_initialize_by(email: "demo@jobtracker.test")
demo_user.password = "password123"
demo_user.password_confirmation = "password123"
demo_user.city = "Bengaluru"
demo_user.address = "Koramangala, Bengaluru"
demo_user.save!

resume_text = <<~TEXT
  Priya Sharma
  Bengaluru, India
  priya.sharma@example.com
  linkedin.com/in/priyasharma

  Summary
  Backend-focused software developer with experience building Rails APIs, dashboards, and PostgreSQL-backed applications.

  Experience
  Built internal tools with Ruby on Rails and PostgreSQL.
  Improved API response times and automated reporting workflows.

  Skills
  Ruby, Rails, PostgreSQL, JavaScript, Tailwind, Docker, REST API, Testing

  Projects
  Job Tracker dashboard with resume matching and live job recommendations.
TEXT

resume = demo_user.resumes.find_or_initialize_by(title: "Backend Resume 2026")

if !resume.file.attached?
  resume.file.attach(
    io: StringIO.new("%PDF-1.4\n% Demo resume seed file for Job Tracker\n"),
    filename: "backend_resume_2026.pdf",
    content_type: "application/pdf"
  )
end

resume.extracted_text = resume_text
resume.save!

jobs_seed_data = [
  { title: "Backend Developer", company: "Stripe", location: "Bengaluru", status: "pending", applied_on: Date.current - 12, created_at: 12.days.ago, description: "Rails backend role focused on APIs, billing flows, and PostgreSQL performance." },
  { title: "Software Engineer", company: "Atlassian", location: "Remote", status: "interview", applied_on: Date.current - 9, created_at: 9.days.ago, description: "Platform engineering role with Ruby services, dashboards, and internal tooling." },
  { title: "Full Stack Developer", company: "Freshworks", location: "Chennai", status: "pending", applied_on: Date.current - 7, created_at: 7.days.ago, description: "Product team role across Rails, JavaScript, and customer-facing workflow automation." },
  { title: "Platform Engineer", company: "Razorpay", location: "Bengaluru", status: "rejected", applied_on: Date.current - 5, created_at: 5.days.ago, description: "Infrastructure-heavy engineering role with APIs, observability, and payment systems." },
  { title: "Ruby on Rails Developer", company: "Zoho", location: "Remote", status: "interview", applied_on: Date.current - 3, created_at: 3.days.ago, description: "Rails feature development role focused on performance, maintainability, and delivery." },
  { title: "Application Engineer", company: "Thoughtworks", location: "Pune", status: "pending", applied_on: Date.current - 1, created_at: 1.day.ago, description: "Consulting-oriented role with client delivery, APIs, and modern web application architecture." }
]

jobs_seed_data.each do |attrs|
  job = demo_user.jobs.find_or_initialize_by(title: attrs[:title], company: attrs[:company])
  job.assign_attributes(
    location: attrs[:location],
    status: attrs[:status],
    applied_on: attrs[:applied_on],
    description: attrs[:description]
  )
  job.save!

  # Preserve a spread of dates so dashboard charts and recent activity are useful in development.
  job.update_columns(created_at: attrs[:created_at], updated_at: Time.current) if job.created_at.to_date != attrs[:created_at].to_date

  application = demo_user.applications.find_or_initialize_by(job: job, resume: resume)
  application.status = attrs[:status] == "interview" ? "applied" : attrs[:status]
  application.applied_date = attrs[:applied_on]
  application.save!
  application.update_columns(created_at: attrs[:created_at], updated_at: Time.current) if application.created_at.to_date != attrs[:created_at].to_date
end

puts "Seeded demo data for #{demo_user.email}: #{demo_user.jobs.count} jobs, #{demo_user.resumes.count} resume, #{demo_user.applications.count} applications."
