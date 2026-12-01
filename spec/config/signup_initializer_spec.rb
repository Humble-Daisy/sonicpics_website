require "rails_helper"

RSpec.describe "config/initializers/signup.rb" do
  def signup = Rails.configuration.x.signup

  def code_of_conduct = Rails.configuration.x.code_of_conduct

  def load_initializer(mode:, access_requests:)
    allow(signup).to receive(:mode).and_return(mode)
    allow(signup).to receive(:access_requests).and_return(access_requests)
    load Rails.root.join("config/initializers/signup.rb")
  end

  def load_with_code_of_conduct(value)
    allow(code_of_conduct).to receive(:required).and_return(value)
    allow(code_of_conduct).to receive(:required=)
    load_initializer(mode: :invite_only, access_requests: false)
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

  describe "the CODE_OF_CONDUCT value, as deploy.yml delivers it" do
    it "requires agreement for on or true, in any case" do
      [ "ON", "true" ].each do |value|
        expect(code_of_conduct).to receive(:required=).with(true)
        load_with_code_of_conduct(value)
      end
    end

    it "does not require it for off, false or blank" do
      [ "off", "False", "" ].each do |value|
        expect(code_of_conduct).to receive(:required=).with(false)
        load_with_code_of_conduct(value)
      end
    end

    it "refuses any other value at boot, naming the accepted ones" do
      expect { load_with_code_of_conduct("maybe") }
        .to raise_error(/Invalid CODE_OF_CONDUCT: "maybe".*on, true, off, false/)
    end

    it "refuses to boot with the setting on when the words carry no usable date" do
      [ "soon", "" ].each do |revised_on|
        allow(I18n).to receive(:t).and_call_original
        allow(I18n).to receive(:t).with("code_of_conduct.revised_on").and_return(revised_on)

        expect { load_with_code_of_conduct("on") }.to raise_error(/code_of_conduct\.revised_on.*date/)
      end
    end

    it "boots with the setting off whatever the date says" do
      allow(I18n).to receive(:t).and_call_original
      allow(I18n).to receive(:t).with("code_of_conduct.revised_on").and_return("soon")

      expect { load_with_code_of_conduct("off") }.not_to raise_error
    end
  end
end
