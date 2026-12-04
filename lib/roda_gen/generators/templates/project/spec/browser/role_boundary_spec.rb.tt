# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'browser-suite role boundary' do
  it 'browser specs drive the in-process app as the foo_web role' do
    role = DB[Sequel.lit('SELECT current_user')].get(:current_user)
    expect(role).to end_with('_web')
  end
end
