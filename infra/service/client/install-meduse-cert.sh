#!/usr/bin/env bash
# Install the meduse root certificate (Caddy internal CA) on this machine,
# then set the environment variables needed by Python and Node (Qwen Code).
# Supports Fedora/RHEL, Debian/Ubuntu, Gentoo, Arch and macOS.
# Usage: ./install-meduse-cert.sh [path/to/meduse-root.crt]
set -euo pipefail

crt_src="${1:-./meduse-root.crt}"
if [[ ! -f "$crt_src" ]]; then
  echo "Certificate not found: $crt_src" >&2
  exit 1
fi

# Show what is about to be trusted, to compare with the fingerprint published by the admins.
echo "Certificate to trust:"
openssl x509 -in "$crt_src" -noout -subject -fingerprint -sha256
read -r -p "Does the SHA256 fingerprint match the one given by the admins? [y/N] " answer
[[ "$answer" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 1; }

# User copy, for tools that need an explicit path.
user_dir="$HOME/.config/meduse"
mkdir -p "$user_dir"
cp "$crt_src" "$user_dir/meduse-root.crt"
crt="$user_dir/meduse-root.crt"

# 1. Trust the certificate system-wide (browsers, curl).
if [[ "$(uname -s)" == "Darwin" ]]; then
  sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain "$crt"
  # macOS has no system PEM bundle that includes keychain roots: build one for Python.
  bundle="$user_dir/ca-bundle.pem"
  cat /etc/ssl/cert.pem "$crt" > "$bundle"
elif [[ -d /etc/pki/ca-trust/source/anchors ]]; then
  # Fedora / RHEL
  sudo cp "$crt" /etc/pki/ca-trust/source/anchors/meduse-root.crt
  sudo update-ca-trust
  # Not /etc/pki/tls/certs/ca-bundle.crt: Fedora 44 no longer ships that legacy link.
  bundle=/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem
elif command -v update-ca-certificates > /dev/null; then
  # Debian / Ubuntu / Gentoo
  sudo mkdir -p /usr/local/share/ca-certificates
  sudo cp "$crt" /usr/local/share/ca-certificates/meduse-root.crt
  sudo update-ca-certificates
  bundle=/etc/ssl/certs/ca-certificates.crt
elif command -v trust > /dev/null; then
  # Arch and other p11-kit based systems
  sudo trust anchor --store "$crt"
  if command -v update-ca-trust > /dev/null; then sudo update-ca-trust; fi
  bundle=/etc/ssl/certs/ca-certificates.crt
else
  echo "Unsupported system: install $crt as a trusted root manually." >&2
  exit 1
fi
if [[ ! -f "$bundle" ]]; then
  echo "CA bundle not found: $bundle. The environment variables were not set." >&2
  exit 1
fi

# 2. Environment variables: Python (requests, httpx / OpenAI SDK) and Node (Qwen Code)
#    do not always use the system store.
case "$(basename "${SHELL:-bash}")" in
  zsh)  rc="$HOME/.zshrc" ;;
  bash) rc="$HOME/.bashrc" ;;
  *)    rc="$HOME/.profile" ;;
esac

begin="# >>> meduse certificate >>>"
end="# <<< meduse certificate <<<"
if [[ -f "$rc" ]] && grep -qF "$begin" "$rc"; then
  sed -i.bak "/$begin/,/$end/d" "$rc" && rm -f "$rc.bak"   # replace any previous block
fi
cat >> "$rc" << EOT
$begin
export SSL_CERT_FILE="$bundle"
export REQUESTS_CA_BUNDLE="$bundle"
export NODE_EXTRA_CA_CERTS="$crt"
$end
EOT

echo
echo "Done. Open a new terminal (or run: source $rc) and fully restart your browser."
echo "If a browser still warns (Firefox on some distributions has its own store),"
echo "import $crt in its certificate settings, under Authorities."
