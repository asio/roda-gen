# frozen_string_literal: true

desc 'Open IRB with the full app context (env defaults to RACK_ENV, then development)'
task :irb, [:env] do |_t, args|
  ENV['RACK_ENV'] = args[:env] || ENV['RACK_ENV'] || 'development'
  ENV['DATABASE_ROLE'] = 'app'
  sh 'irb -I. -rconfig/console'
end
