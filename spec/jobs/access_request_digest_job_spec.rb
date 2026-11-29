require "rails_helper"

RSpec.describe AccessRequestDigestJob, type: :job do
  include ActionMailer::TestHelper

  let!(:operators) { create_list(:user, 2).each { |user| Operatorship.grant!(user: user) } }

  around do |example|
    original = Rails.configuration.x.signup.access_requests
    Rails.configuration.x.signup.access_requests = true
    example.run
  ensure
    Rails.configuration.x.signup.access_requests = original
  end

  it "runs on the mailers queue" do
    expect(described_class.queue_name).to eq("mailers")
  end

  it "sends nothing when there are no new requests" do
    expect { described_class.perform_now }.not_to have_enqueued_mail(AccessRequestMailer, :digest)
  end

  it "sends nothing when the feature is off" do
    create_list(:access_request, 2)
    Rails.configuration.x.signup.access_requests = false

    expect { described_class.perform_now }.not_to have_enqueued_mail(AccessRequestMailer, :digest)
  end

  it "sends each operator one digest with the count and no address" do
    create_list(:access_request, 3)

    expect { described_class.perform_now }.to have_enqueued_mail(AccessRequestMailer, :digest).exactly(2).times

    mail = AccessRequestMailer.digest(operators.first, 3)
    expect(mail.body.encoded).to include(I18n.t("access_request_mailer.digest.body", count: 3))
    expect(mail.body.encoded).not_to include(AccessRequest.first.email_address)
  end

  it "counts a request once" do
    create_list(:access_request, 3)
    described_class.perform_now

    expect { described_class.perform_now }.not_to have_enqueued_mail(AccessRequestMailer, :digest)
  end

  it "counts a request that arrives after the run on the next day" do
    create(:access_request)
    described_class.perform_now
    create(:access_request)

    expect { described_class.perform_now }
      .to have_enqueued_mail(AccessRequestMailer, :digest).with(an_instance_of(User), 1).twice
  end

  it "warns in the log, and still stamps, when no operator can be told" do
    operators.each { |user| Operatorship.find_by!(user: user).revoke! }
    request = create(:access_request)
    allow(Rails.logger).to receive(:warn).and_call_original

    expect { described_class.perform_now }.not_to have_enqueued_mail(AccessRequestMailer, :digest)

    expect(Rails.logger).to have_received(:warn).with(/no operator/).once
    expect(request.reload.digested_at).to be_present
  end

  it "writes no audit row when it stamps requests" do
    create(:access_request)

    expect { described_class.perform_now }.not_to change(ActivityLog, :count)
  end

  it "skips a discarded operator" do
    Operatorship.find_by!(user: operators.last).revoke!
    create(:access_request)

    expect { described_class.perform_now }.to have_enqueued_mail(AccessRequestMailer, :digest).once
  end

  it "skips a suspended operator" do
    operators.last.update!(suspended_at: Time.current)
    create(:access_request)

    expect { described_class.perform_now }.to have_enqueued_mail(AccessRequestMailer, :digest).once
    expect(enqueued_jobs.last[:args].to_s).to include(operators.first.to_global_id.to_s)
    expect(enqueued_jobs.last[:args].to_s).not_to include(operators.last.to_global_id.to_s)
  end

  it "leaves decided requests out of the count" do
    create(:access_request).admit!(by: operators.first)

    expect { described_class.perform_now }.not_to have_enqueued_mail(AccessRequestMailer, :digest)
  end
end
