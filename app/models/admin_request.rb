class AdminRequest < ApplicationRecord
  belongs_to :user
  # Pending requests have no reviewer until an administrator makes a decision.
  belongs_to :reviewed_by, class_name: "User", optional: true

  # Save the applicant and request together, so an invalid form leaves neither behind.
  accepts_nested_attributes_for :user
  validates :reason, presence: true, length: { maximum: 2000 }
  validates :status, inclusion: { in: %w[pending approved rejected] }

  # Ask for confirmation on new accounts even if a direct POST bypasses the form.
  validate :password_confirmation_present, on: :create

  def pending?
    status == "pending"
  end

  def review!(decision, reviewer:)
    raise ArgumentError, "Invalid decision" unless %w[approved rejected].include?(decision)
    raise ArgumentError, "An administrator must review the request" unless reviewer.admin?

    # Lock the request so two administrators cannot give it different decisions.
    with_lock do
      return false unless pending?

      # Both changes share a transaction; a failed review must not grant access.
      user.update!(role: "admin") if decision == "approved"
      update!(status: decision, reviewed_by: reviewer, reviewed_at: Time.current)
    end
    true
  end

  private

  def password_confirmation_present
    if user&.new_record? && user.password_confirmation.blank?
      errors.add(:base, "Please confirm your password.")
    end
  end
end
