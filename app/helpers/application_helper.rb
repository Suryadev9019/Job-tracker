module ApplicationHelper
  def primary_nav_link_to(label, path, active_on: nil)
    active = current_page?(path) || Array(active_on).any? { |candidate| request.path.start_with?(candidate) }
    classes = active ? "jt-nav-link jt-nav-link-active" : "jt-nav-link"

    link_to label, path, class: classes
  end

  def page_flow_label
    case controller_name
    when "dashboard"
      "Plan your next move"
    when "resumes"
      "Sharpen resume variants"
    when "jobs"
      action_name == "offers" ? "Turn matching into tracking" : "Track pipeline movement"
    when "profiles"
      "Keep profile context current"
    else
      "Stay on top of the pipeline"
    end
  end
end
