# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Quote component", type: :system do
  def select_part_of_the_passage
    page.execute_script(<<~JS)
      const text = document.querySelector("[data-quote-target=passage] p").firstChild
      getSelection().setBaseAndExtent(text, 4, text, 13)
    JS
  end

  def quote_button = I18n.t("modelrails_ui.quote.button_label", author: "Ana")

  def quote_intro = I18n.t("modelrails_ui.quote.intro", author: "Ana")

  it "puts the whole passage in the field, below what is already there" do
    visit "/rails/view_components/ui/quote_component/default"
    fill_in "Comment", with: "Thanks!"

    click_button quote_button

    expect(page).to have_field("Comment", with: /\AThanks!\n\n#{quote_intro}\n\n> The first day was long\..*\n>\n> The second was short/, focused: true)
  end

  it "quotes the selected part from the button beside it, and passes AAA in both themes with it" do
    visit "/rails/view_components/ui/quote_component/default"
    select_part_of_the_passage

    expect(page).to have_css("[data-quote-target=shortcut]")
    expect_aaa_in_both_themes(include: [ "body" ])
    find("[data-quote-target=shortcut]").click

    expect(page).to have_field("Comment", with: "#{quote_intro}\n\n> first day\n\n")
    expect(page).to have_no_css("[data-quote-target=shortcut]")
  end

  it "names each button after its author when passages share a field, and passes AAA in both themes" do
    visit "/rails/view_components/ui/quote_component/several_passages"

    click_button quote_button
    click_button I18n.t("modelrails_ui.quote.button_label", author: "Kim")

    expect(page).to have_field("Reply", with: /We left at six.*It rained on the second day/m)
    expect_aaa_in_both_themes(include: [ "body" ])
  end
end
