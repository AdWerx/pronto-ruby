require 'pronto'
require_relative './annotation'

module Pronto
  module Formatter
    class GithubActionCheckRunFormatter < Base
      # GitHub accepts at most 50 annotations per check run request.
      MAX_ANNOTATIONS_PER_REQUEST = 50
      ACCEPT = 'application/vnd.github.antiope-preview+json'.freeze
      INCOMPLETE_NOTE = 'Some annotations could not be posted. Re-run the job to see them all.'.freeze

      def self.name
        'github_action_check_run'
      end

      attr_accessor :messages, :repo, :sha, :check_run

      def format(messages, repo, _)
        self.messages = messages
        self.repo = repo
        self.sha = ENV.fetch('GITHUB_SHA') { repo.head_commit_sha }

        # Keep creating the other runners' check runs, then fail the job.
        errors = Runner.runners.filter_map do |runner|
          create_check_run(runner, messages_by_runner[runner] || [])
          nil
        rescue Octokit::Error, Faraday::Error => e
          e
        end
        raise errors.first if errors.any?

        "#{Runner.runners.size} Check Runs created"
      end

      def client
        @client ||= Octokit::Client.new(
          api_endpoint: config.github_api_endpoint,
          web_endpoint: config.github_web_endpoint,
          access_token: ENV.fetch('GITHUB_TOKEN') { config.github_access_token },
        )
      end

      def create_check_run(runner, runner_messages)
        line_annotations, no_line_annotations = runner_messages.map do |message|
          Annotation.new(message)
        end.partition(&:line?)
        first_batch, *remaining_batches = line_annotations.map(&:to_h).each_slice(MAX_ANNOTATIONS_PER_REQUEST).to_a
        output = check_run_output(runner, runner_messages, no_line_annotations)
        conclusion = runner_messages.any? ? :failure : :success
        completion = -> { { conclusion: conclusion, status: :completed, completed_at: Time.now.iso8601 } }
        progress = remaining_batches.empty? ? completion.call : { status: :in_progress }

        check_run = client.create_check_run(
          repo_slug, runner.title, sha,
          output: output.merge(annotations: first_batch || []), started_at: Time.now.iso8601, accept: ACCEPT, **progress
        )
        add_annotations(check_run, output, remaining_batches, completion)
        check_run
      end

      def check_run_output(runner, runner_messages, no_line_annotations)
        output = { title: runner.title, summary: check_run_summary(runner, runner_messages) }
        if no_line_annotations.any?
          output[:text] = <<~TXT
| sha | level | message |
| --- | --- | --- |
#{no_line_annotations.map(&:to_markdown_s).join("\n")}
          TXT
        end
        output
      end

      def add_annotations(check_run, output, batches, completion)
        batches.each_with_index do |batch, index|
          last_batch = index == batches.size - 1
          client.update_check_run(
            repo_slug, check_run.id,
            output: output.merge(annotations: batch),
            accept: ACCEPT, **(last_batch ? completion.call : {})
          )
        end
      rescue Octokit::Error, Faraday::Error
        complete_incomplete_check_run(check_run, output, completion)
        raise
      end

      # Don't leave the check run in progress when adding annotations fails.
      def complete_incomplete_check_run(check_run, output, completion)
        client.update_check_run(
          repo_slug, check_run.id,
          output: output.merge(summary: "#{output[:summary]}\n#{INCOMPLETE_NOTE}"),
          accept: ACCEPT, **completion.call
        )
      end

      def check_run_summary(runner, runner_messages)
        if runner_messages.any?
          <<~TXT
            There are #{runner_messages.size} issues raised by the #{runner.title} runner.
            See the information below for details.
          TXT
        else
          "Great job! You're all set here."
        end
      end

      def repo_slug
        @repo_slug ||= if ENV.key?('GITHUB_EVENT_PATH')
                         event = JSON.parse(File.read(ENV.fetch('GITHUB_EVENT_PATH')))
                         event.fetch('repository').fetch('full_name')
                       else
                         config.github_slug || fail('no github.slug in pronto config')
                       end
      end

      def messages_by_runner
        @messages_by_runner ||= messages.uniq.group_by(&:runner)
      end

    end
  end
end

Pronto::Formatter.register(Pronto::Formatter::GithubActionCheckRunFormatter)
