class ResumesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_resume, only: [ :show, :destroy, :ai_review ]
  rate_limit to: 10, within: 1.minute, only: :ai_review, with: -> { redirect_to resumes_path, alert: "Too many AI requests. Please wait a minute and try again." }

  def index
    @resumes = current_user.resumes.includes(file_attachment: :blob).order(created_at: :desc)
  end

  def new
    @resume = Resume.new
  end

  def create
    @resume = current_user.resumes.build(resume_params)

    if @resume.save
      extracted = extract_text(@resume.file)
      @resume.update(extracted_text: extracted)
      redirect_to resume_path(@resume), notice: "Resume uploaded and analyzed."
    else
      flash.now[:alert] = "Please upload a PDF or DOCX resume."
      render :new, status: :unprocessable_entity
    end
  end

  def show
    load_show_data
    @ai_review = @resume.ai_review_data
  end

  def ai_review
    result = GeminiAiService.new.analyze_resume(resume_text: @resume.extracted_text)

    if result[:ok]
      @ai_review = result[:data]
      @resume.update!(ai_review_data: @ai_review)
      flash.now[:notice] = "AI resume review completed and saved."
    else
      @ai_review = @resume.ai_review_data
      @ai_error = result[:error]
    end

    load_show_data
    render :show
  end

  def destroy
    resume_name = @resume.title.presence || @resume.file&.filename&.to_s || "Resume"
    @resume.destroy

    redirect_to resumes_path, notice: "#{resume_name} was removed. Upload a new version to refresh analysis and live job matching."
  end

  private

  def load_show_data
    @analysis = @resume.analysis
    @rating = @resume.resume_rating
    @matched_jobs = @resume.matched_jobs
    @job_search_keywords = @resume.job_search_keywords

    return unless params[:search_jobs].present?

    result = ResumeJobSearchService.new(resume: @resume).call
    @external_job_matches = result[:jobs]
    @job_search_keywords = result[:keywords]
    @job_search_error = result[:error]
  end

  def ai_review_cache_key
    "resume_ai_review:#{@resume.id}:#{@resume.updated_at.to_i}"
  end

  def set_resume
    @resume = current_user.resumes.find(params[:id])
  end

  def resume_params
    params.require(:resume).permit(:file, :title)
  end

  def extract_text(file)
    return unless file.attached?

    ext = File.extname(file.filename.to_s).downcase

    file.open do |tempfile|
      case ext
      when ".pdf"
        reader = PDF::Reader.new(tempfile.path)
        reader.pages.map(&:text).join("\n")
      when ".docx"
        doc = Docx::Document.open(tempfile.path)
        doc.paragraphs.map(&:text).join("\n")
      else
        "Unsupported file type"
      end
    end
  rescue PDF::Reader::MalformedPDFError => e
    "Could not extract resume text (#{e.class.name}). Please upload a clean PDF or DOCX file."
  rescue StandardError => e
    "Extraction failed: #{e.class.name}"
  end
end
