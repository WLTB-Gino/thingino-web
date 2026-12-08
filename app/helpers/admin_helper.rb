module AdminHelper
  def admin_nav_link(label, path, icon:, controllers:, badge: nil)
    active = Array(controllers).map(&:to_s).include?(controller.class.controller_name)
    classes = [ "admin-nav__link" ]
    classes << "is-active" if active

    parts = [
      tag.i(class: "bi bi-#{icon}", aria: { hidden: "true" }),
      tag.span(label, class: "admin-nav__label")
    ]

    if badge.to_i.positive?
      parts << tag.span(badge, class: "admin-nav__badge", aria: { label: "#{badge} awaiting review" })
    end

    link_to(safe_join(parts), path, class: classes.join(" "), "aria-current": (active ? "page" : nil))
  end

  def admin_initial(email)
    email.to_s.strip.first&.upcase || "A"
  end
end
