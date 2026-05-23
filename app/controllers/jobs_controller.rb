class JobsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_job, only: [:show, :edit, :update, :destroy]

  def index
    @resumes = current_user.resumes.order(created_at: :desc)
    @search = params[:search].to_s.strip
    @status_filter = params[:status_filter].to_s.strip
    @selected_resume = @resumes.find_by(id: params[:resume_id]) if params[:resume_id].present?

    jobs_scope = current_user.jobs.order(created_at: :desc)
    if @search.present?
      jobs_scope = jobs_scope.where(
        "title ILIKE :q OR company ILIKE :q OR location ILIKE :q OR description ILIKE :q",
        q: "%#{@search}%"
      )
    end
    if @status_filter.present? && @status_filter.downcase != "all"
      jobs_scope = jobs_scope.where("LOWER(status) = ?", @status_filter.downcase)
    end

    @jobs = if @selected_resume&.extracted_text.present?
      Job.rank_by_resume(jobs_scope, @selected_resume.extracted_text, search_query: @search)
    else
      jobs_scope
    end

    @jobs_by_status = current_user.jobs.group(:status).count
  end

  def show
  end

  def offers
    @resumes = current_user.resumes.order(created_at: :desc)
    @selected_resume = @resumes.find_by(id: params[:resume_id]) || @resumes.first
    @offers = []
    @offer_keywords = []
    @offers_error = nil

    return if @selected_resume.blank?

    result = ResumeJobSearchService.new(resume: @selected_resume).call
    @offers = result[:jobs]
    @offer_keywords = result[:keywords]
    @offers_error = result[:error]
  end

  def apply_offer
    resumes = current_user.resumes.order(created_at: :desc)
    selected_resume = resumes.find_by(id: offer_params[:resume_id])
    unless selected_resume
      redirect_to offers_jobs_path, alert: "Select a valid resume before applying."
      return
    end

    job = current_user.jobs.find_or_initialize_by(
      title: offer_params[:title].to_s.strip,
      company: offer_params[:company_name].to_s.strip,
      location: offer_params[:location].presence || "Remote"
    )
    job.description = offer_params[:url].to_s.presence || "Applied from recommendations."
    job.status = "pending" if job.status.blank?
    job.applied_on ||= Date.current
    job.save!

    current_user.applications.find_or_create_by!(job: job, resume: selected_resume) do |application|
      application.status = "applied"
      application.applied_date = Date.current
    end

    redirect_to jobs_path, notice: "Application created for #{job.title} at #{job.company}."
  rescue ActionController::ParameterMissing
    redirect_to offers_jobs_path, alert: "Invalid offer details. Please try again."
  rescue ActiveRecord::RecordInvalid
    redirect_to offers_jobs_path(resume_id: offer_params[:resume_id]), alert: "Unable to apply for this offer. Please try again."
  end

  def new
    @job = current_user.jobs.build(prefill_job_params)
  end

  def create
    @job = current_user.jobs.build(job_params)
    if @job.save   
      redirect_to jobs_path, notice: "Job was successfully created."
    else
      flash.now[:alert] = "Please fill in all the required fieilds."
      render :new, alert: "There was an error creating the job."
    end
  end

  def edit
  end

  def update
    if @job.update(job_params)
      redirect_to jobs_path, notice: "Job update succesfully"
    else
      render :edit, alert: "failed to update job"
    end
  end

  def destroy
    @job.destroy
    redirect_to jobs_path, notice: "Job was successfully deleted"
  end

  private

  def set_job
    @job = current_user.jobs.find(params[:id])
  end

  def job_params
    params.require(:job).permit(:title, :company, :location, :description, :status, :applied_on)
  end

  def prefill_job_params
    params.fetch(:job, {}).permit(:title, :company, :location)
  end

  def offer_params
    params.require(:offer).permit(:title, :company_name, :location, :url, :resume_id)
  end
end
