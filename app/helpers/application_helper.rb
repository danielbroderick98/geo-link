module ApplicationHelper
  def relationship_badge_class(relationship_type)
    # Give each type coloured text and a soft background, matching the original Allied badge.
    case relationship_type.to_s.strip.downcase
    when "allied"
      "geo-badge"
    when "hostile"
      "geo-badge-hostile"
    else
      "geo-badge-neutral"
    end
  end
end
