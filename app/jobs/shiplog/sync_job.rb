module Shiplog
  class SyncJob < ApplicationJob
    def perform
      client = Github::Client.new
      repositories = Shiplog.config.repository_names.map { |full_name| Repository.find_or_create_by!(full_name:) }
      repositories.each { |repository| isolating_repository(repository) { Sync::RepositorySync.new(repository, client:).call } }
      Drafter.call
    end
  end
end
