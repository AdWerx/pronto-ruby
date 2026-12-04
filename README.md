Your all-in-one ruby Pronto runner.

This [GitHub Action](https://github.com/features/actions) runs [Pronto](https://github.com/prontolabs/pronto) [runners](https://github.com/prontolabs/pronto#runners) on your Ruby project diffs and reports back with a [GitHub Check Run](https://developer.github.com/apps/quickstart-guides/creating-ci-tests-with-the-checks-api/).

![check runs](static/checkrun.png)

![annotations](static/annotations.png)

# Runners

The docker image of this Action includes the following [Pronto Runners](https://github.com/prontolabs/pronto#runners):

- brakeman
- bundler_audit
- eslint_npm
- fasterer
- flay
- ~~poper~~ (removed—no support for pronto 0.11)
- rails_best_practices
- rails_schema
- ~~rails_data_schema~~ (removed—no support for pronto 0.11)
- reek
- rubocop
- scss
- yamllint
- stylelint

The image runs Ruby 4.0 with RuboCop 1.93 (plus rubocop-rails, rubocop-rspec, rubocop-performance and other extensions), Node 26 with ESLint 7.32 and stylelint 13.13, and yamllint.
RuboCop parses your code as the `TargetRubyVersion` in your `.rubocop.yml`, so set it to your project's Ruby version.

# Inputs

| name      | description                                                                                          | default         |
| --------- | ---------------------------------------------------------------------------------------------------- | --------------- |
| `runners` | Space-separated list of pronto runners to run. Must be the preinstalled runners from the list above. | `rubocop`       |
| `target`  | The git target pronto will diff against (`-c`)                                                       | `origin/master` |

# Secrets

A GitHub token is available by default when using actions, but you must include it in the `env` map for this Action to use when creating a check run.

Be sure to include the ENV variable in your job step, and allow the token to create check runs:

```yaml
permissions:
  contents: read
  checks: write
# ...
- uses: adwerx/pronto-ruby@v5.0
  env:
    GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

That's it!

# Configuration

Pronto can be configured via the `.pronto.yml` configuration file in your repo.

# Example

With the defaults (only rubocop):

```yaml
name: Pronto

on:
  - push
  - pull_request

permissions:
  contents: read
  checks: write

jobs:
  run:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
        with:
          fetch-depth: 0
      - uses: adwerx/pronto-ruby@v5.0
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

With specific runners:

```yaml
name: Pronto
# ...
      with:
        runners: >-
          rubocop rails_schema yamllint
```

With `eslint_npm` runner using locally installed eslint:

```yaml
name: Pronto
# ...
    steps:
      - uses: actions/checkout@v5
        with:
          fetch-depth: 0
      - uses: actions/setup-node@v5
      - run: yarn install --ignore-optional --ignore-scripts --frozen-lockfile --non-interactive
      - uses: adwerx/pronto-ruby@v5.0
        with:
          runners: eslint_npm # ...
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

Using the image directly (e.g. a release candidate, or a different formatter):

```yaml
      - uses: docker://adwerx/pronto-ruby:5.0
        with:
          args: run -c origin/main -f text github_action_check_run -r rubocop yamllint
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

Locally:

```sh
docker run --rm -v "$PWD:/data" adwerx/pronto-ruby:5.0 run -c origin/main -f text -r rubocop
```

### Development / Contributions

See [CONTRIBUTING.md](./CONTRIBUTING.md)
