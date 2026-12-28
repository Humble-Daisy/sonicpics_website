# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Moving between pictures in a gallery's lightbox", type: :system do
  def open_the_first_picture
    cdp_emulate_reduced_motion
    visit "/rails/view_components/ui/gallery_component/default"
    click_button "Enlarge Forest canopy"
    expect(page).to have_css("dialog:modal img[alt='Forest canopy']")
  end

  it "goes forward and back with the buttons, and says where you are" do
    open_the_first_picture
    expect(page).to have_css("dialog:modal", text: "1 / 3")

    click_button "Next image"
    expect(page).to have_no_css("dialog:modal img[alt='Forest canopy']")
    expect(page).to have_css("dialog:modal", text: "2 / 3")

    click_button "Previous image"
    expect(page).to have_css("dialog:modal img[alt='Forest canopy']")
  end

  it "goes round to the last picture with the left arrow key" do
    open_the_first_picture

    cdp_press("ArrowLeft")

    expect(page).to have_css("dialog:modal img[alt='Mountain lake']")
    expect(page).to have_css("dialog:modal", text: "3 / 3")
  end

  it "passes AAA in both themes while open" do
    open_the_first_picture

    expect_aaa_in_both_themes(include: [ "dialog[open]" ])
  end
end
