#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════╗
# ║  BHEH Tools Installer                                       ║
# ║  Clones & installs bug bounty tools from                    ║
# ║  blackhatethicalhacking.com/tools/ + community repos        ║
# ╚══════════════════════════════════════════════════════════════╝

set -euo pipefail

BHEH_DIR="$(cd "$(dirname "$0")" && pwd)"
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $*"; }
warn() { echo -e "${YELLOW}[!]${NC} $*"; }
err()  { echo -e "${RED}[x]${NC} $*"; }

install_tool() {
    local name="$1" repo="$2" type="$3"
    local dest="${BHEH_DIR}/${name}"

    if [ -d "$dest" ]; then
        log "${name} already cloned, pulling latest..."
        git -C "$dest" pull --ff-only 2>/dev/null || warn "${name}: pull failed, using existing"
        return
    fi

    log "Cloning ${name}..."
    git clone --depth 1 "$repo" "$dest" 2>/dev/null || { err "Failed to clone ${name}"; return 1; }

    # Install Python deps if present
    if [ "$type" = "python" ] && [ -f "${dest}/requirements.txt" ]; then
        log "Installing ${name} Python deps..."
        pip install --user -r "${dest}/requirements.txt" 2>/dev/null || warn "${name}: pip install had issues"
    fi

    # Make bash scripts executable
    if [ "$type" = "bash" ]; then
        find "$dest" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
    fi

    log "${name} installed at ${dest}"
}

echo ""
echo "  BHEH Bug Bounty Tools Installer (v3.0 — 9 tools)"
echo "  Source: blackhatethicalhacking.com/tools/"
echo ""

# ── Recon Tools ──
install_tool "ZoomeyeSearch" \
    "https://github.com/RevoltSecurities/ZoomeyeSearch.git" \
    "python"

install_tool "ScopeHunter" \
    "https://github.com/blackhatethicalhacking/ScopeHunter.git" \
    "bash"

# ── WAF Detection & Bypass ──
install_tool "evilwaf" \
    "https://github.com/matrixleons/evilwaf.git" \
    "python"

# ── Vulnerability Scanning ──
install_tool "Nucleimonst3r" \
    "https://github.com/blackhatethicalhacking/Nucleimonst3r.git" \
    "bash"

install_tool "TerminatorZ" \
    "https://github.com/blackhatethicalhacking/TerminatorZ.git" \
    "bash"

# ── Injection / Vuln Testing ──
install_tool "FormPoison" \
    "https://github.com/csshark/FormPoison.git" \
    "python"

install_tool "SQLMutant" \
    "https://github.com/blackhatethicalhacking/SQLMutant.git" \
    "bash"

# ── Cloudflare Bypass ──
install_tool "CF-GeoBypasser-Cyberpunk-Framework" \
    "https://github.com/blackhatethicalhacking/CF-GeoBypasser-Cyberpunk-Framework.git" \
    "bash"

# ── Proxy / Traffic Masking ──
install_tool "flareprox" \
    "https://github.com/MrTurvey/flareprox.git" \
    "python"

# ── Cosmetic deps for BHEH tools ──
echo ""
log "Checking cosmetic dependencies..."
for pkg in lolcat figlet; do
    if ! command -v "$pkg" &>/dev/null; then
        log "Installing ${pkg}..."
        sudo pacman -S --noconfirm "$pkg" 2>/dev/null || warn "Failed to install ${pkg}"
    else
        log "${pkg} already installed"
    fi
done

echo ""
log "All 9 tools installed to: ${BHEH_DIR}/"
log "Run hunt.sh — these tools will be auto-detected."
echo ""
