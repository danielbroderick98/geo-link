class CreateAdminRequests < ActiveRecord::Migration[8.1]
  def change
    # The database also checks email uniqueness if two forms arrive together.
    add_index :users, "LOWER(email)", unique: true, name: "index_users_on_lower_email"

    create_table :admin_requests do |t|
      # Keep one request per applicant; the account stores the password digest.
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.text :reason, null: false
      t.string :status, null: false, default: "pending"
      # Leave review details empty until an administrator approves or rejects the request.
      t.references :reviewed_by, foreign_key: { to_table: :users }
      t.datetime :reviewed_at
      t.timestamps
    end
    add_index :admin_requests, :status
    add_check_constraint :admin_requests, "status IN ('pending', 'approved', 'rejected')",
      name: "admin_requests_valid_status"
  end
end
