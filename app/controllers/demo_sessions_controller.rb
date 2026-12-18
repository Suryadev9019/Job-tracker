class DemoSessionsController < ApplicationController
  skip_before_action :authenticate_user!, only: [ :create ], raise: false

  DEMO_EMAIL = "demo@midmint.com".freeze

  def create
    user = find_or_seed_demo_user
    sign_in(user)
    redirect_to dashboard_path, notice: "Signed in to the Demo Workspace. Feel free to explore, add jobs, or test resume analysis!"
  end

  private

  def find_or_seed_demo_user
    user = User.find_or_create_by!(email: DEMO_EMAIL) do |u|
      u.password = SecureRandom.hex(16)
      u.name = "Demo Candidate" if u.respond_to?(:name=)
      u.city = "Bengaluru" if u.respond_to?(:city=)
    end

    seed_demo_jobs(user) if user.jobs.empty?
    seed_demo_resume(user) if user.resumes.empty?
    user
  end

  def seed_demo_jobs(user)
    sample_jobs = [
      {
        title: "Junior Ruby on Rails Engineer",
        company: "Midmint Labs",
        location: "Bengaluru (Hybrid)",
        status: "interview",
        applied_on: 5.days.ago.to_date,
        description: "Build AI-assisted Rails 8 web apps with Hotwire, Tailwind CSS, PostgreSQL, and Kamal Docker deployments.",
        notes: "Technical round scheduled — review Kamal deploy and REST API design."
      },
      {
        title: "Cloud Support Associate",
        company: "Nimbus Cloud Systems",
        location: "Bengaluru",
        status: "interview",
        applied_on: 8.days.ago.to_date,
        description: "Troubleshoot Linux VMs, Docker containers, DNS/TLS certificates, IAM policies, and PostgreSQL issues.",
        notes: "Passed initial screening; preparing Linux & networking troubleshooting scenarios."
      },
      {
        title: "Full-Stack Software Engineer Intern",
        company: "Velocity AI",
        location: "Remote (India)",
        status: "pending",
        applied_on: 2.days.ago.to_date,
        description: "Develop modern web features using Ruby on Rails, JavaScript, Tailwind CSS, and Gemini LLM APIs.",
        notes: "Referred internally; sent live portfolio link."
      },
      {
        title: "Backend Developer (Rails & APIs)",
        company: "FinStack Technologies",
        location: "Bengaluru",
        status: "offer",
        applied_on: 14.days.ago.to_date,
        description: "Design clean MVC architecture, background jobs with Solid Queue, and secure authentication flows.",
        notes: "Received offer letter — comparing growth opportunities."
      },
      {
        title: "Junior DevOps & Platform Engineer",
        company: "Orbit Infrastructure",
        location: "Hyderabad / Remote",
        status: "rejected",
        applied_on: 18.days.ago.to_date,
        description: "Manage Ubuntu ARM64 servers, containerized deployments, CI/CD pipelines, and observability.",
        notes: "Great feedback: strengthen Kubernetes and Terraform knowledge next."
      }
    ]

    sample_jobs.each { |attrs| user.jobs.create!(attrs) }
  end

  def seed_demo_resume(user)
    resume = user.resumes.build(
      title: "Full-Stack Rails & AI Developer Resume (Demo)",
      extracted_text: <<~TEXT
        Alex Sharma — Software Engineer
        alex.demo@midmint.com | +91 98765 00000 | linkedin.com/in/alex-sharma-demo | github.com/alex-demo

        Summary
        Backend-focused Ruby on Rails and AI-assisted software developer with hands-on experience shipping full-stack web apps, REST APIs, PostgreSQL schemas, and Docker/Kamal deployments on Ubuntu Linux.

        Experience
        Software Development Intern — Acme Web Technologies (Jan 2025 – Mar 2025)
        - Built and shipped web application features and resolved production bugs in collaboration with the engineering team.
        - Improved page responsiveness and streamlined testing workflows across the codebase.

        Projects
        Jobtogether (Rails 8, PostgreSQL, Tailwind CSS, Gemini AI, Kamal, Docker)
        - Built a full-stack application tracking pipeline with analytics dashboard, PDF/DOCX resume parsing, Gemini AI resume coaching, and live job matching.
        - Deployed with zero-downtime Kamal 2 containers and automatic Let's Encrypt HTTPS on an ARM64 Ubuntu Linux VM.

        Skills
        Ruby, Ruby on Rails, JavaScript, HTML, CSS, Tailwind CSS, PostgreSQL, REST APIs, Git, GitHub, Docker, Kamal, Linux, Ubuntu

        Education
        Bachelor of Computer Applications (BCA) — Bengaluru, India (2026)
      TEXT
    )

    minimal_pdf = "%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF\n"
    resume.file.attach(
      io: StringIO.new(minimal_pdf),
      filename: "demo_resume.pdf",
      content_type: "application/pdf"
    )
    resume.save!
  end
end
