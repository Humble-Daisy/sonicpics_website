require "rails_helper"

RSpec.describe "Requesting access", type: :system do
  before do
    allow(Rails.configuration.x.signup).to receive(:access_requests).and_return(true)
    allow(Rails.configuration.x.signup).to receive(:mode).and_return(:invite_only)
  end

  scenario "a visitor asks to be let in" do
    visit new_session_path
    fill_in I18n.t("sessions.new.email_label"), with: "hopeful@example.com"
    click_button I18n.t("sessions.new.continue")
    click_link I18n.t("access_requests.link"), match: :first

    fill_in I18n.t("sessions.new.email_label"), with: "hopeful@example.com"
    click_button I18n.t("access_requests.new.submit")

    expect(page).to have_text(I18n.t("access_requests.create.confirmation"))
    expect(AccessRequest.where(email_address: "hopeful@example.com")).to exist
  end
end
