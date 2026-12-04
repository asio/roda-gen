# frozen_string_literal: true

require 'json'

# Path must match spec/spec_helper.rb
SPEC_SUMMARY_DIR = 'tmp/spec_summary'

def rspec(spec_path)
  sh "bundle exec rspec #{spec_path}"
end

namespace :test do
  desc 'Bootstrap the test DB: createdb + bounce + seed + audit partitions'
  # RACK_ENV first, config/database freezes the connection at first load
  task :db do
    ENV['RACK_ENV'] = 'test'
    Rake::Task['db:create'].invoke('test')
    Rake::Task['db:bounce'].invoke('test')
    Rake::Task['db:seed'].invoke('test')
    # Without partitions audit rows land in audit_log_default and partition grants stay untested
    Rake::Task['audit:add_next'].invoke('5', '', 'test')
  end

  desc 'Run model specs'
  task model: 'test:db' do
    # Set explicitly, spec_helper's ||= would keep the leftover from test:db
    ENV['DATABASE_ROLE'] = 'app'
    rspec('spec/models')
  end

  desc 'Run web specs'
  task web: 'test:db' do
    ENV['DATABASE_ROLE'] = 'web'
    rspec('spec/web')
  end

  desc 'Run daemon specs'
  task daemon: 'test:db' do
    ENV['DATABASE_ROLE'] = 'app'
    rspec('spec/daemons')
  end

  desc 'Run locale parity check (pure YAML structural check, no DB)'
  task :locale do
    rspec('spec/locale_parity_spec.rb')
  end

  desc 'Run all browser specs, `rake test:browser[chromium]` picks the engine (firefox default)'
  task :browser, %i[browser] => 'test:db' do |_, args|
    ENV['DATABASE_ROLE']      = 'web'
    ENV['PLAYWRIGHT_BROWSER'] = (args[:browser] || 'firefox').to_s
    rspec('spec/browser')
  end

  namespace :browser do
    desc 'Run WCAG axe checks (always firefox, axe rules are browser-independent)'
    task wcag: 'test:db' do
      ENV['DATABASE_ROLE']      = 'web'
      ENV['PLAYWRIGHT_BROWSER'] = 'firefox'
      rspec('spec/browser/wcag')
    end

    desc 'Run UAT specs, `rake test:browser:uat[chromium]` picks the engine (firefox default)'
    task :uat, %i[browser] => 'test:db' do |_, args|
      ENV['DATABASE_ROLE']      = 'web'
      ENV['PLAYWRIGHT_BROWSER'] = (args[:browser] || 'firefox').to_s
      rspec('spec/browser/uat')
    end
  end

  desc '(internal) Print the end-of-run summary (suites + coverage + rubycritic)'
  task :summary do
    suites = []
    if Dir.exist?(SPEC_SUMMARY_DIR)
      Dir["#{SPEC_SUMMARY_DIR}/*.json"].each do |path|
        s = JSON.parse(File.read(path)).fetch('summary')
        parts = ["#{s['example_count']} examples", "#{s['failure_count']} failures"]
        parts << "#{s['pending_count']} pending" if s['pending_count'].to_i.positive?
        suites << [File.basename(path, '.json'), parts.join(', ')]
      end
    end

    metrics = []
    require 'simplecov'
    # This rake process never ran SimpleCov.start, point it at the suite's dir
    SimpleCov.coverage_dir 'tmp/coverage'
    # Toggle branch coverage BEFORE reading, else only line totals come back
    SimpleCov.enable_coverage :branch
    if (result = SimpleCov::ResultMerger.merged_result) && !result.total_lines.zero?
      cov = ["lines #{result.covered_percent.round(2)}% (#{result.covered_lines}/#{result.total_lines})"]
      if (b = result.coverage_statistics[:branch])
        cov << "branches #{b.percent.round(2)}% (#{b.covered}/#{b.total})"
      end
      metrics << ['coverage', cov.join(', ')]
    end

    report = 'tmp/rubycritic/report.json'
    if File.exist?(report) && (rc = JSON.parse(File.read(report))) && rc['score']
      modules = rc['analysed_modules'] || []
      smells  = modules.sum { |m| (m['smells'] || []).size }
      unit    = smells == 1 ? 'smell' : 'smells'
      detail  = "score #{rc['score'].round(2)}, #{smells} #{unit} in #{modules.size} files"
      metrics << ['rubycritic', "#{detail} (report: tmp/rubycritic/overview.html)"]
    end

    next if suites.empty? && metrics.empty?

    width = (suites + metrics).map { |label, _| label.length }.max
    puts "\nSummary:"
    suites.each { |label, value| puts "  #{label.ljust(width)}  #{value}" }
    puts unless suites.empty? || metrics.empty?
    metrics.each { |label, value| puts "  #{label.ljust(width)}  #{value}" }
  end

  desc 'Full release gate: all RSpec suites + quality (rubocop, erb_lint, bundler-audit, rubycritic) + coverage'
  task :all do
    FileUtils.rm_rf(SPEC_SUMMARY_DIR)
    Rake::Task['test:db'].invoke

    failed = []
    %w[
      test:model test:web test:daemon test:locale test:browser
      quality:rubocop quality:erb quality:audit quality:rubycritic
    ].each do |t|
      Rake::Task[t].invoke
    rescue StandardError
      failed << t
    ensure
      Rake::Task[t].reenable
    end

    Rake::Task['test:summary'].invoke

    abort "\ntest:all FAILED: #{failed.join(', ')}" if failed.any?
  end
end
