# Emit HTML5-style void and self-closing elements without trailing slashes.
# `config.action_view.self_closing_tag_style = :html` is not available in Rails < 8.2.

require "set"

module Html5VoidElements
  VOID_ELEMENTS = Set.new(%w[
    area base br col embed hr img input keygen link meta source track wbr
  ]).freeze

  def tag(name = nil, options = nil, open = false, escape = true)
    if name.nil?
      tag_builder
    elsif VOID_ELEMENTS.include?(name.to_s)
      # Void elements never have content, so no trailing slash.
      ensure_valid_html5_tag_name(name)
      "<#{name}#{tag_builder.tag_options(options, escape) if options}>".html_safe
    else
      super
    end
  end
end

module Html5SelfClosingElements
  def self_closing_tag_string(name, options, escape = true, _tag_suffix = " />")
    "<#{name}#{tag_options(options, escape)}>".html_safe
  end
end

Rails.application.config.after_initialize do
  ActionView::Helpers::TagHelper.prepend(Html5VoidElements)

  ActionView::Helpers::TagHelper::TagBuilder.prepend(Html5SelfClosingElements)
end
