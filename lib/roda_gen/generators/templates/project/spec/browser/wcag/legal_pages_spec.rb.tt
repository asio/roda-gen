# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'WCAG: legal pages' do
  describe 'GET /legal/contact' do
    it 'has no axe violations' do
      visit '/legal/contact'
      expect(page).to be_axe_clean
    end
  end

  describe 'GET /legal/privacy' do
    it 'has no axe violations' do
      visit '/legal/privacy'
      expect(page).to be_axe_clean
    end
  end

  describe 'GET /legal/cookies' do
    it 'has no axe violations' do
      visit '/legal/cookies'
      expect(page).to be_axe_clean
    end
  end

  describe 'GET /legal/disclaimer' do
    it 'has no axe violations' do
      visit '/legal/disclaimer'
      expect(page).to be_axe_clean
    end
  end
end
