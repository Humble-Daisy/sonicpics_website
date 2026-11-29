require "rails_helper"

RSpec.describe AccessRequest do
  let(:operator) { create(:user) }

  before { allow(Rails.configuration.x.signup).to receive(:access_requests).and_return(true) }

  describe ".request!" do
    it "stores the address normalized, with the note" do
      described_class.request!(" Pat@Example.COM ", note: "Hello")

      request = described_class.sole
      expect(request.email_address).to eq("pat@example.com")
      expect(request.note).to eq("Hello")
    end

    it "does nothing when a request already holds the address" do
      create(:access_request, email_address: "pat@example.com")

      expect { described_class.request!("PAT@example.com") }.not_to change(described_class, :count)
    end

    it "does nothing when a user already holds the address" do
      create(:user, email_address: "pat@example.com")

      expect { described_class.request!("Pat@example.com") }.not_to change(described_class, :count)
    end

    it "swallows an invalid address silently" do
      expect { described_class.request!("not-an-email") }.not_to change(described_class, :count)
    end

    it "swallows a lost uniqueness race" do
      allow(described_class).to receive(:create!).and_raise(ActiveRecord::RecordNotUnique)

      expect { described_class.request!("pat@example.com") }.not_to raise_error
    end

    it "writes no ActivityLog" do
      expect { described_class.request!("pat@example.com") }.not_to change(ActivityLog, :count)
    end
  end

  describe "validations" do
    it "caps the note at 500 characters" do
      expect(build(:access_request, note: "a" * 501)).not_to be_valid
      expect(build(:access_request, note: "a" * 500)).to be_valid
    end
  end

  describe ".admitted?" do
    it "is true for an admitted address in any case or padding" do
      described_class.request!(" Pat@Example.COM ")
      described_class.sole.admit!(by: operator)

      expect(described_class.admitted?("pat@example.com")).to be(true)
      expect(described_class.admitted?(" PAT@example.com ")).to be(true)
    end

    it "is false for a pending, declined or unknown address" do
      create(:access_request, email_address: "wait@example.com")
      create(:access_request, email_address: "no@example.com").decline!(by: operator)

      expect(described_class.admitted?("wait@example.com")).to be(false)
      expect(described_class.admitted?("no@example.com")).to be(false)
      expect(described_class.admitted?("who@example.com")).to be(false)
    end

    it "is false once the setting is off" do
      create(:access_request, email_address: "pat@example.com").admit!(by: operator)
      allow(Rails.configuration.x.signup).to receive(:access_requests).and_return(false)

      expect(described_class.admitted?("pat@example.com")).to be(false)
    end
  end

  describe "#admit! and #decline!" do
    let(:request) { create(:access_request) }

    it "admit! stamps the time and the operator" do
      expect(request.admit!(by: operator)).to be(true)

      expect(request.reload).to have_attributes(admitted_by: operator, declined_at: nil)
      expect(request.admitted_at).to be_present
    end

    it "a second admit! returns false and keeps the first admitted_at" do
      request.admit!(by: operator)
      first = request.reload.admitted_at

      travel 1.hour do
        expect(request.admit!(by: operator)).to be(false)
      end
      expect(request.reload.admitted_at).to eq(first)
    end

    it "decline! stamps the time and returns false when already decided" do
      expect(request.decline!(by: operator)).to be(true)
      expect(request.reload.declined_at).to be_present
      expect(request.decline!(by: operator)).to be(false)
      expect(request.admit!(by: operator)).to be(false)
    end

    it "writes exactly one admin-visible instance-level ActivityLog on admit!" do
      request && operator
      expect { request.admit!(by: operator) }.to change(ActivityLog, :count).by(1)

      expect(ActivityLog.last).to have_attributes(
        action: "access_request.updated", visibility: "admin", workspace_id: nil
      )
    end

    it "writes none on creation" do
      expect { request }.not_to change(ActivityLog, :count)
    end

    it "nullifies admitted_by when the operator is deleted" do
      request.admit!(by: operator)
      operator.destroy!

      expect(request.reload.admitted_by_id).to be_nil
    end
  end

  describe "scopes" do
    it "pending excludes decided; undigested also excludes digested; stale is older than 180 days" do
      pending_row = create(:access_request)
      digested = create(:access_request, digested_at: Time.current)
      admitted = create(:access_request).tap { |r| r.admit!(by: operator) }
      declined = create(:access_request).tap { |r| r.decline!(by: operator) }
      old = create(:access_request, created_at: 181.days.ago)

      expect(described_class.pending).to contain_exactly(pending_row, digested, old)
      expect(described_class.undigested).to contain_exactly(pending_row, old)
      expect(described_class.stale).to contain_exactly(old)
      expect([ admitted, declined ]).to all(be_persisted)
    end

    it "pending_first lists pending rows newest first, then decided rows newest first" do
      old_pending = create(:access_request, created_at: 2.days.ago)
      new_decided = create(:access_request, created_at: 1.minute.ago).tap { |r| r.admit!(by: operator) }
      old_decided = create(:access_request, created_at: 3.days.ago).tap { |r| r.decline!(by: operator) }
      new_pending = create(:access_request, created_at: 1.day.ago)

      expect(described_class.pending_first).to eq([ new_pending, old_pending, new_decided, old_decided ])
    end
  end

  describe "#decided?" do
    it "is true once admitted or declined, false while pending" do
      expect(create(:access_request)).not_to be_decided
      expect(create(:access_request).tap { |r| r.admit!(by: operator) }).to be_decided
      expect(create(:access_request).tap { |r| r.decline!(by: operator) }).to be_decided
    end
  end
end
