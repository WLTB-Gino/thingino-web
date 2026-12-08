# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_08_130000) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "admins", force: :cascade do |t|
    t.datetime "confirmation_sent_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.datetime "current_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "last_sign_in_at"
    t.string "last_sign_in_ip"
    t.datetime "locked_at"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "sign_in_count", default: 0, null: false
    t.string "unconfirmed_email"
    t.string "unlock_token"
    t.datetime "updated_at", null: false
    t.index ["confirmation_token"], name: "index_admins_on_confirmation_token", unique: true
    t.index ["email"], name: "index_admins_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admins_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_admins_on_unlock_token", unique: true
  end

  create_table "cameras", force: :cascade do |t|
    t.boolean "cloner_mode"
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "ethernet"
    t.string "firmware_link"
    t.string "image_sensor"
    t.text "installation"
    t.string "manufacturer"
    t.string "model"
    t.integer "review_status", default: 0, null: false
    t.boolean "secure_boot"
    t.string "soc"
    t.datetime "updated_at", null: false
    t.string "variant"
    t.string "wireless_module"
    t.index ["review_status"], name: "index_cameras_on_review_status"
  end

  create_table "categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "firmware_builds", force: :cascade do |t|
    t.string "asset_name", null: false
    t.string "branch", null: false
    t.integer "camera_id", null: false
    t.string "channel"
    t.datetime "created_at", null: false
    t.string "download_url", null: false
    t.string "release_tag", null: false
    t.datetime "released_at"
    t.datetime "updated_at", null: false
    t.index ["branch"], name: "index_firmware_builds_on_branch"
    t.index ["camera_id", "branch"], name: "index_firmware_builds_on_camera_id_and_branch", unique: true
    t.index ["camera_id"], name: "index_firmware_builds_on_camera_id"
  end

  create_table "module_diagrams", force: :cascade do |t|
    t.integer "camera_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.json "pinpoints"
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["camera_id"], name: "index_module_diagrams_on_camera_id"
  end

  create_table "pages", force: :cascade do |t|
    t.integer "category_id", null: false
    t.text "content"
    t.datetime "created_at", null: false
    t.string "slug"
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_pages_on_category_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "firmware_builds", "cameras"
  add_foreign_key "module_diagrams", "cameras"
  add_foreign_key "pages", "categories"
end
