class InterviewPrepResources
  CATALOG = [
    {
      keywords: %w[rails ruby activerecord hotwire turbo stimulus],
      topic: "Ruby on Rails & ActiveRecord",
      title: "Official Rails Guides (Querying, MVC & Performance)",
      url: "https://guides.rubyonrails.org/active_record_querying.html",
      why: "Covers N+1 queries, eager loading, migrations, and Rails architecture."
    },
    {
      keywords: %w[postgres postgresql sql database db],
      topic: "PostgreSQL & SQL Optimization",
      title: "Use The Index, Luke — SQL Indexing Guide",
      url: "https://use-the-index-luke.com/",
      why: "High-frequency backend interview topic: indexes, EXPLAIN plans, and joins."
    },
    {
      keywords: %w[docker kamal container kubernetes k8s devops],
      topic: "Docker & Container Deployments",
      title: "Docker Official Best Practices & Kamal Docs",
      url: "https://kamal-deploy.org/docs/installation/",
      why: "Multi-stage Dockerfiles, zero-downtime rollouts, and container debugging."
    },
    {
      keywords: %w[linux ubuntu bash shell sysadmin support noc],
      topic: "Linux CLI & Troubleshooting",
      title: "Linux Journey — Sysadmin & Networking Fundamentals",
      url: "https://linuxjourney.com/",
      why: "Permissions, processes, systemd logs, ports, and disk/memory triage."
    },
    {
      keywords: %w[aws cloud vpc ec2 iam s3 azure gcp],
      topic: "Cloud Infrastructure (AWS Core)",
      title: "AWS Well-Architected & Core Services Docs",
      url: "https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html",
      why: "IAM least privilege, VPC routing, security groups, and cloud troubleshooting."
    },
    {
      keywords: %w[security cybersecurity appsec owasp soc infosec],
      topic: "Application & Cloud Security",
      title: "OWASP Top 10 Web Application Security Risks",
      url: "https://owasp.org/www-project-top-ten/",
      why: "SQLi, XSS, CSRF, broken access control, and secure auth fundamentals."
    },
    {
      keywords: %w[javascript typescript react nextjs frontend tailwind css],
      topic: "Modern JavaScript & Frontend",
      title: "MDN Web Docs — JavaScript Guide",
      url: "https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide",
      why: "Async/await, closures, event loop, DOM, and HTTP fetch patterns."
    },
    {
      keywords: %w[python django fastapi ml ai llm gemini],
      topic: "AI Engineering & LLM Integration",
      title: "Google Gemini API Documentation",
      url: "https://ai.google.dev/gemini-api/docs",
      why: "Structured JSON outputs, prompt design, rate limits, and error handling."
    },
    {
      keywords: %w[api rest graphql backend microservices],
      topic: "REST API & System Design",
      title: "System Design Primer (GitHub)",
      url: "https://github.com/donnemartin/system-design-primer",
      why: "Caching, load balancing, HTTP status codes, pagination, and scaling."
    }
  ].freeze

  DEFAULT_RESOURCES = [
    {
      topic: "Technical & Behavioral Interviews",
      title: "Tech Interview Handbook (STAR + Coding Prep)",
      url: "https://www.techinterviewhandbook.org/",
      why: "Structured guide for explaining projects, trade-offs, and debugging stories."
    },
    {
      topic: "System Design Fundamentals",
      title: "System Design Primer (GitHub)",
      url: "https://github.com/donnemartin/system-design-primer",
      why: "Core concepts for web architecture, databases, caching, and reliability."
    }
  ].freeze

  def self.for_job(job)
    haystack = [ job.title, job.company, job.description, job.notes ].join(" ").downcase
    matched = CATALOG.select { |entry| entry[:keywords].any? { |kw| haystack.include?(kw) } }

    results = matched.first(4)
    results = (results + DEFAULT_RESOURCES).uniq { |r| r[:url] }.first(4)
    results
  end
end
