class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    jobs = current_user.jobs
    resumes = current_user.resumes

    @jobs_by_status = jobs.group(:status).count
    @applications_over_time = jobs.group_by_day(:created_at, last: 30, current: false).count
    @interviews_over_time = jobs.where(status: "interview").group_by_day(:created_at, last: 30, current: false).count

    @total_jobs = jobs.count
    @resume_count = resumes.count
    @interview_jobs = jobs.where(status: "interview").count
    @pending_jobs = jobs.where(status: "pending").count
    @rejected_jobs = jobs.where(status: "rejected").count
    @conversion_rate = @total_jobs.zero? ? 0 : ((@interview_jobs.to_f / @total_jobs) * 100).round
    @recent_jobs = policy_scope(Job).order(created_at: :desc).limit(5)
    @latest_resume = resumes.order(created_at: :desc).first
    @latest_job = jobs.order(created_at: :desc).first
    @top_locations = jobs.where.not(location: [nil, ""]).group(:location).order(Arel.sql("COUNT(*) DESC")).limit(3).count
  end
end
