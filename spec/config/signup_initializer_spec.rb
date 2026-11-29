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

  describe "the ACCESS_REQUESTS value, as deploy.yml delivers it" do
    it "enables for a bare YAML on, which arrives as \"true\"" do
      expect(signup).to receive(:access_requests=).with(true)
      load_initializer(mode: :invite_only, access_requests: "true")
    end

    it "enables for on in any case" do
      expect(signup).to receive(:access_requests=).with(true)
      load_initializer(mode: :invite_only, access_requests: "ON")
    end

    it "disables for off, false or blank" do
      [ "off", "False", "" ].each do |value|
        expect(signup).to receive(:access_requests=).with(false)
        load_initializer(mode: :open, access_requests: value)
      end
    end

    it "refuses any other value at boot, naming the accepted ones" do
      expect { load_initializer(mode: :invite_only, access_requests: "maybe") }
        .to raise_error(/Invalid ACCESS_REQUESTS: "maybe".*on, true, off, false/)
    end
  end
end
