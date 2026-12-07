# frozen_string_literal: true

require 'pronto/bundler_audit'

# pronto-bundler_audit 0.7.0 forwards keyword arguments through `*args`, which Ruby 3+ no longer converts to keywords.
[
  Pronto::BundlerAudit::Results::ProntoMessagesAdapter,
  Pronto::BundlerAudit::GemfileLock::Scanner
].each do |klass|
  klass.define_singleton_method(:call) do |*args, **kwargs|
    new(*args, **kwargs).call
  end
end
