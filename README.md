# github-actions

Reusable GitHub Actions workflows for platform repositories: Terraform, Helm,
Go, container images (scan, SBOM, keyless signing) and Kind end-to-end tests.

Every workflow is exercised on each push by [`self-test.yml`](.github/workflows/self-test.yml)
against small fixtures in [`tests/fixtures`](tests/fixtures), the same way a
consuming repository calls it.

| Workflow | What it does |
|---|---|
| [`terraform.yml`](.github/workflows/terraform.yml) | `fmt -check`, `init -backend=false`, `validate`, `terraform test` |
| [`helm.yml`](.github/workflows/helm.yml) | finds every chart, builds dependencies, `helm lint --strict`, renders with default and `ci/*-values.yaml`, validates with kubeconform |
| [`go.yml`](.github/workflows/go.yml) | `gofmt`, `go mod tidy -diff`, `go vet`, `go test -race` with coverage, `govulncheck` |
| [`container.yml`](.github/workflows/container.yml) | build, Trivy scan, Syft SPDX SBOM; optionally push to GHCR, cosign keyless sign, SBOM attestation, verify |
| [`kind-e2e.yml`](.github/workflows/kind-e2e.yml) | throwaway Kind cluster, runs your script, exports cluster logs on failure |

## Usage

Reference a workflow by tag or commit SHA, never by branch:

```yaml
jobs:
  terraform:
    uses: yasin-karagoz/github-actions/.github/workflows/terraform.yml@<sha>
    with:
      working-directory: infra

  helm:
    uses: yasin-karagoz/github-actions/.github/workflows/helm.yml@<sha>
    with:
      charts-dir: charts
      kubernetes-version: "1.37.0"

  go:
    uses: yasin-karagoz/github-actions/.github/workflows/go.yml@<sha>

  image:
    needs: go
    permissions:
      contents: read
      packages: write   # push to GHCR
      id-token: write   # Sigstore keyless signing
    uses: yasin-karagoz/github-actions/.github/workflows/container.yml@<sha>
    with:
      image: ghcr.io/${{ github.repository }}   # must be lowercase
      push: ${{ github.ref == 'refs/heads/main' }}

  e2e:
    uses: yasin-karagoz/github-actions/.github/workflows/kind-e2e.yml@<sha>
    with:
      script: test/e2e/run.sh
```

Every input has a default and a description in the workflow file. The ones you
are most likely to change:

- **terraform**: `working-directory`, `terraform-version`, `run-tests`
- **helm**: `charts-dir`, `helm-version`, `kubernetes-version`, `strict-lint`
- **go**: `working-directory`, `race`, `govulncheck`, `artifact-name`
- **container**: `image` (required), `context`, `dockerfile`, `platform`,
  `scan-severity`, `push`, `sign`, `artifact-name`
- **kind-e2e**: `script` (required), `cluster-config`, `node-image`,
  `kind-version`, `timeout-minutes`

## Container pipeline

```
build (load into local daemon) ─▶ Trivy scan ─▶ Syft SBOM ─▶ [push] ─▶ [cosign sign + attest SBOM] ─▶ [verify]
```

- The image is scanned **before** it is pushed. An image with fixable
  `CRITICAL`/`HIGH` findings is never published.
- The SBOM is always uploaded as a workflow artifact. When pushing, it is also
  attached to the image as a signed SPDX attestation.
- Signing is keyless. The certificate is issued for the workflow's GitHub
  OIDC identity, so there is no signing key to store or rotate.

Verify an image signed by this workflow. The identity is the reusable
workflow, not the calling repository's workflow:

```bash
cosign verify ghcr.io/OWNER/NAME@sha256:... \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github\.com/yasin-karagoz/github-actions/\.github/workflows/container\.yml@.+$'
```

The same identity can be enforced at admission time, for example with a
Kyverno `ImageValidatingPolicy`, as in
[devops-local-lab](https://github.com/yasin-karagoz/devops-local-lab).

## Security choices

- **Third-party actions are pinned to full commit SHAs**, with the version in a
  comment. Dependabot updates both.
- **Least privilege.** Each workflow declares `contents: read`. Only the
  container job needs more, and only when the caller grants it.
- **`persist-credentials: false`** on every checkout, so the token is not left
  in `.git/config` for later steps.
- **No `${{ inputs.* }}` inside shell scripts.** Inputs reach `run:` steps
  through environment variables, which prevents script injection through
  workflow inputs.
- **No cloud credentials in validation workflows.** `terraform.yml` runs
  without a backend, so it is safe on pull requests from forks.
- Workflows are linted with [actionlint](https://github.com/rhysd/actionlint)
  and shellcheck in CI.

## Tool versions

| Tool | Default |
|---|---|
| Terraform | 1.17.3 |
| Helm | v3.22.2 |
| kubeconform | v0.8.0 (schemas for Kubernetes 1.37.0) |
| govulncheck | v1.11.0 |
| Trivy | 0.77.0 |
| Syft | v1.57.2 |
| cosign | v3.1.6 |
| kind | v0.33.0, node `kindest/node:v1.37.0` (pinned by digest) |

## Repository layout

```
.github/
  workflows/          reusable workflows + self-test.yml
  dependabot.yml
tests/fixtures/
  terraform/          module with variable validation and terraform test
  helm/hello/         chart with a ci/ values file
  go/                 small HTTP service, tests and a distroless Dockerfile
  kind/smoke.sh       deploys the fixture chart into Kind and calls it
```

## License

MIT
