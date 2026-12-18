class Application < ApplicationRecord
  belongs_to :user
  belongs_to :job
  belongs_to :resume

  validates :job_id, uniqueness: { scope: [ :user_id, :resume_id ] }
end
