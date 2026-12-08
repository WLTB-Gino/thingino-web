# Copilot Instructions for `thingino/www`

## Build, test, and lint commands

- Initial setup: `bin/setup`
- Run app locally (web + Sass watcher via Foreman): `bin/dev`
- Build CSS once: `bin/rails dartsass:build`
- Precompile assets: `bin/rails assets:precompile`

- Lint (same formatter as CI): `bin/rubocop -f github`
- Security scan (CI command): `bin/brakeman --no-pager`

- Prepare test DB: `RAILS_ENV=test bin/rails db:test:prepare`
- Run non-system tests: `RAILS_ENV=test bin/rails test`
- Run system tests: `RAILS_ENV=test bin/rails test:system`
- CI-equivalent test command: `RAILS_ENV=test bin/rails db:test:prepare test test:system`

- Run one test file: `bin/rails test test/models/camera_test.rb`
- Run one test by line: `bin/rails test test/models/camera_test.rb:8`
- Run one system test file: `bin/rails test:system test/system/cameras_test.rb`

## High-level architecture

- This is a Rails 8 app serving the Thingino camera catalog UI, backed by SQLite (`storage/*.sqlite3`) and Active Storage for camera images.
- Public entrypoint is `root -> /cameras`. The public camera catalog is implemented in `CamerasController#index` and `#show` with ERB views under `app/views/cameras`.
- Camera quick-view modals are a full request flow across:
  - `app/views/cameras/index.html.erb` (`.camera-modal-link` links)
  - `app/assets/javascripts/camera_modals.js` (intercepts click, fetches HTML with XHR header)
  - `CamerasController#show` (renders `_modal` partial for XHR, full page otherwise)
  - `app/views/cameras/_modal.html.erb` + `_details.html.erb`
- Admin area is under `/admin`, authenticated with Devise (`Admin` model + `AdminController` with `before_action :authenticate_admin!`), with active CRUD for cameras in `Admin::CamerasController`.
- Static content pages are currently hard-coded in `PagesController` (`/about`, `/installation`) with content in ERB templates.
- Production config uses Rails 8 Solid stack (`solid_cache`, `solid_queue`, `solid_cable`) with separate SQLite databases configured in `config/database.yml`.

## Key repository conventions

- Reuse camera presentation helpers in `Camera` (`full_name`, `hardware`, `css`, `firmware_url`) instead of duplicating formatting logic in views/controllers.
- Firmware links are stored as release artifact names (`firmware_link`) and expanded to a full GitHub URL via `Camera#firmware_url`.
- Keep Active Storage guards when rendering images (`camera.image.attached?` before `url_for`).
- Admin controllers in this app use Rails 8 `params.expect(...)` style (see `Admin::CamerasController`); match local style when editing admin code.
- Forms are primarily built with `bootstrap_form` (`bootstrap_form_for` / `bootstrap_form_with`) rather than plain `form_with`.
- Check `bin/rails routes` before wiring features: there are scaffold leftovers/out-of-sync surfaces (for example, routes/views that reference admin pages/categories while corresponding controllers/routes are incomplete, and public routes that expose actions not implemented in `PagesController`).
- Note the admin dashboard route is intentionally misspelled as `dahsboard` in routing/helpers; preserve existing naming unless intentionally fixing it everywhere.
