module BootstrapHelper
  def breadcrumb_link_to(name, path)
    content_tag :li, link_to(name, path), class: "breadcrumb-item"
  end

  def dashboard_link_to(name, path, image)
    html = []
    html << '<div class="col"><div class="card h-100 text-center"><div class="card-body">'
    html << link_to(image_tag(image, alt: name), path)
    html << '</div><div class="card-header">'
    html << link_to(name, path)
    html << "</div></div></div>"
    html.join("").html_safe
  end

  def navbar_link_to(name, path, active = false)
    content_tag :li, link_to(name, path, class: active ? "nav-link active" : "nav-link"), class: "nav-item"
  end

  def nav_dropdown_link_to(name, path)
    content_tag :li, link_to(name, path, class: "stretched-link"), class: "dropdown-item position-relative"
  end

  def nav_dropdown_toggle_link_to(name, title = nil)
    link_to(name, "#", class: "nav-link dropdown-toggle", data: { "bs-toggle": "dropdown" }, title: title)
  end

  def navbar_toggle_button(target)
    # &nbsp; is a hack to make HTML validator happy
    tmpl = '<button type="button" class="navbar-toggler navbar-toggler-end collapsed"' \
           ' data-bs-toggle="collapse" data-bs-target="%<id>s"' \
           ' aria-controls="%<id>s" aria-expanded="false" aria-label="Toggle navigation">' \
           '<span class="navbar-toggler-icon">&nbsp;</span></button>'
    format(tmpl, { id: target }).html_safe
  end

  def page_header(title)
    render "bootstrap/page_header", locals: { title: title }
  end
end
