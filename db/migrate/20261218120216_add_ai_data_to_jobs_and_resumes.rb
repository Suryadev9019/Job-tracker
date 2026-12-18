class AddAiDataToJobsAndResumes < ActiveRecord::Migration[8.0]
  def change
    add_column :jobs, :ai_match_data, :jsonb
    add_column :resumes, :ai_review_data, :jsonb
  end
end
