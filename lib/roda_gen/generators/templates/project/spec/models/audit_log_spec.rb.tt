# frozen_string_literal: true

require 'spec_helper'

RSpec.describe AuditLog do
  # user.login is migration-seeded, insert_conflict keeps the spec self-contained if the seed moves
  before do
    AuditAction.dataset.insert_conflict.insert(code: 'user.login', category: 'auth')
    AuditAction.refresh_cache!
  end

  # AuditLog.record returns nil (db.run insert_sql, no RETURNING, since the web role has no SELECT
  # on audit_log), so what landed is checked through the dataset
  describe '.record' do
    let(:dataset) { described_class.dataset }

    # Rows persist across suites within a rake test:all run, so each actor_label embeds the spec description

    it 'inserts a row and resolves all four lookup codes' do
      described_class.record(
        action:      'user.login',
        actor_type:  :user,
        actor_id:    42,
        actor_label: '<spec: AuditLog.record resolves the four lookup codes>',
        status:      :success
      )
      row = dataset.where(actor_id: 42).order(Sequel.desc(:occurred_at)).first
      expect(row[:audit_log_id]).to be_a(String) # uuid
      expect(row[:actor_id]).to    eq(42)
      expect(row[:action_id]).to   eq(AuditAction.id_for!('user.login'))
      expect(row[:status_id]).to   eq(AuditStatus.id_for!(:success))
    end

    it 'defaults actor_type to :system and status to :success' do
      label = '<spec: AuditLog.record defaults actor_type to :system, status to :success>'
      described_class.record(action: 'user.login', actor_label: label)
      row = dataset.where(actor_label: label).order(Sequel.desc(:occurred_at)).first
      expect(row[:actor_type_id]).to eq(AuditActorType.id_for!(:system))
      expect(row[:status_id]).to     eq(AuditStatus.id_for!(:success))
    end

    it 'raises with a copy-pasteable AuditAction.create when the action is unregistered' do
      expect do
        described_class.record(action: 'never.registered')
      end.to raise_error(ArgumentError, /never\.registered.*Register it first.*AuditAction\.create/m)
    end

    it 'raises when actor_type is unknown' do
      expect do
        described_class.record(action: 'user.login', actor_type: :ghost)
      end.to raise_error(ArgumentError, /Unknown audit actor type: :ghost/)
    end

    it 'projects metadata.impersonator_id via the virtual generated column' do
      described_class.record(
        action:      'user.login',
        actor_type:  :user,
        actor_id:    1,
        actor_label: '<spec: AuditLog projects metadata.impersonator_id via virtual column>',
        metadata:    { impersonator_id: 99 }
      )
      row = dataset.where(actor_id: 1).order(Sequel.desc(:occurred_at)).first
      expect(row[:impersonator_id]).to eq(99)
    end

    # ip_address is PG inet. Anything not a single IP must become NULL, otherwise the insert crashes
    # and 500-on-known vs 401-on-unknown becomes an account-enumeration oracle
    describe 'ip_address sanitization' do
      def latest_for(label)
        dataset.where(actor_label: label).order(Sequel.desc(:occurred_at)).first
      end

      it 'stores a valid IPv4 untouched' do
        label = '<spec: ip_address sanitization keeps IPv4>'
        described_class.record(action: 'user.login', actor_label: label, ip_address: '203.0.113.9')
        expect(latest_for(label)[:ip_address].to_s).to eq('203.0.113.9')
      end

      it 'stores a valid IPv6 untouched' do
        label = '<spec: ip_address sanitization keeps IPv6>'
        described_class.record(action: 'user.login', actor_label: label, ip_address: '2001:db8::1')
        expect(latest_for(label)[:ip_address].to_s).to eq('2001:db8::1')
      end

      it 'stores NULL for a comma-separated XFF list' do
        label = '<spec: ip_address sanitization rejects XFF list>'
        expect do
          described_class.record(action: 'user.login', actor_label: label,
                                 ip_address: '203.0.113.9, 198.51.100.7')
        end.not_to raise_error
        expect(latest_for(label)[:ip_address]).to be_nil
      end

      it 'stores NULL for non-IP garbage' do
        label = '<spec: ip_address sanitization rejects non-IP>'
        described_class.record(action: 'user.login', actor_label: label, ip_address: 'not-an-ip')
        expect(latest_for(label)[:ip_address]).to be_nil
      end

      it 'stores NULL for empty / nil / whitespace-only' do
        [nil, '', '   '].each_with_index do |bad, i|
          label = "<spec: ip_address sanitization rejects blank #{i}>"
          described_class.record(action: 'user.login', actor_label: label, ip_address: bad)
          expect(latest_for(label)[:ip_address]).to be_nil
        end
      end
    end
  end

  # Specs run as the schema owner with SELECT + UPDATE on audit_log.audit_log, erase itself runs as DATABASE_ROLE=app
  describe '.erase_for_account! — GDPR Art. 17 redaction' do
    let(:account_id) { 4242 }
    let(:row) { described_class.dataset.where(actor_id: account_id).first }

    def signup_payload
      {
        first_name: 'Alice', last_name: 'Andersson',
        address: 'Storgatan 1', postal_code: '11122', city: 'Stockholm', country: 'SE',
        mobile_number: '+46701234567', personal_identity_number: '198001019876',
        gender: 'female', language: 'sv', time_zone: 'Europe/Stockholm',
        email: 'alice@example.test', marketing_consent: true
      }
    end

    before do
      AuditAction.dataset.insert_conflict.insert(code: 'user.profile.update', category: 'auth')
      AuditAction.refresh_cache!
      described_class.record(
        action: 'user.account.create', actor_type: :user, actor_id: account_id,
        actor_label: 'alice@example.test',
        metadata:    { email: 'alice@example.test' },
        payload:     { after: signup_payload },
        ip_address:  '192.0.2.10',
        session_id:  'private-id-hash',
        request_id:  'req-4242'
      )
      described_class.erase_for_account!(account_id)
    end

    it 'redacts actor_label + metadata.email' do
      expect(row[:actor_label]).to       eq('[redacted]')
      expect(row[:metadata]['email']).to eq('[redacted]')
    end

    it 'redacts every PII key inside payload.after' do
      after = row[:payload]['after']
      %w[email first_name last_name address postal_code city mobile_number personal_identity_number
         gender country language time_zone].each do |k|
        expect(after[k]).to eq('[redacted]'), "expected payload.after.#{k} redacted, got #{after[k].inspect}"
      end
    end

    it 'leaves keys outside REDACT_KEYS untouched' do
      expect(row[:payload]['after']['marketing_consent']).to be true
    end

    it 'nulls the network and correlation identifiers' do
      expect(row[:ip_address]).to be_nil
      expect(row[:session_id]).to be_nil
      expect(row[:request_id]).to be_nil
    end

    it 'preserves the audit fact — actor_id and action_id' do
      expect(row[:actor_id]).to  eq(account_id)
      expect(row[:action_id]).to eq(AuditAction.id_for!('user.account.create'))
    end

    it 'leaves a nil actor_label as nil (nothing to redact)' do
      empty_account_id = 5151
      described_class.record(
        action: 'user.account.create', actor_type: :user, actor_id: empty_account_id,
        actor_label: nil,
        metadata: { email: 'noemail@example.test' }
      )
      described_class.erase_for_account!(empty_account_id)
      row = described_class.dataset.where(actor_id: empty_account_id).first
      expect(row[:actor_label]).to be_nil
      expect(row[:metadata]['email']).to eq('[redacted]')
    end
  end

  describe '.redact_pii — recursion shape' do
    it 'recurses into arrays of hashes (each element gets its PII keys masked)' do
      input = [{ 'email' => 'a@b' }, { 'email' => 'c@d', 'theme' => 'dark' }]
      out   = described_class.redact_pii(input)
      expect(out).to eq([{ 'email' => '[redacted]' }, { 'email' => '[redacted]', 'theme' => 'dark' }])
    end
  end

  describe '.erase_for_account! — impersonator + empty cases' do
    before do
      AuditAction.dataset.insert_conflict.insert(code: 'user.profile.update', category: 'auth')
      AuditAction.refresh_cache!
    end

    it 'also redacts rows where the account was the impersonator (metadata.impersonator_id)' do
      target_id = 5051
      admin_id  = 9090
      described_class.record(
        action: 'user.profile.update', actor_type: :user, actor_id: target_id,
        actor_label: 'target@example.test',
        metadata: { email: 'target@example.test', impersonator_id: admin_id }
      )
      described_class.erase_for_account!(admin_id)

      row = described_class.dataset.where(actor_id: target_id).first
      expect(row[:metadata]['email']).to            eq('[redacted]')
      expect(row[:metadata]['impersonator_id']).to  eq(admin_id)
    end

    it 'returns 0 and updates nothing for an account with no audit rows' do
      expect(described_class.erase_for_account!(999_999_999)).to eq(0)
    end
  end

  describe 'current-period partition routing' do
    it "routes today's writes to the concrete current-period partition (not default)" do
      described_class.record(
        action:      'user.login', actor_type: :user, actor_id: 12_345,
        actor_label: '<spec: tableoid probe>'
      )
      landed_in = DB.fetch(<<~SQL, '<spec: tableoid probe>').get(:partition)
        SELECT tableoid::regclass::text AS partition
        FROM audit_log.audit_log
        WHERE actor_label = ?
        LIMIT 1
      SQL
      expected_name, = described_class.partition_for(Date.today, 0, AuditLog::PARTITION_CADENCE)
      expect(landed_in).to eq("audit_log.#{expected_name}")
    end
  end

  describe '.partition_for and .partition_for_period' do
    let(:today) { Date.new(2026, 6, 19) }

    it 'returns the current-month partition for offset 0' do
      expect(described_class.partition_for(today, 0, :monthly))
        .to eq(['audit_log_2026_06', Date.new(2026, 6, 1), Date.new(2026, 7, 1)])
    end

    it 'returns the next-month partition for offset 1' do
      expect(described_class.partition_for(today, 1, :monthly))
        .to eq(['audit_log_2026_07', Date.new(2026, 7, 1), Date.new(2026, 8, 1)])
    end

    it 'returns the current-quarter partition for cadence :quarterly' do
      expect(described_class.partition_for(today, 0, :quarterly))
        .to eq(['audit_log_2026_q2', Date.new(2026, 4, 1), Date.new(2026, 7, 1)])
    end

    it 'returns the next-quarter partition crossing year boundary' do
      year_end = Date.new(2026, 11, 15)
      expect(described_class.partition_for(year_end, 1, :quarterly))
        .to eq(['audit_log_2027_q1', Date.new(2027, 1, 1), Date.new(2027, 4, 1)])
    end

    it 'returns the current-year partition for cadence :yearly' do
      expect(described_class.partition_for(today, 0, :yearly))
        .to eq(['audit_log_2026', Date.new(2026, 1, 1), Date.new(2027, 1, 1)])
    end

    it 'parses YYYY-MM period strings' do
      expect(described_class.partition_for_period('2025-12'))
        .to eq(['audit_log_2025_12', Date.new(2025, 12, 1), Date.new(2026, 1, 1)])
    end

    it 'parses YYYY-Qn period strings' do
      expect(described_class.partition_for_period('2025-Q4'))
        .to eq(['audit_log_2025_q4', Date.new(2025, 10, 1), Date.new(2026, 1, 1)])
    end

    it 'parses YYYY period strings' do
      expect(described_class.partition_for_period('2024'))
        .to eq(['audit_log_2024', Date.new(2024, 1, 1), Date.new(2025, 1, 1)])
    end

    # Unreachable in practice, the rake task validates cadence up front
    it 'raises ArgumentError for an unknown cadence symbol' do
      expect { described_class.partition_for(today, 0, :weekly) }
        .to raise_error(ArgumentError, /unknown cadence/)
    end

    it 'raises ArgumentError for unrecognised period strings' do
      expect { described_class.partition_for_period('not-a-period') }
        .to raise_error(ArgumentError, /Unrecognised period/)
    end
  end

  describe '.drop_partitions_before — retention' do
    # Only drop partitions created here, dropping test:db's bootstrapped ones would push later suites
    # into audit_log_default and mask routing and permission bugs
    after do
      DB.run 'DROP TABLE IF EXISTS audit_log.audit_log_test_2019_01'
      DB.run 'DROP TABLE IF EXISTS audit_log.audit_log_test_2020_01'
    end

    it 'drops partitions whose range_end is at or before the cutoff and returns their names' do
      DB.run "SELECT audit_log.create_partition('audit_log_test_2019_01', '2019-01-01', '2019-02-01')"
      dropped = described_class.drop_partitions_before(Date.new(2019, 2, 1))
      expect(dropped).to include('audit_log_test_2019_01')
      expect(DB[Sequel[:pg_class]].where(relname: 'audit_log_test_2019_01').count).to eq(0)
    end

    it 'leaves the default partition alone when dropping a concrete past partition' do
      DB.run "SELECT audit_log.create_partition('audit_log_test_2020_01', '2020-01-01', '2020-02-01')"
      described_class.drop_partitions_before(Date.new(2020, 2, 1))
      expect(DB[Sequel[:pg_class]].where(relname: 'audit_log_test_2020_01').count).to eq(0)
      expect(DB[Sequel[:pg_class]].where(relname: 'audit_log_default').count).to eq(1)
    end

    it 'accepts a YYYY-MM-DD String cutoff' do
      DB.run "SELECT audit_log.create_partition('audit_log_test_2019_01', '2019-01-01', '2019-02-01')"
      expect(described_class.drop_partitions_before('2019-02-01')).to include('audit_log_test_2019_01')
    end

    # A LIST or HASH bound never parses as FOR VALUES FROM ... TO ..., so never droppable whatever the
    # cutoff. send since the method is private
    it 'returns false from partition_droppable? when the bound is not a parseable range' do
      bogus = { name: 'audit_log_weird', bound: "FOR VALUES IN ('a', 'b')" }
      expect(described_class.send(:partition_droppable?, bogus, Date.new(2999, 12, 31))).to be false
    end
  end

  describe '.evacuate_default_partition — retro-partitioning' do
    # 2018-03 is far enough back not to collide with the bootstrapped partitions, cleanup runs on failure too
    after do
      DB.run 'DROP TABLE IF EXISTS audit_log.audit_log_2018_03'
      DB[Sequel[:audit_log][:audit_log_default]]
        .where(Sequel.lit("occurred_at >= '2018-03-01' AND occurred_at < '2018-04-01'"))
        .delete
    end

    # rubocop:disable-next RSpec/ExampleLength -- end-to-end retro-partitioning check needs the full insert+evacuate+verify chain
    it 'moves rows from audit_log_default into a new partition and attaches it' do
      described_class.record(
        action: 'user.login', actor_type: :user, actor_id: 1234,
        actor_label: '<spec: evacuate_default 2018-03 row 1>'
      )
      # record() lands in today's partition, UPDATE through the parent so PG re-routes the row to audit_log_default
      DB.run "UPDATE audit_log.audit_log SET occurred_at = '2018-03-15' " \
             "WHERE actor_label = '<spec: evacuate_default 2018-03 row 1>'"

      result = described_class.evacuate_default_partition('2018-03')

      expect(result).to include(name: 'audit_log_2018_03', moved: 1, status: :evacuated)

      in_new = DB['SELECT count(*) FROM audit_log.audit_log_2018_03'].single_value
      in_def = DB[Sequel[:audit_log][:audit_log_default]]
               .where(Sequel.lit("occurred_at >= '2018-03-01' AND occurred_at < '2018-04-01'"))
               .count
      expect(in_new).to eq(1)
      expect(in_def).to eq(0)

      attached = DB.fetch(<<~SQL).all
        SELECT child.relname AS name FROM pg_inherits
        JOIN pg_class child  ON child.oid  = pg_inherits.inhrelid
        JOIN pg_class parent ON parent.oid = pg_inherits.inhparent
        WHERE parent.relname = 'audit_log'
      SQL
      expect(attached.map { |r| r[:name] }).to include('audit_log_2018_03')
    end

    it 'returns :already_partitioned when the partition already exists' do
      DB.run "SELECT audit_log.create_partition('audit_log_2018_03', '2018-03-01', '2018-04-01')"
      expect(described_class.evacuate_default_partition('2018-03'))
        .to include(status: :already_partitioned, name: 'audit_log_2018_03', moved: 0)
    end

    it 'returns :nothing_in_default when default has no rows for the period' do
      result = described_class.evacuate_default_partition('2018-03')
      expect(result).to include(status: :nothing_in_default, moved: 0)
    end

    it 'raises ArgumentError for an unrecognised period string' do
      expect { described_class.evacuate_default_partition('not-a-period') }
        .to raise_error(ArgumentError, /Unrecognised period/)
    end

    # Both exit at :nothing_in_default, so no partition is created and nothing to clean up
    it 'parses quarterly periods (YYYY-Q1..Q4)' do
      expect(described_class.evacuate_default_partition('2017-Q2'))
        .to include(name: 'audit_log_2017_q2', status: :nothing_in_default)
    end

    it 'parses yearly periods (YYYY)' do
      expect(described_class.evacuate_default_partition('2016'))
        .to include(name: 'audit_log_2016', status: :nothing_in_default)
    end

    it 'ignores a same-named table in another schema (does not short-circuit to :already_partitioned)' do
      DB.run 'CREATE TABLE public.audit_log_2018_03 (probe int)'

      described_class.record(
        action: 'user.login', actor_type: :user, actor_id: 9876,
        actor_label: '<spec: cross-schema name collision>'
      )
      DB.run "UPDATE audit_log.audit_log SET occurred_at = '2018-03-15' " \
             "WHERE actor_label = '<spec: cross-schema name collision>'"

      expect(described_class.evacuate_default_partition('2018-03'))
        .to include(name: 'audit_log_2018_03', moved: 1, status: :evacuated)
    ensure
      DB.run 'DROP TABLE IF EXISTS public.audit_log_2018_03'
    end
  end
end
