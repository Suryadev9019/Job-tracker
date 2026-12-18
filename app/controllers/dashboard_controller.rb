class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    jobs = current_user.jobs
    resumes = current_user.resumes

    @jobs_by_status = jobs.group(:status).count
    @applications_over_time = build_daily_series(jobs)
    @interviews_over_time = build_daily_series(jobs.where("LOWER(status) = ?", "interview"))

    @total_jobs = jobs.count
    @resume_count = resumes.count
    @interview_jobs = jobs.where("LOWER(status) = ?", "interview").count
    @pending_jobs = jobs.where("LOWER(status) = ?", "pending").count
    @rejected_jobs = jobs.where("LOWER(status) = ?", "rejected").count
    @conversion_rate = @total_jobs.zero? ? 0 : ((@interview_jobs.to_f / @total_jobs) * 100).round
    @recent_jobs = policy_scope(Job).order(created_at: :desc).limit(5)
    @latest_resume = resumes.order(created_at: :desc).first
    @latest_job = jobs.order(created_at: :desc).first
    @top_locations = jobs.where.not(location: [ nil, "" ]).group(:location).order(Arel.sql("COUNT(*) DESC")).limit(3).count
  end

  private

  def build_daily_series(scope, days: 30)
    end_date = Date.current
    start_date = end_date - (days - 1).days
    counts = Hash.new(0)

    scope.pluck(:applied_on, :created_at).each do |applied_on, created_at|
      date = applied_on || created_at.to_date
      counts[date] += 1 if date >= start_date && date <= end_date
    end

    (start_date..end_date).index_with { |date| counts[date] }
  end
end
