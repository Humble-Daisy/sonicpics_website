require "rails_helper"

RSpec.describe CheckGravatarJob, type: :job do
  def stub_gravatar(status:)
    response = instance_double(Net::HTTPResponse, code: status)
    http = instance_double(Net::HTTP, head: response)
    allow(Net::HTTP).to receive(:start).and_yield(http)
    http
  end

  it "asks Gravatar about the hash of the user's email address" do
    user = create(:user)
    http = stub_gravatar(status: "200")

    described_class.new.perform(user)

    hash = Digest::SHA256.hexdigest(user.email_address)
    expect(http).to have_received(:head).with("/avatar/#{hash}?d=404")
  end

  it "updates has_gravatar to true when Gravatar exists" do
    user = create(:user)
    stub_gravatar(status: "200")

    described_class.new.perform(user)

    expect(user.reload.has_gravatar).to be true
  end

  it "updates has_gravatar to false when Gravatar does not exist" do
    user = create(:user, has_gravatar: true)
    http = stub_gravatar(status: "404")

    described_class.new.perform(user)

    expect(http).to have_received(:head)
    expect(user.reload.has_gravatar).to be false
  end

  it "does NOT change avatar_source" do
    user = create(:user, avatar_source: "initials")
    stub_gravatar(status: "200")

    described_class.new.perform(user)

    expect(user.reload.avatar_source).to eq("initials")
  end
end
