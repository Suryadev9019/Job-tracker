class JobsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_job, only: [ :show, :edit, :update, :destroy, :ai_match ]
  rate_limit to: 10, within: 1.minute, only: [ :ai_match, :ai_extract ], with: -> { redirect_to jobs_path, alert: "Too many AI requests. Please wait a minute and try again." }

  def index
    @resumes = current_user.resumes.order(created_at: :desc)
    @search = params[:search].to_s.strip
    @status_filter = params[:status_filter].to_s.strip
    @selected_resume = @resumes.find_by(id: params[:resume_id]) if params[:resume_id].present?

    jobs_scope = current_user.jobs.order(created_at: :desc)
    jobs_scope = Job.search(jobs_scope, @search)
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
    @resumes = current_user.resumes.order(created_at: :desc)
    @selected_resume = @resumes.find_by(id: params[:resume_id]) || @resumes.first
    @ai_match = @job.ai_match_data
    @prep_resources = InterviewPrepResources.for_job(@job)
  end

  def ai_match
    @resumes = current_user.resumes.order(created_at: :desc)
    @selected_resume = @resumes.find_by(id: params[:resume_id]) || @resumes.first
    @prep_resources = InterviewPrepResources.for_job(@job)

    if @selected_resume.blank?
      @ai_match_error = "Upload a resume first to run AI job matching."
      return render :show, status: :unprocessable_entity
    end

    result = GeminiAiService.new.analyze_job_fit(resume_text: @selected_resume.extracted_text, job: @job)
    if result[:ok]
      @ai_match = result[:data]
      @job.update!(ai_match_data: @ai_match)
      flash.now[:notice] = "AI job fit analysis completed and saved."
    else
      @ai_match = @job.ai_match_data
      @ai_match_error = result[:error]
    end

    render :show
  end

  def export
    jobs = current_user.jobs.order(created_at: :desc)
    rows = [ [ "Title", "Company", "Location", "Status", "Applied On", "Description", "Notes" ] ]
    jobs.each do |job|
      rows << [ job.title, job.company, job.location, job.status, job.applied_on, job.description, job.notes ]
    end

    csv_data = rows.map { |row| row.map { |v| %("#{v.to_s.gsub('"', '""')}") }.join(",") }.join("\n") + "\n"

    send_data csv_data,
              filename: "jobtogether_applications_#{Date.current}.csv",
              type: "text/csv; charset=utf-8"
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

  def ai_extract
    @raw_text = params[:raw_text].to_s
    result = GeminiAiService.new.extract_job_details(raw_text: @raw_text)

    if result[:ok]
      data = result[:data]
      @job = current_user.jobs.build(
        title: data["title"].to_s.strip,
        company: data["company"].to_s.strip,
        location: data["location"].to_s.strip,
        description: data["description"].to_s.strip,
        status: "pending",
        applied_on: Date.current
      )
      flash.now[:notice] = "Job details extracted with AI. Review and click Save Job."
    else
      @job = current_user.jobs.build(status: "pending", applied_on: Date.current)
      @ai_extract_error = result[:error]
    end

    render :new
  end

  def create
    @job = current_user.jobs.build(job_params)
    if @job.save
      redirect_to jobs_path, notice: "Job was successfully created."
    else
      flash.now[:alert] = "Please fill in all the required fields."
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @job.update(job_params)
      redirect_to jobs_path, notice: "Job updated successfully."
    else
      flash.now[:alert] = "Failed to update job."
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @job.destroy
    redirect_to jobs_path, notice: "Job was successfully deleted."
  end

  private

  def set_job
    @job = current_user.jobs.find(params[:id])
  end

  def ai_match_cache_key(resume)
    "job_ai_match:#{@job.id}:#{resume.id}:#{@job.updated_at.to_i}:#{resume.updated_at.to_i}"
  end

  def job_params
    params.require(:job).permit(:title, :company, :location, :description, :notes, :status, :applied_on)
  end

  def prefill_job_params
    params.fetch(:job, {}).permit(:title, :company, :location)
  end

  def offer_params
    params.require(:offer).permit(:title, :company_name, :location, :url, :resume_id)
  end
end
