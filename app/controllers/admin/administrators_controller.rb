class Admin::AdministratorsController < Admin::BaseController
  def index
    # Read the saved role so approved applicants and existing admins appear together.
    @administrators = User.where(role: "admin").order(:name, :id)
  end
end
