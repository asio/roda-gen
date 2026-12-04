# frozen_string_literal: true

require 'spec_helper'

# consent_kit renders the banner as an open non-modal <dialog> and the preferences UI as a native popover, no
# JavaScript. Pins the layout's half so drift in views/consent_kit/_banner.erb fails here rather than in a browser
RSpec.describe 'consent banner without JavaScript' do
  # Any public layout-rendering page would do
  def layout_page
    get '/legal/disclaimer'
    follow_redirect! while last_response.redirect?
    last_response.body
  end

  # route_csrf is path-bound, so take the token from the banner's own form, not the first _csrf on the page
  def accept_all
    token = layout_page[/<form id="consent-kit-accept-all-form".*?name="_csrf"\s+value="([^"]+)"/m, 1]
    post '/consent', 'categories[]' => %w[necessary], '_csrf' => token
  end

  it 'renders the banner open with the two binary-choice buttons while no consent is recorded' do
    html = layout_page
    expect(html).to include('<dialog open id="consent-banner-dialog"')
    expect(html).to match(/<button[^>]+form="consent-kit-only-necessary-form"/)
    expect(html).to match(/<button[^>]+form="consent-kit-accept-all-form"/)
  end

  it 'ships the two hidden forms the banner buttons submit to' do
    html = layout_page
    expect(html).to match(%r{<form id="consent-kit-only-necessary-form"[^>]+action="/consent"[^>]+method="post"})
    expect(html).to match(%r{<form id="consent-kit-accept-all-form"[^>]+action="/consent"[^>]+method="post"})
  end

  it 'always renders the preferences popover and a button that opens it' do
    html = layout_page
    expect(html).to include('<div id="consent-preferences" popover')
    expect(html).to match(/<button[^>]+popovertarget="consent-preferences"/)
  end

  it 'drops the banner once consent is recorded but keeps the popover' do
    accept_all
    html = layout_page
    expect(html).not_to include('id="consent-banner-dialog"')
    expect(html).to include('<div id="consent-preferences" popover')
  end
end
