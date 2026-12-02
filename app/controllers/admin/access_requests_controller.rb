class Admin::AccessRequestsController < Admin::BaseController
  def index
    # Open pending requests first and ignore status values that are not offered by the filter.
    @status = params[:status].presence || "pending"
    @status = "pending" unless %w[pending approved rejected all].include?(@status)
    # Load applicants and reviewers together to avoid extra queries for each request card.
    @admin_requests = AdminRequest.includes(:user, :reviewed_by).order(created_at: :desc)
    @admin_requests = @admin_requests.where(status: @status) unless @status == "all"
  end

  def approve
    review("approved")
  end

  def reject
    review("rejected")
  end

  private

  def review(decision)
    request = AdminRequest.find(params[:id])
    # Let the model save the decision and any role change in the same transaction.
    if request.review!(decision, reviewer: current_admin)
      redirect_to admin_access_requests_path, notice: "Request #{decision}.", status: :see_other
    else
      # Keep the original decision if an old page submits the same request again.
      redirect_to admin_access_requests_path, alert: "This request has already been reviewed.",
        status: :see_other
    end
  end
end
