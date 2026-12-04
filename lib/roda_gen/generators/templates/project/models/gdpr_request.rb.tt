# frozen_string_literal: true

# Queued by the web role, drained by lib/daemon/gdpr_worker.rb as the app role
class GdprRequest < Sequel::Model
  many_to_one :account

  def self.enqueue(account_id, type)
    request = create(account_id: account_id, type: type.to_s)
    db.notify(:gdpr_request, payload: request.pk.to_s)
    request
  end

  def self.pending
    where(status: 'pending').order(:gdpr_request_id)
  end

  def done!
    mark('done')
  end

  def failed!(message)
    mark('failed', message)
  end

  private

  def mark(status, error = nil)
    # Time.now, not Sequel::CURRENT_TIMESTAMP, auto_validations rejects the SQL
    # literal as a non-time value
    update(status: status, error: error, processed_at: Time.now)
  end
end
