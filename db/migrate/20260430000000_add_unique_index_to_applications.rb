class AddUniqueIndexToApplications < ActiveRecord::Migration[8.0]
  def change
    add_index :applications, [ :user_id, :job_id, :resume_id ], unique: true, name: "index_applications_on_user_job_resume"
  end
end
