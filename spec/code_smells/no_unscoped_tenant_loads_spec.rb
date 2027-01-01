require "rails_helper"

# A record a workspace owns is loaded through the request's workspace, never by its class: /docs/developer/extending (Cross-workspace queries).
# Known gaps: a where-chain split across lines, and a where on an unsafe set of ids. The policy guard is the backstop.
RSpec.describe "Request-context code never loads a workspace's records unscoped" do
  def self.finder_pattern(model_name)
    /\b#{Regexp.escape(model_name)}\.(find(_by\w*)?!?|sole\b|find_sole_by!?)\s*[(\s]/
  end

  def self.where_single_record_pattern(model_name)
    /\b#{Regexp.escape(model_name)}\.where\b[^\n]*\.(first!?|take!?|sole|last!?)\b/
  end

  # Every model with a path to a workspace: its own column, an owner that has one, or the record that holds it.
  def workspace_owned_models
    Rails.application.eager_load!
    models = ApplicationRecord.descendants.reject(&:abstract_class?)
    owned = [ Workspace ]
    loop do
      found = (models - owned).select { |model| owned_by_one_of?(owned, model) }
      return owned - [ Workspace ] if found.empty?

      owned += found
    end
  end

  # A polymorphic owner may be anything, so it counts.
  def owned_by_one_of?(owned, model)
    owners = model.reflect_on_all_associations(:belongs_to)
    holders = model.reflect_on_all_associations(:has_one).select { |one| one.options[:as] }
    owners.any? { |owner| owner.polymorphic? || owner.klass.in?(owned) } || holders.any? { |holder| holder.klass.in?(owned) }
  end

  # Loads whose key is a secret the app gave out, which names the record better than a workspace could.
  def by_secret?(line) = line.match?(/\.find_by(_token_for!?\(|!?\(token:)/)

  def scan_source(source, model_names)
    violations = []
    source.each_line.with_index(1) do |line, lineno|
      next if by_secret?(line)

      model_names.each do |name|
        if line.match?(self.class.finder_pattern(name)) ||
           line.match?(self.class.where_single_record_pattern(name))
          violations << [ lineno, name ]
        end
      end
    end
    violations
  end

  # Positive controls: prove the scanner catches what it claims to catch —
  # a regex that silently rots would let the real scan pass on violations.
  describe "scanner self-test" do
    it "catches class-level single-record finders" do
      %w[
        Project.find(params[:id])
        Project.find_by!(slug:\ params[:slug])
        Project.find_by_slug(params[:slug])
        Project.sole
      ].each do |bad|
        expect(scan_source("x = #{bad}\n", [ "Project" ])).not_to be_empty, "expected to catch: #{bad}"
      end
    end

    it "catches a class-level where chained to a single-record terminal" do
      [
        "Project.where(id: params[:id]).first",
        "Project.where(slug: params[:slug]).take",
        "Project.where(workspace_id: x).order(:id).last"
      ].each do |bad|
        expect(scan_source("x = #{bad}\n", [ "Project" ])).not_to be_empty, "expected to catch: #{bad}"
      end
    end

    it "allows association-scoped finders, bare relations, and the clientside pattern" do
      [
        "@workspace.projects.find_by!(slug: params[:slug])",
        "Project.where(workspace: @workspace)",
        "Project.where(id: accessible_project_ids).find_by(slug: params[:id])",
        "current_workspace.projects.first",
        'Project.find_signed(params[:id], purpose: :project)',
        "Project.find_by(token: params[:token])",
        "Project.find_by_token_for(:invite, params[:token])"
      ].each do |good|
        expect(scan_source("x = #{good}\n", [ "Project" ])).to be_empty, "false positive on: #{good}"
      end
    end
  end

  it "watches the models a workspace owns directly, through a project, and through the record that holds them" do
    watched = workspace_owned_models

    expect(watched).to include(Project, Membership, StoredFile, Embed, WorkspaceJoinLink, Resource, ProjectMembership, ClientAccess, Document, Invitation)
    expect(watched).not_to include(User, Session, Workspace)
  end

  it "resolves workspace-owned records through the request's workspace" do
    # The signed token in the line above it names the file, and the policy answers for its uploader.
    reviewed = [ "app/controllers/stored_files/uploads_controller.rb: StoredFile.find(declared.stored_file_id)" ]
    model_names = workspace_owned_models.map(&:name)

    # An operator works above the workspaces, and operations/area_spec.rb keeps everyone else out.
    request_context_files =
      Dir.glob(Rails.root.join("app/controllers/**/*.rb")).grep_v(%r{/controllers/operations/}) +
      Dir.glob(Rails.root.join("app/helpers/**/*.rb")) +
      Dir.glob(Rails.root.join("app/views/**/*.erb"))

    used = []
    violations = request_context_files.each_with_object([]) do |path, acc|
      file = path.delete_prefix("#{Rails.root}/")
      source = File.read(path)
      scan_source(source, model_names).each do |lineno, name|
        excused = reviewed.find { |entry| entry.start_with?("#{file}: ") && source.lines[lineno - 1].include?(entry.delete_prefix("#{file}: ")) }
        excused ? used << excused : acc << "#{file}:#{lineno}  (#{name} loaded unscoped)"
      end
    end

    expect(used).to match_array(reviewed), "reviewed loads that are gone: #{(reviewed - used).join(', ')}"
    expect(violations).to be_empty, <<~MSG
      Unscoped load(s) of a workspace's records found in #{violations.size} request-context location(s):

      #{violations.join("\n")}

      A class-level finder crosses every workspace. Resolve through the request's
      workspace instead so a foreign record can never be loaded:
        BAD:   Project.find_by!(slug: params[:slug])
        BAD:   Project.where(slug: params[:slug]).first
        GOOD:  @workspace.projects.find_by!(slug: params[:slug])
      (Clientside area: scope through the client's own access, e.g.
        Project.where(id: accessible_project_ids).find_by(slug: params[:id]).)
    MSG
  end
end
