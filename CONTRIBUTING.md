# Development

Build the container image locally (not pushed):

```sh
docker build -t adwerx/pronto-ruby:local .
```

Run the tests against it:

```sh
make spec/fixtures/test.git
docker run --rm -v "$PWD:/runner" -w /runner --entrypoint /runner/dev_entrypoint.sh adwerx/pronto-ruby:local rspec
```

`make test` and `make console` do the same against `adwerx/pronto-ruby:latest`, so tag your local build as `latest` to use them.

To try your local image on a real project before pushing it, run it from that project's directory. It lints the project's changes against `origin/main` and prints the results instead of posting check runs:

```sh
cd path/to/your/project
docker run --rm -v "$PWD:/data" adwerx/pronto-ruby:local run -c origin/main -f text -r rubocop
```

See the `Makefile` for more information.

# Base image

The ruby and pronto installation is done in the `Dockerfile` container image. Thus, pronto and runners are portable and can be run easily locally or otherwise. The code and formatter for the GitHub Action itself are added to the container image.

# Releasing

1. Push a release candidate: `make image TAG=x.x-rc0` (builds amd64 + arm64 and pushes to Docker Hub). Pushing a tag never changes `latest` or any other tag.
2. Test it from a consuming repo with `uses: docker://adwerx/pronto-ruby:x.x-rc0`.
3. Push the release image: `make image TAG=x.x`.
4. Update the image tag in `action.yml`, add a CHANGELOG entry, and tag the commit `vx.x`.
5. Create a release through GitHub's UI with the CHANGELOG details in the description.

Never move or delete a released image tag or git tag: workflows outside this repo pin them.

# Tests

Unzip the test git archive: `make spec/fixtures/test.git`

The test suite uses RSpec and WebMock.

## Registering the formatter

The `github_action_check_run` formatter is added with `Pronto::Formatter.register`. This formatter is what posts Check Runs to github for the SHA being built (`GITHUB_SHA`).
