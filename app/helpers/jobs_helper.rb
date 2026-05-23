module JobsHelper
  def status_badge_class(status)
    case status&.downcase
    when 'pending'
      'bg-amber-100 text-amber-800'
    when 'interview'
      'bg-emerald-100 text-emerald-800'
    when 'rejected'
      'bg-rose-100 text-rose-800'
    else
      'bg-slate-100 text-slate-800'
    end
  end
end
