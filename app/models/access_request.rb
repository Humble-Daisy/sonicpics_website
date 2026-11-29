class AccessRequest < ApplicationRecord
  include Trackable

  belongs_to :admitted_by, class_name: "User", optional: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  # Declared after `normalizes` so the cipher wraps the normalized value, as on User.
  encrypts :email_address, deterministic: true, downcase: true

  validates :email_address, presence: true, uniqueness: true,
                            format: { with: User::EMAIL_FORMAT }
  validates :note, length: { maximum: 500 }

  scope :pending, -> { where(admitted_at: nil, declined_at: nil) }
  scope :undigested, -> { pending.where(digested_at: nil) }
  scope :stale, -> { where(created_at: ...180.days.ago) }

  def self.request!(email, note: nil)
    return if User.exists?(email_address: email) || exists?(email_address: email)

    create!(email_address: email, note: note)
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
    nil
  end

  def self.admitted?(email)
    return false unless Rails.configuration.x.signup.access_requests

    where.not(admitted_at: nil).exists?(email_address: email)
  end

  def admit!(by:)
    decide!(admitted_at: Time.current, admitted_by: by)
  end

  def decline!(by:)
    decide!(declined_at: Time.current)
  end

  private

  def decide!(attributes)
    with_lock do
      next false unless admitted_at.nil? && declined_at.nil?

      update!(attributes)
    end
  end

  def track_creation; end

  def activity_visibility(_action)
    "admin"
  end

  def activity_workspace
    nil
  end
end
