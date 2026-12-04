# frozen_string_literal: true

RSpec.shared_examples 'an audit lookup table' do |seeded_code|
  it '.id_for! returns a numeric id for a seeded code' do
    expect(described_class.id_for!(seeded_code)).to be_a(Integer)
  end

  it '.id_for! raises ArgumentError on an unknown code' do
    expect { described_class.id_for!('does.not.exist') }
      .to raise_error(ArgumentError, /Unknown audit/)
  end

  it '.refresh_cache! clears the memo so the next read re-queries' do
    described_class.id_for!(seeded_code) # warm
    described_class.refresh_cache!
    expect(described_class.instance_variable_get(:@cache)).to be_nil
    expect(described_class.id_for!(seeded_code)).to be_a(Integer) # re-populates
  end
end
