class User::AdminRequestsController < ApplicationController
  rate_limit to: 5, within: 10.minutes, only: :create,
    with: -> { redirect_to new_user_admin_request_path, alert: "Too many requests. Please try again later." }

  def new
    @admin_request = AdminRequest.new
    @admin_request.build_user
  end

  def create
    @admin_request = AdminRequest.new(request_params)
    # A submitted role or status must never turn a public request into admin access.
    @admin_request.user.role = "user" if @admin_request.user
    if @admin_request.save
      redirect_to new_user_admin_request_path,
        notice: "Your request has been submitted. You can sign in once an administrator approves it."
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    # A second submission may reach the database before the first one finishes.
    @admin_request.errors.add(:base, "This email address already has an account.")
    render :new, status: :unprocessable_entity
  end

  private

  def request_params
    params.require(:admin_request).permit(:reason,
      user_attributes: [ :name, :email, :password, :password_confirmation ])
  end
end
