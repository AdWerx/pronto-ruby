# frozen_string_literal: true

require 'pronto/bundler_audit'

# pronto-bundler_audit 0.7.0 forwards `runner:` through `*args`, which Ruby 3+ no longer converts to a keyword.
Pronto::BundlerAudit::Results::ProntoMessagesAdapter.define_singleton_method(:call) do |*args, **kwargs|
  new(*args, **kwargs).call
end
