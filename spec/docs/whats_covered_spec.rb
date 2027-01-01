# frozen_string_literal: true

require "rails_helper"

RSpec.describe "the What's covered page" do
  def covered_page = guide_page_source("developer/whats-covered")

  def covered_items(source)
    source[/^## .*?(?=^## What we decided against)/m].to_s.split(/^(?=- |## )/).grep(/\A- /).map(&:squish)
  end

  def proven?(item)
    return true if item.end_with?(" Not tested.")

    proofs = item[/ Tests?: (.+)\z/, 1].to_s.scan(/`([^`]+)`/).flatten
    proofs.any? && proofs.all? { |path| path.start_with?("spec/", ".github/workflows/") && tracked_path?(path) }
  end

  def explained?(item) = item.match?(%r{\A- \*\*\[[^\]]+\]\(/docs/developer/[a-z0-9-]+#[a-z0-9-]+\)\.\*\* \S})

  it "names a test that exists for every concern, or says Not tested" do
    items = covered_items(covered_page)
    unproven = items.reject { |item| proven?(item) }

    expect(items.size).to be >= 30
    expect(unproven).to be_empty, "no test, and no Not tested:\n  #{unproven.join("\n  ")}"
  end

  it "links every concern to the section that explains it" do
    unlinked = covered_items(covered_page).reject { |item| explained?(item) }

    expect(unlinked).to be_empty, "no link to a section:\n  #{unlinked.join("\n  ")}"
  end

  it "says what was decided against, and what isn't covered" do
    expect(covered_page).to include("\n## What we decided against\n", "\n## What isn't covered\n")
  end

  it "catches a missing test, a file that isn't a test and no proof at all (positive control)" do
    proofs = [ "Test: `spec/gone_spec.rb`", "Test: `app/models/user.rb`", "Test:", "It works." ]

    expect(proofs.map { |proof| proven?("- **A.** Handled. #{proof}") }).to all(be(false))
  end
end
