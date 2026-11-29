valid_modes = %i[open invite_only]
unless valid_modes.include?(Rails.configuration.x.signup.mode)
  raise "Invalid SIGNUP_MODE: #{Rails.configuration.x.signup.mode.inspect}. " \
        "Must be one of: #{valid_modes.join(', ')}"
end

# A bare YAML `on` in deploy.yml reaches ENV as "true", so both spellings count.
access_request_values = { "on" => true, "true" => true, "off" => false, "false" => false, "" => false }
access_requests = Rails.configuration.x.signup.access_requests
unless access_requests.in?([ true, false ])
  access_requests = access_request_values.fetch(access_requests.to_s.strip.downcase) do
    raise "Invalid ACCESS_REQUESTS: #{access_requests.inspect}. Must be one of: on, true, off, false (or blank for off)"
  end
  Rails.configuration.x.signup.access_requests = access_requests
end

if access_requests && Rails.configuration.x.signup.mode != :invite_only
  raise "ACCESS_REQUESTS=on requires SIGNUP_MODE=invite_only (open sign-up has no waitlist to join)"
end

# Join-strategy allowlist: the instance ceiling on per-workspace join_policy.
# :invite is always permitted (it's the universal default); operators opt in
# to additional strategies via SIGNUP_PERMITTED_JOIN_STRATEGIES.
valid_strategies = %i[invite open_link]
unknown_strategies = Rails.configuration.x.signup.permitted_join_strategies - valid_strategies
if unknown_strategies.any?
  raise "Unknown SIGNUP_PERMITTED_JOIN_STRATEGIES: #{unknown_strategies.join(', ')}. " \
        "Must be a subset of: #{valid_strategies.join(', ')}"
end
unless Rails.configuration.x.signup.permitted_join_strategies.include?(:invite)
  raise "SIGNUP_PERMITTED_JOIN_STRATEGIES must include :invite (the universal default)"
end
