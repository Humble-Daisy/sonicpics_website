# frozen_string_literal: true

require "rails_helper"

RSpec.describe "the Email Flows page" do
  let(:page) { Rails.root.join("app/docs/user/emails.md").read }
  let(:mailer_actions) do
    Rails.root.glob("app/mailers/*_mailer.rb").map { |path| path.basename(".rb").to_s.camelize.constantize }
      .reject { |mailer| mailer == ApplicationMailer }
      .flat_map { |mailer| mailer.action_methods.map { |action| [ mailer.name, action ] } }
  end

  it "names every mailer action the app can send" do
    expect(mailer_actions).to include([ "MagicLinkMailer", "sign_in_link" ])

    unlisted = mailer_actions.reject do |mailer, action|
      page.match?(/`#{mailer}(\.with\([^)]*\))?\.#{action}`/)
    end

    expect(unlisted).to be_empty, "add these to app/docs/user/emails.md: #{unlisted.map { |pair| pair.join('.') }.join(', ')}"
  end
end
