# Silence deprecations coming from third-party Sass dependencies.
Rails.application.config.dartsass.build_options << "--quiet-deps"
