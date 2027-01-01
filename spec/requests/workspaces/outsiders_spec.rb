require "rails_helper"

RSpec.describe "Every workspace page, asked for by someone who isn't in it", type: :request do
  # Joining by link is how an outsider gets in, and the operations area answers for itself (operations/area_spec.rb).
  def workspace_routes
    Rails.application.routes.routes.select do |route|
      # None is a route that only redirects, and where it leads is asked for too.
      next unless (controller = route.defaults[:controller])

      names_a_workspace = route.required_parts.include?(:workspace_slug) || (controller == "workspaces" && route.required_parts.include?(:slug))
      names_a_workspace && controller != "workspaces/joins" && !controller.start_with?("operations/")
    end
  end

  def verb_of(route) = route.verb.split("|").first.downcase.to_sym

  # Only the workspace is real: it is refused before anything under it is looked for.
  def path_to(route, workspace)
    workspace_part = route.required_parts.include?(:workspace_slug) ? :workspace_slug : :slug
    route.format(route.required_parts.index_with("1").merge(workspace_part => workspace.slug))
  end

  def answers_to(person, workspace)
    sign_in(person)
    workspace_routes.to_h do |route|
      process(verb_of(route), path_to(route, workspace))
      [ "#{route.verb} #{route.path.spec}", [ response.location, flash[:alert] ] ]
    end
  end

  def refused = [ workspaces_url, I18n.t("workspaces.not_found") ]

  it "turns away the owner of another workspace" do
    workspace = create(:workspace)
    outsider = create(:membership, :owner).user

    answers = answers_to(outsider, workspace)

    expect(answers.keys).to include(a_string_including("/settings"), a_string_including("/members"), a_string_including("/projects/:project_slug/resources"))
    expect(answers.reject { |_, answer| answer == refused }).to be_empty
  end

  it "turns away a member who was removed" do
    workspace = create(:workspace)
    removed = create(:membership, :owner, :deactivated, workspace:).user

    answers = answers_to(removed, workspace)

    expect(answers.reject { |_, answer| answer == refused }).to be_empty
  end

  it "lets its owner in by the same address" do
    workspace = create(:workspace)
    sign_in(create(:membership, :owner, workspace:).user)
    members_page = workspace_routes.find { |route| route.defaults.values_at(:controller, :action) == %w[workspaces/members index] }

    get path_to(members_page, workspace)

    expect(response).to have_http_status(:ok)
  end
end
