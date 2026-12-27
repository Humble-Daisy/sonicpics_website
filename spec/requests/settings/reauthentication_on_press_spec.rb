require "rails_helper"

RSpec.describe "The confirmation code is sent by the press that needed it", type: :request do
  def sign_in_stale(*traits)
    create(:user, *traits).tap do |user|
      sign_in(user)
      user.sessions.update_all(reauthenticated_at: 1.hour.ago)
    end
  end

  def add_a_passkey = post(passkeys_registration_challenge_path, as: :json)

  it "emails it when email is the only way to confirm, and opens on the code field" do
    sign_in_stale(:passwordless)

    expect { add_a_passkey }.to have_enqueued_mail(ReauthenticationMailer, :code).once

    get new_settings_reauthentication_path
    expect(Capybara.string(response.body)).to have_field(I18n.t("settings.reauthentications.new.code_label"))
  end

  it "does not send another while one still works" do
    sign_in_stale(:passwordless)
    add_a_passkey

    expect { add_a_passkey }.not_to have_enqueued_mail(ReauthenticationMailer, :code)
  end

  it "sends nothing when there is a choice to make" do
    user = sign_in_stale(:passwordless)
    create(:webauthn_credential, user: user)

    expect { add_a_passkey }.not_to have_enqueued_mail(ReauthenticationMailer, :code)
  end

  it "sends nothing for opening a page, which a browser may do ahead of a click" do
    user = sign_in_stale(:passwordless)
    Operatorship.grant!(user: user)

    expect { get operations_root_path }.not_to have_enqueued_mail(ReauthenticationMailer, :code)
    expect(response).to redirect_to(new_settings_reauthentication_path)
    expect { get new_settings_reauthentication_path }.not_to have_enqueued_mail(ReauthenticationMailer, :code)
  end
end
