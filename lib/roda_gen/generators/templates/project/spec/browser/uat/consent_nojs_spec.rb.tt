# frozen_string_literal: true

require_relative '../spec_helper'

# A private Capybara::Session on its own driver, javaScriptEnabled: false applies to the whole context and
# visit on the private session bypasses AcceptConsentOnVisit, which would otherwise accept consent and defeat the test
Capybara.register_driver(:playwright_nojs) do |app|
  Capybara::Playwright::Driver.new(
    app,
    browser_type:                   PLAYWRIGHT_BROWSER,
    headless:                       true,
    playwright_cli_executable_path: File.expand_path('../../../node_modules/.bin/playwright', __dir__),
    # Declarative HTML (form submits, popovertarget) keeps working
    javaScriptEnabled:              false
  )
end

RSpec.describe 'UAT: consent without JavaScript' do
  let(:nojs_session) { Capybara::Session.new(:playwright_nojs, Capybara.app) }
  # Any public layout-rendering page would do
  let(:layout_path) { '/legal/disclaimer' }

  # reset_sessions! only iterates Capybara's registered sessions, this private one is not among them
  after { nojs_session.driver.reset! }

  it 'shows the banner open with both choices' do
    nojs_session.visit layout_path
    expect(nojs_session).to have_css('dialog[open]#consent-banner-dialog')
    expect(nojs_session).to have_button(I18n.t('consent_kit.banner.only_necessary'))
    expect(nojs_session).to have_button(I18n.t('consent_kit.banner.accept_all'))
  end

  # The card is taller than a headless viewport, so the Save button sits below the popover's scroll box
  # and the driver reports it hidden. Assert on the popover state and title instead
  it 'opens the preferences popover from the banner through popovertarget alone' do
    nojs_session.visit layout_path
    nojs_session.click_button I18n.t('consent_kit.banner.customize')
    expect(nojs_session).to have_css('#consent-preferences:popover-open')
    expect(nojs_session).to have_css('#consent-preferences-title', text: I18n.t('consent_kit.preferences.title'))
  end

  it 'records consent when Accept all is submitted' do
    nojs_session.visit layout_path
    nojs_session.click_button I18n.t('consent_kit.banner.accept_all')

    # The positive footer probe anchors the wait, the negation alone could pass on a page not yet loaded
    nojs_session.visit layout_path
    expect(nojs_session).to have_css('footer')
    expect(nojs_session).to have_no_css('dialog[open]')
  end

  it 'records consent when Only necessary is submitted' do
    nojs_session.visit layout_path
    nojs_session.click_button I18n.t('consent_kit.banner.only_necessary')

    nojs_session.visit layout_path
    expect(nojs_session).to have_css('footer')
    expect(nojs_session).to have_no_css('dialog[open]')
  end
end
