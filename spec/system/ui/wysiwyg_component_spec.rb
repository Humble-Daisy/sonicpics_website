# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Wysiwyg component", type: :system do
  def editor_value = page.evaluate_script("document.querySelector('lexxy-editor').value")

  it "with Lexxy has a name, takes text and refuses files" do
    visit "/rails/view_components/ui/wysiwyg_component/lexxy"

    editor = find("lexxy-editor [contenteditable='true']", text: "Edit this rich text")
    expect(editor["aria-label"]).to eq(I18n.t("modelrails_ui.wysiwyg.label"))
    expect(page.evaluate_script("document.querySelector('lexxy-editor').supportsAttachments")).to be(false)

    editor.click
    page.driver.browser.keyboard.type("Hi ")

    expect(page).to have_css("lexxy-editor", text: "Hi")
    expect(editor_value).to include("Hi", "<strong>rich text</strong>")
  end
end
