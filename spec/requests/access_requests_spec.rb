require "rails_helper"

RSpec.describe "Access requests", type: :request do
  let(:setting) { true }
  let(:mode) { :invite_only }

  before do
    allow(Rails.configuration.x.signup).to receive(:access_requests).and_return(setting)
    allow(Rails.configuration.x.signup).to receive(:mode).and_return(mode)
  end

  def main_text(response)
    Capybara.string(response.body).find("main").text.squish
  end

  describe "POST /access_request" do
    it "answers every address the same and sends no mail, with a note present" do
      create(:access_request, email_address: "dup@example.com")
      create(:access_request, email_address: "declined@example.com", declined_at: Time.current)
      user = create(:user)

      answers = [ "new@example.com", "dup@example.com", "declined@example.com", user.email_address ].map do |address|
        expect {
          post access_request_path, params: { email_address: address, note: "To plan our garden club" }
        }.not_to have_enqueued_mail
        [ response.status, response.location, flash.to_hash ]
      end

      expect(answers.uniq.size).to eq(1)
      expect(answers.first[0]).to eq(302)
      expect(answers.first[1]).to eq(new_access_request_url)
      expect(answers.first[2]).to eq("notice" => I18n.t("access_requests.create.confirmation"))
      follow_redirect!
      expect(response).to have_http_status(:ok)
    end

    it "records a request for a new address" do
      expect {
        post access_request_path, params: { email_address: "New@Example.com" }
      }.to change { AccessRequest.where(email_address: "new@example.com").count }.by(1)
    end

    it "stores the note with the request" do
      post access_request_path, params: { email_address: "new@example.com", note: "To plan our garden club" }
      expect(AccessRequest.find_by!(email_address: "new@example.com").note).to eq("To plan our garden club")
    end

    it "counts a submitted CRLF line break as one character, as the browser's maxlength does" do
      note = "#{'x' * 250}\r\n#{'y' * 249}"

      post access_request_path, params: { email_address: "new@example.com", note: note }

      expect(response).to have_http_status(:redirect)
      expect(AccessRequest.find_by!(email_address: "new@example.com").note).to eq("#{'x' * 250}\n#{'y' * 249}")
    end

    it "re-renders the form with 422 for a note over 500 characters, whoever the address belongs to" do
      user = create(:user)

      [ "new@example.com", user.email_address ].each do |address|
        post access_request_path, params: { email_address: address, note: "x" * 501 }
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include(I18n.t("access_requests.create.note_too_long"))
      end
      expect(AccessRequest.count).to eq(0)
    end

    it "re-renders the form with 422 for an invalid address" do
      post access_request_path, params: { email_address: "nope" }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t("sessions.lookups.create.invalid_email"))
      expect(AccessRequest.count).to eq(0)
    end

    it "says it was rate limited once the limit is exceeded" do
      allow(Rails.cache).to receive(:increment).and_return(6)

      post access_request_path, params: { email_address: "a@example.com" }

      expect(response).to redirect_to(new_access_request_path)
      expect(flash[:alert]).to eq(I18n.t("access_requests.create.rate_limited"))
    end
  end

  describe "GET /access_request/new" do
    it "renders the form" do
      get new_access_request_path
      expect(response).to have_http_status(:ok)
      expect(main_text(response)).to include(I18n.t("access_requests.new.title"))
    end

    it "offers an optional note of up to 500 characters" do
      get new_access_request_path
      page = Capybara.string(response.body)
      expect(page).to have_field(I18n.t("access_requests.new.note_label"), type: "textarea")
      expect(page.find_field(I18n.t("access_requests.new.note_label"))[:maxlength]).to eq("500")
    end
  end

  context "when the setting is off" do
    let(:setting) { false }

    it "404s both routes" do
      get new_access_request_path
      expect(response).to have_http_status(:not_found)
      post access_request_path, params: { email_address: "x@example.com" }
      expect(response).to have_http_status(:not_found)
      expect(AccessRequest.count).to eq(0)
    end
  end

  describe "the request-access link on the check-your-email page" do
    def link_shown?
      post session_lookup_path, params: { email_address: "someone@example.com" }
      Capybara.string(response.body).has_link?(I18n.t("access_requests.link"), href: new_access_request_path)
    end

    it "shows when on and invite-only" do
      expect(link_shown?).to be(true)
    end

    context "when the setting is off" do
      let(:setting) { false }

      it "is absent" do
        expect(link_shown?).to be(false)
      end
    end
  end
end
