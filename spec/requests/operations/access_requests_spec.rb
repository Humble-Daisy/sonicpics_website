require "rails_helper"

RSpec.describe "Operations access requests", type: :request do
  let(:operator) { create(:user, :operator) }
  let(:access_request) { create(:access_request, email_address: "hopeful@example.com") }

  before do
    allow(Rails.configuration.x.signup).to receive(:mode).and_return(:invite_only)
    allow(Rails.configuration.x.signup).to receive(:access_requests).and_return(true)
  end

  describe "as an operator" do
    before { sign_in(operator) }

    it "lists pending requests newest first, ahead of decided ones" do
      access_request
      create(:access_request, email_address: "older@example.com", created_at: 2.days.ago)
      decided = create(:access_request, email_address: "decided@example.com", created_at: 1.minute.from_now)
      decided.decline!(by: operator)

      get operations_access_requests_path
      rows = Capybara.string(response.body).all("tbody tr").map(&:text)
      expect(rows.map { |row| row[/\S+@example\.com/] })
        .to eq([ "hopeful@example.com", "older@example.com", "decided@example.com" ])
      expect(rows.last).to include(I18n.t("operations.access_requests.index.status.declined"))
    end

    it "links the list from the operations nav only while access requests are on" do
      nav = "nav[aria-label='#{I18n.t('operations.area.nav_label')}']"

      get operations_workspaces_path
      expect(Capybara.string(response.body).find(nav))
        .to have_link(I18n.t("operations.nav.access_requests"), href: operations_access_requests_path)

      allow(Rails.configuration.x.signup).to receive(:access_requests).and_return(false)
      get operations_workspaces_path
      expect(Capybara.string(response.body).find(nav)).to have_no_link(I18n.t("operations.nav.access_requests"))
    end

    it "404s when access requests are switched off" do
      allow(Rails.configuration.x.signup).to receive(:access_requests).and_return(false)

      get operations_access_requests_path
      expect(response).to have_http_status(:not_found)
    end
  end
end
