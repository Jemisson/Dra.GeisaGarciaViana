# frozen_string_literal: true

Fixnum = Integer unless Object.const_defined?(:Fixnum)
Bignum = Integer unless Object.const_defined?(:Bignum)

require 'mina/rails'
require 'mina/git'
require 'mina/rvm'

set :ruby_version, 'ruby-3.4.1'

# Repository project
set :application_name, 'geisa-site'
set :domain, '179.197.76.210'
set :deploy_to, '/home/production/geisa-site'
set :repository, 'git@github.com:Jemisson/Dra.GeisaGarciaViana.git'
set :branch, 'master'
set :user, 'production'
set :port, '22'
set :forward_agent, true
set :rails_env, 'production'

task :remote_environment do
  invoke :"rvm:use[#{fetch(:ruby_version)}]"
end

task :bundle_install_fixed do
  queue! %(bundle config set --local deployment true)
  queue! %(bundle config set --local path "#{deploy_to}/shared/bundle")
  queue! %(bundle config set --local without "development test")
  queue! %(bundle install --jobs 4 --retry 3)
end

task setup: :remote_environment do
  queue! %(mkdir -p "#{deploy_to}/shared/log")
  queue! %(chmod g+rx,u+rwx "#{deploy_to}/shared/log")

  queue! %(mkdir -p "#{deploy_to}/shared/storage")
  queue! %(chmod g+rx,u+rwx "#{deploy_to}/shared/storage")

  queue! %(touch "#{deploy_to}/shared/storage/index.html")

  queue! %(mkdir -p "#{deploy_to}/shared/config")
  queue! %(chmod g+rx,u+rwx "#{deploy_to}/shared/config")

  queue! %(mkdir -p "#{deploy_to}/shared/pids")
  queue! %(chmod g+rx,u+rwx "#{deploy_to}/shared/pids")

  queue! %(mkdir -p "#{deploy_to}/shared/tmp")
  queue! %(chmod g+rx,u+rwx "#{deploy_to}/shared/tmp")

  queue! %(mkdir -p "#{deploy_to}/shared/tmp/pids")
  queue! %(chmod g+rx,u+rwx "#{deploy_to}/shared/tmp/pids")

  queue! %(touch "#{deploy_to}/shared/config/database.yml")
  queue  %(echo "-----> Be sure to edit 'shared/config/database.yml'.")

  queue! %(touch "#{deploy_to}/shared/config/application.yml")
  queue  %(echo "-----> Be sure to edit 'shared/config/application.yml'.")

  queue! %(touch "#{deploy_to}/shared/config/secrets.yml")
  queue  %(echo "-----> Be sure to edit 'shared/config/secrets.yml'.")
end

desc 'Deploys the current version to the server.'
task deploy: :remote_environment do
  deploy do
    invoke :'git:clone'
    invoke :'deploy:link_shared_paths'
    invoke :bundle_install_fixed
    invoke :'rails:db_migrate'
    invoke :'rails:assets_precompile'
    invoke :'deploy:cleanup'

    to :launch do
      queue %(echo -n '-----> Creating new restart.txt: ')
      queue "touch #{deploy_to}/shared/tmp/restart.txt"
    end
  end
end

# Server Production
task :production do
  set :rails_env, ENV.fetch('PRODUCTION_RAILS_ENV', 'production')
  set :user, ENV.fetch('PRODUCTION_DEPLOY_USER', 'production')
  set :domain, ENV.fetch('PRODUCTION_DEPLOY_HOST', '179.197.76.210')
  set :port, ENV.fetch('PRODUCTION_DEPLOY_PORT', '22')
  set :deploy_to, ENV.fetch('PRODUCTION_DEPLOY_TO', '/home/production/geisa-site')
  set :branch, ENV.fetch('PRODUCTION_DEPLOY_BRANCH', 'master')
end

# Server Staging
task :staging do
  set :rails_env, ENV.fetch('STAGING_RAILS_ENV', 'staging')
  set :user, ENV.fetch('STAGING_DEPLOY_USER', 'staging')
  set :domain, ENV.fetch('STAGING_DEPLOY_HOST', '179.199.128.118')
  set :port, ENV.fetch('STAGING_DEPLOY_PORT', '22')
  set :deploy_to, ENV.fetch('STAGING_DEPLOY_TO', '/home/staging/geisa-site')
  set :branch, ENV.fetch('STAGING_DEPLOY_BRANCH', 'master')
end

# Fix
set :term_mode, nil

set :shared_paths, ['public/uploads', 'config/database.yml', 'log', 'tmp', 'storage', 'config/application.yml', 'config/secrets.yml']

# Show logs
desc 'Show logs rails.'
task 'logs:rails': :remote_environment do
  queue 'echo "Contents of the log file are as follows:"'
  queue "tail -f #{deploy_to}/shared/log/#{fetch(:rails_env)}.log"
end

desc 'Show logs Nginx.'
task 'logs:nginx': :remote_environment do
  queue 'echo "Contents of the log file are as follows:"'
  queue 'tail -f /opt/nginx/logs/error.log'
end

# Roolback
desc 'Rolls back the latest release'
task rollback: :remote_environment do
  queue! %(echo "-----> Rolling back to previous release for instance: #{domain}")

  # Delete existing sym link and create a new symlink pointing to the previous release
  queue %(echo -n "-----> Creating new symlink from the previous release: ")
  queue %(ls "#{deploy_to}/releases" -Art | sort | tail -n 2 | head -n 1)
  queue! %(ls -Art "#{deploy_to}/releases" | sort | tail -n 2 | head -n 1 | xargs -I active ln -nfs "#{deploy_to}/releases/active" "#{deploy_to}/current")

  # Remove latest release folder (active release)
  queue %(echo -n "-----> Deleting active release: ")
  queue %(ls "#{deploy_to}/releases" -Art | sort | tail -n 1)
  queue! %(ls "#{deploy_to}/releases" -Art | sort | tail -n 1 | xargs -I active rm -rf "#{deploy_to}/releases/active")

  queue %(echo -n "-----> Creating new restart.txt: ")
  queue "touch #{deploy_to}/shared/tmp/restart.txt"
end

# Maintenance
# TornOff (Necessary gem https://github.com/biola/turnout)
desc 'TurnOff'
task 'system:turnoff': :remote_environment do
  queue %(echo -n "-----> Turn Off System: ")
  queue! %(cd "#{deploy_to}/current")
  queue "RAILS_ENV=#{rails_env} bundle exec rake maintenance:start"
end

desc 'TurnOn'
task 'system:turnon': :remote_environment do
  queue %(echo -n "-----> Turn Off System: ")
  queue! %(cd "#{deploy_to}/current")
  queue "RAILS_ENV=#{rails_env} bundle exec rake maintenance:end"
end
