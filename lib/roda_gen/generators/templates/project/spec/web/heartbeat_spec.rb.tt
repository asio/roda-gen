# frozen_string_literal: true

require 'spec_helper'

RSpec.describe '/heartbeat routes' do
  describe 'GET /heartbeat/live' do
    it 'returns "ok" (process up, no external checks)' do
      get '/heartbeat/live'
      expect(last_response.status).to eq(200)
      expect(last_response.body).to eq('ok')
    end
  end

  describe 'GET /heartbeat/db' do
    it 'returns "ok" when the DB is reachable' do
      get '/heartbeat/db'
      expect(last_response.status).to eq(200)
      expect(last_response.body).to eq('ok')
    end

    it 'returns 503 "not ok" when the DB raises (no exception class leaked)' do
      allow(DB).to receive(:fetch).and_raise(Sequel::DatabaseError, 'connection lost')
      get '/heartbeat/db'
      expect(last_response.status).to eq(503)
      expect(last_response.body).to eq('not ok')
    end
  end

  describe 'GET /heartbeat/redis' do
    it 'returns "ok" when Redis pings back' do
      conn = instance_double(Redis, ping: 'PONG')
      allow(REDIS).to receive(:with).and_yield(conn)
      get '/heartbeat/redis'
      expect(last_response.status).to eq(200)
      expect(last_response.body).to eq('ok')
    end

    it 'returns 503 "not ok" when Redis is unreachable' do
      allow(REDIS).to receive(:with).and_raise(Redis::CannotConnectError, 'down')
      get '/heartbeat/redis'
      expect(last_response.status).to eq(503)
      expect(last_response.body).to eq('not ok')
    end
  end

  describe 'GET /heartbeat' do
    it 'returns JSON summary when both checks pass' do
      conn = instance_double(Redis, ping: 'PONG')
      allow(REDIS).to receive(:with).and_yield(conn)

      get '/heartbeat'
      expect(last_response.status).to eq(200)
      expect(last_response.headers['Content-Type']).to start_with('application/json')
      expect(JSON.parse(last_response.body)).to eq('db' => 'ok', 'redis' => 'ok')
    end

    it 'returns 503 when any check fails (body marks the failing one "down")' do
      allow(REDIS).to receive(:with).and_raise(Redis::CannotConnectError)

      get '/heartbeat'
      expect(last_response.status).to eq(503)
      expect(JSON.parse(last_response.body)).to eq('db' => 'ok', 'redis' => 'down')
    end
  end
end
