#!/usr/bin/env -S bash -euo pipefail
# -------------------------------------------------------------------------------------------------------------------- #
# OPENSSL CA CERTIFICATE GENERATOR
# -------------------------------------------------------------------------------------------------------------------- #
# @package    Bash
# @author     Kai Kimera <mail@kai.kim>
# @license    MIT
# @version    0.1.0
# @link       https://libsys.ru/ru/2023/10/6733cb51-62a0-5ed9-b421-8f08c4e0cb18/
# -------------------------------------------------------------------------------------------------------------------- #

(( EUID == 0 )) && { echo >&2 'This script should not be run as root!'; exit 1; }

# -------------------------------------------------------------------------------------------------------------------- #
# CONFIGURATION
# -------------------------------------------------------------------------------------------------------------------- #

# Sources.
SRC_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd -P )"

# Timestamp.
TS="$( date '+%s' )"

# Parameters.
CN="${1:?}.${TS}"
CSR="${2:?}"
DAYS="${3:?}"
EXT="${4:?}"

# CA names.
CA_I='ca.1'

# Colors.
G='\033[0;32m'
Y='\033[0;33m'
NC='\033[0m'

# -------------------------------------------------------------------------------------------------------------------- #
# -----------------------------------------------------< SCRIPT >----------------------------------------------------- #
# -------------------------------------------------------------------------------------------------------------------- #

function _title() {
  echo '' && echo -e "${Y}${1}${NC}" && echo ''
}

function _success() {
  echo '' && echo -e "${G}SUCCESSFULLY COMPLETED!${NC}" >&2 && echo ''
}

function _crt() {
  local dir; dir="${SRC_DIR}/${CA_I}/crt/${CN}"
  _title "--- [SSL] GENERATING A CRT FILE: '${CN}'"
  [[ ! -d "${dir}" ]] && mkdir "${dir}"
  openssl ca -config "${SRC_DIR}/${CA_I}.ini" -days "${DAYS}" -extensions "${EXT}" -notext \
    -in "${CSR}" -out "${dir}/${CN}.crt" \
    && { [[ -f "${dir}/${CN}.crt" ]] && chmod 444 "${dir}/${CN}.crt"; } \
    && _success
}

function _verify() {
  local dir; dir="${SRC_DIR}/${CA_I}/crt"
  _title "--- [SSL] VERIFICATION: '${CN}'"
  openssl verify -CAfile "${dir}/${CA_I}.chain.crt" "${dir}/${CN}/${CN}.crt" \
    && _success
}

function _chain() {
  local dir; dir="${SRC_DIR}/${CA_I}/crt"
  _title "--- [SSL-CA] GENERATING A CHAIN FILE"
  cat "${dir}/${CN}/${CN}.crt" "${dir}/${CA_I}.chain.crt" \
    > "${dir}/${CN}/${CN}.chain.crt" \
    && chmod 444 "${dir}/${CN}/${CN}.chain.crt" \
    && _success
}

function _info() {
  local dir; dir="${SRC_DIR}/${CA_I}/crt/${CN}"
  _title "--- [SSL] GENERATING A INFO FILE: '${CN}'"
  openssl x509 -noout -text -in "${dir}/${CN}.crt" \
    > "${dir}/${CN}.crt.info" \
    && _success
}

function sign() {
  _crt \
    && _verify \
    && _chain \
    && _info
}

function main() {
  sign
}; main "$@"
