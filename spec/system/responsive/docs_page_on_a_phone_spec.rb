# frozen_string_literal: true

require "rails_helper"

RSpec.describe "A docs page on a phone", type: :system do
  def open_docs_page_on_a_phone
    cdp_resize(375, 667)
    visit "/docs/developer/testing"
    expect(page).to have_css("main code", text: "spec/")
  end

  it "breaks a long file path instead of scrolling the page sideways" do
    open_docs_page_on_a_phone

    expect(page.evaluate_script("document.documentElement.scrollWidth")).to eq(375)
  end

  it "has a contents button big enough to press" do
    open_docs_page_on_a_phone

    expect_aaa_in_both_themes
  end
end
