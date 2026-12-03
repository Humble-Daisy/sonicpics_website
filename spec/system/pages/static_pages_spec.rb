require "rails_helper"

RSpec.describe "Static pages", type: :system do
  it "moves focus to #main-content after a Turbo Drive navigation between brochure pages" do
    visit "/"
    within("header") { click_link I18n.t("pages.chrome.support") }

    expect(page).to have_current_path(page_path(:support))
    expect(page).to have_css("#main-content:focus")
  end

  describe "home page" do
    before { visit root_path }

    it "displays the hero title" do
      expect(page).to have_text(I18n.t("pages.home.hero.title"))
    end

    it "displays the hero subtitle" do
      expect(page).to have_text(I18n.t("pages.home.hero.subtitle"))
    end

    it "links to the App Store rather than to sign-up, even when signups are open" do
      allow(Rails.configuration.x.signup).to receive(:mode).and_return(:open)
      visit root_path
      expect(page).to have_link(I18n.t("pages.home.hero.cta_primary"))
      expect(page).to have_no_link(I18n.t("navigation.sign_up"))
    end

    it "displays feature cards" do
      expect(page).to have_text(I18n.t("pages.home.features.slideshows.title"))
      expect(page).to have_text(I18n.t("pages.home.features.narration.title"))
      expect(page).to have_text(I18n.t("pages.home.features.sharing.title"))
    end
  end

  describe "about page" do
    before { visit page_path(:about) }

    it "displays the page title" do
      expect(page).to have_text(I18n.t("pages.about.hero.title"))
    end

    it "displays the mission" do
      expect(page).to have_text(I18n.t("pages.about.mission.title"))
    end

    it "lists key features" do
      expect(page).to have_text(I18n.t("pages.about.features.title"))
    end
  end

  describe "privacy page" do
    before { visit page_path(:privacy) }

    it "displays the page title" do
      expect(page).to have_text(I18n.t("pages.privacy.title"))
    end

    it "has policy sections" do
      expect(page).to have_text(I18n.t("pages.privacy.collection.title"))
      expect(page).to have_text(I18n.t("pages.privacy.usage.title"))
      expect(page).to have_text(I18n.t("pages.privacy.security.title"))
    end
  end

  describe "contact page" do
    before { visit page_path(:contact) }

    it "displays the page title" do
      expect(page).to have_text(I18n.t("pages.contact.hero.title"))
    end

    it "displays contact methods" do
      expect(page).to have_text(I18n.t("pages.contact.methods.title"))
    end
  end

  %w[about privacy contact support sample_uses].each do |page_name|
    describe "#{page_name} page" do
      it "renders with 200 status" do
        visit page_path(page_name)
        expect(page).to have_text(I18n.t("pages.#{page_name}.title", default: I18n.t("pages.#{page_name}.hero.title", default: page_name.titleize)))
      end
    end
  end

  describe "accessibility (axe-core)" do
    # Audits at WCAG 2.2 AAA — the project standard. `axe_clean_in_both_themes?`
    # toggles to light, runs axe; toggles to dark, runs axe; ANDs the result.
    %w[home about privacy contact support sample_uses].each do |page_name|
      it "#{page_name} page passes automated accessibility checks (light + dark)" do
        path = page_name == "home" ? root_path : page_path(page_name)
        visit path
        expect(axe_clean_in_both_themes?(axe_options)).to be(true),
          "Accessibility violations found:\n#{axe_violations_in_both_themes(axe_options).join("\n")}"
      end
    end

    it "sign-in page passes automated accessibility checks (light + dark)" do
      visit new_session_path
      expect(axe_clean_in_both_themes?(axe_options)).to be(true),
        "Accessibility violations found:\n#{axe_violations_in_both_themes(axe_options).join("\n")}"
    end

    # sessions/new is the single entry point for both sign-in and sign-up
    # (passwordless-first posture). The sign-in accessibility test above already
    # covers this page; this example is retained as a named anchor for the
    # sign-up entry path now that registration/new is removed.
    it "sign-up entry page (sessions/new) passes automated accessibility checks (light + dark)" do
      visit new_session_path
      expect(axe_clean_in_both_themes?(axe_options)).to be(true),
        "Accessibility violations found:\n#{axe_violations_in_both_themes(axe_options).join("\n")}"
    end
  end
end
