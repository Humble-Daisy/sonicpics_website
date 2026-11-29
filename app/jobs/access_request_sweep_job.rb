# frozen_string_literal: true

# Deletes access requests older than 180 days, whatever their state. Batched
# delete_all so SQLite's writer lock is released between rounds.
class AccessRequestSweepJob < ApplicationJob
  queue_as :low

  def perform
    AccessRequest.stale.in_batches(of: 100, &:delete_all)
  end
end
