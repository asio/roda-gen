# frozen_string_literal: true

namespace :quality do
  begin
    require 'rubocop/rake_task'
    RuboCop::RakeTask.new(:rubocop) do |t|
      # --ignore-parent-exclusion: an ancestor directory's .rubocop.yml
      # Exclude (a checkout under tmp/, a monorepo) must not blank this
      # project's file discovery
      t.options = ['--display-cop-names', '--ignore-parent-exclusion']
    end
  rescue LoadError
    # Production bundle has no rubocop, the Rakefile must still load
  end

  desc 'Lint ERB views (erb_lint: project RuboCop on embedded Ruby + view checks)'
  task :erb do
    sh parser_shim_env, 'bundle exec erb_lint --lint-all'
  end

  desc 'Generate a browsable code-quality report in tmp/rubycritic'
  task :rubycritic do
    merge_coverage_suites!
    sh parser_shim_env, 'bundle exec rubycritic --coverage-path tmp/coverage/merged'
  end

  desc 'Scan Gemfile.lock for known-vulnerable gem versions (offline)'
  task :audit do
    sh 'bundle exec bundle-audit check'
  end

  namespace :audit do
    desc 'Refresh the ruby-advisory-db, then scan'
    task :update do
      sh 'bundle exec bundle-audit check --update'
    end
  end

  desc 'Run the quality suite: rubocop + erb_lint + bundler-audit gate, then the rubycritic report'
  task all: %w[quality:rubocop quality:erb quality:audit quality:rubycritic]
end

# RubyCritic reads only the first suite in SimpleCov's resultset
# (results.first), so with tiered suites its coverage tab shows one
# tier's numbers as the whole truth. Collapse the suites into a single
# merged resultset in a side directory for rubycritic's eyes only: the
# merged entry holds no branch data, written into the live resultset it
# would poison the next report's branch totals.
# Preloads parser_current_shim.rb into tools that load parser/current,
# see the comment there
def parser_shim_env
  { 'RUBYOPT' => "#{ENV['RUBYOPT']} -r#{File.expand_path('parser_current_shim', __dir__)}".strip }
end

def merge_coverage_suites!
  path = 'tmp/coverage/.resultset.json'
  return unless File.exist?(path)

  require 'json'
  require 'fileutils'
  suites = JSON.parse(File.read(path))

  merged = {}
  suites.each_value do |data|
    data['coverage'].each do |file, cov|
      lines = cov.is_a?(Hash) ? cov['lines'] : cov
      merged[file] = merge_line_hits(merged[file], lines)
    end
  end

  coverage = merged.transform_values { |lines| { 'lines' => lines } }
  FileUtils.mkdir_p('tmp/coverage/merged')
  File.write('tmp/coverage/merged/.resultset.json',
             JSON.generate('RSpec:merged' => { 'coverage' => coverage, 'timestamp' => Time.now.to_i }))
end

# A line stays nil only while every suite skips it, otherwise hits add up
def merge_line_hits(target, lines)
  target ||= Array.new(lines.length)
  lines.each_with_index do |hits, i|
    target[i] = hits.nil? && target[i].nil? ? nil : (target[i] || 0) + (hits || 0)
  end
  target
end
