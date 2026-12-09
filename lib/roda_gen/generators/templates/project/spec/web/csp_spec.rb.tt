# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Content-Security-Policy header' do
  it 'carries the directives that have no default-src fallback' do
    get '/'
    follow_redirect! while last_response.redirect?

    csp = last_response.headers['Content-Security-Policy']
    expect(csp).to include("default-src 'self'")
    expect(csp).to include("form-action 'self'")
    expect(csp).to include("base-uri 'none'")
    expect(csp).to include("frame-ancestors 'none'")
  end
end
