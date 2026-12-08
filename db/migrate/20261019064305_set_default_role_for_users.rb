class SetDefaultRoleForUsers < ActiveRecord::Migration[8.1]
  def change
    # Set the default for new accounts; this does not promote or demote existing users.
    change_column_default :users, :role, from: nil, to: "user"
  end
end
