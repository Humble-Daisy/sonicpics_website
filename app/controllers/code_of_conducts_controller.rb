class CodeOfConductsController < ApplicationController
  skip_onboarding_requirement
  skip_before_action :require_code_of_conduct
  prepend_before_action { head :not_found unless Rails.configuration.x.code_of_conduct.required }

  # Until someone agrees, the app's navigation and banners lead nowhere, so the page stands alone.
  layout -> { Current.user.accepted_code_of_conduct? ? "application" : "onboarding" }

  def show
  end

  def update
    Current.user.accept_code_of_conduct! unless Current.user.accepted_code_of_conduct?
    redirect_to after_authentication_url, notice: t(".agreed")
  end
end
