# The public waitlist form of an invite-only instance; every address gets the same confirmation.
class AccessRequestsController < ApplicationController
  allow_unauthenticated_access
  include RequiresAccessRequestsEnabled
  rate_limit to: 5, within: 3.minutes, only: :create,
    with: -> { redirect_to new_access_request_path, alert: t("access_requests.create.rate_limited") }

  def new
    @email_lookup = EmailLookup.new
  end

  def create
    @email_lookup = EmailLookup.new(email_address: params[:email_address])

    if @email_lookup.valid?
      AccessRequest.request!(@email_lookup.email_address)
      redirect_to new_access_request_path, notice: t(".confirmation")
    else
      render :new, status: :unprocessable_content
    end
  end
end
