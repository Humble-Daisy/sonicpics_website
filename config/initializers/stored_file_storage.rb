limit = Rails.application.config_for(:stored_files)[:workspace_storage]
unless limit.nil? || (limit.is_a?(Integer) && limit.positive?)
  raise ArgumentError, "workspace_storage in config/stored_files.yml must be a whole number of bytes, or blank for no limit, got #{limit.inspect}"
end
