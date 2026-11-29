require "rails_helper"

RSpec.describe "config/initializers/signup.rb" do
  let(:signup) { Rails.configuration.x.signup }

  def load_initializer(mode:, access_requests:)
    allow(signup).to receive(:mode).and_return(mode)
    allow(signup).to receive(:access_requests).and_return(access_requests)
    load Rails.root.join("config/initializers/signup.rb")
  end

  it "refuses access requests under open sign-up" do
    expect { load_initializer(mode: :open, access_requests: true) }
      .to raise_error(/ACCESS_REQUESTS=on requires SIGNUP_MODE=invite_only/)
  end

  it "accepts access requests under invite-only sign-up" do
    expect { load_initializer(mode: :invite_only, access_requests: true) }.not_to raise_error
  end

  it "accepts open sign-up with access requests off" do
    expect { load_initializer(mode: :open, access_requests: false) }.not_to raise_error
  end
end
