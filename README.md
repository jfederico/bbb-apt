# bbb-apt

Debian package repository for BigBlueButton client packages, served via GitHub Pages.

## Packages

| Package | Description |
| --- | --- |
| `bbb-client-meet` | The Meet client for BigBlueButton 4.0 |
| `bbb-client-adapter` | The client contract adapter for stock BigBlueButton |

## Adding the repository

```bash
# Import the signing key
curl -fsSL https://jfederico.github.io/bbb-apt/key.asc \
  | sudo tee /etc/apt/keyrings/bbb-apt.asc > /dev/null

# Add the repository
echo "deb [signed-by=/etc/apt/keyrings/bbb-apt.asc] https://jfederico.github.io/bbb-apt noble-40-clients main" \
  | sudo tee /etc/apt/sources.list.d/bbb-apt.list

# Install
sudo apt update
sudo apt install bbb-client-meet bbb-client-adapter
```

## How it works

The `gh-pages` branch holds a standard Debian apt repository (pool/, dists/, signed Release
files). Packages are published by the CI workflows in the client repos, which call this repo's
`publish` workflow via `workflow_dispatch`.

The repository is signed with a dedicated GPG key. The public key is at `key.asc`; the private
key is stored in this repo's secrets as `GPG_PRIVATE_KEY`.

## Codenames

| Codename | Content |
| --- | --- |
| `noble-40-clients` | `bbb-client-adapter` and `bbb-client-meet` |
| `noble-40-loco` | (planned) Full loco server packages |
