#!/usr/bin/env -S bash -euo pipefail
# -------------------------------------------------------------------------------------------------------------------- #
# OPENSSL CA CERTIFICATE GENERATOR
# -------------------------------------------------------------------------------------------------------------------- #
# @package    Bash
# @author     Kai Kimera <mail@kai.kim>
# @license    MIT
# @version    0.1.0
# @link       https://libsys.ru/ru/2026/10/bc2ffc50-8d26-5150-bc98-951a81b17bbb/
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
SAN="${2:?}"
DAYS="${3:?}"
EXT="${4:?}"

# CA names.
CA_R='ca.0'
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

function _key() {
  local dir; dir="${SRC_DIR}/${CA_I}/key/${CN}"
  _title "--- [SSL] GENERATING A KEY FILE: '${CN}'"
  [[ ! -d "${dir}" ]] && mkdir "${dir}"
  openssl ecparam -genkey -name 'secp384r1' | openssl ec -out "${dir}/${CN}.key" \
    && { [[ -f "${dir}/${CN}.key" ]] && chmod 400 "${dir}/${CN}.key"; } \
    && _success
}

function _csr() {
  local dir_key; dir_key="${SRC_DIR}/${CA_I}/key/${CN}"
  local dir_csr; dir_csr="${SRC_DIR}/${CA_I}/csr/${CN}"
  _title "--- [SSL] GENERATING A CSR FILE: '${CN}'"
  [[ ! -d "${dir_csr}" ]] && mkdir "${dir_csr}"
  openssl req -config "${SRC_DIR}/${CA_I}.ini" -new -addext "subjectAltName = ${SAN}" \
    -key "${dir_key}/${CN}.key" -out "${dir_csr}/${CN}.csr" \
    && _success
}

function _crt() {
  local dir_crt="${SRC_DIR}/${CA_I}/crt/${CN}"
  local dir_csr; dir_csr="${SRC_DIR}/${CA_I}/csr/${CN}"
  _title "--- [SSL] GENERATING A CRT FILE: '${CN}'"
  [[ ! -d "${dir_crt}" ]] && mkdir "${dir_crt}"
  openssl ca -config "${SRC_DIR}/${CA_I}.ini" -days "${DAYS}" -extensions "${EXT}" -notext \
    -in "${dir_csr}/${CN}.csr" -out "${dir_crt}/${CN}.crt" \
    && { [[ -f "${dir_crt}/${CN}.crt" ]] && chmod 444 "${dir_crt}/${CN}.crt"; } \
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
  _title "--- [SSL-CA] GENERATING A CHAIN FILE: '${CN}'"
  cat "${dir}/${CN}/${CN}.crt" "${dir}/${CA_I}.chain.crt" \
    > "${dir}/${CN}/${CN}.chain.crt" \
    && { [[ -f "${dir}/${CN}/${CN}.chain.crt" ]] && chmod 444 "${dir}/${CN}/${CN}.chain.crt"; } \
    && _success
}

function _info() {
  local dir; dir="${SRC_DIR}/${CA_I}/crt/${CN}"
  _title "--- [SSL] GENERATING A INFO FILE: '${CN}'"
  openssl x509 -noout -text -in "${dir}/${CN}.crt" \
    > "${dir}/${CN}.crt.info" \
    && _success
}

function _pkcs() {
  local dir_pfx; dir_pfx="${SRC_DIR}/${CA_I}/pfx/${CN}"
  local dir_key; dir_key="${SRC_DIR}/${CA_I}/key/${CN}"
  local dir_crt_i; dir_crt_i="${SRC_DIR}/${CA_I}/crt"
  local dir_crt_r; dir_crt_r="${SRC_DIR}/${CA_R}/crt"
  _title "--- [SSL] GENERATING A PFX FILE: '${CN}'"
  [[ ! -d "${dir_pfx}" ]] && mkdir "${dir_pfx}"
  openssl pkcs12 -export \
    -out "${dir_pfx}/${CN}.pfx" \
    -inkey "${dir_key}/${CN}.key" \
    -in "${dir_crt_i}/${CN}/${CN}.crt" \
    -certfile "${dir_crt_i}/${CA_I}.crt" \
    -certfile "${dir_crt_r}/${CA_R}.crt" \
    && { [[ -f "${dir_pfx}/${CN}.pfx" ]] && chmod 444 "${dir_pfx}/${CN}.pfx"; } \
    && _success
}

function _pkcs_compat() {
  local dir_pfx; dir_pfx="${SRC_DIR}/${CA_I}/pfx/${CN}"
  local dir_key; dir_key="${SRC_DIR}/${CA_I}/key/${CN}"
  local dir_crt_i; dir_crt_i="${SRC_DIR}/${CA_I}/crt"
  local dir_crt_r; dir_crt_r="${SRC_DIR}/${CA_R}/crt"
  _title "--- [SSL] GENERATING A PFX FILE (COMPATIBILITY): '${CN}'"
  [[ ! -d "${dir_pfx}" ]] && mkdir "${dir_pfx}"
  openssl pkcs12 -export -certpbe 'PBE-SHA1-3DES' -keypbe 'PBE-SHA1-3DES' -macalg 'sha1' \
    -out "${dir_pfx}/${CN}.compat.pfx" \
    -inkey "${dir_key}/${CN}.key" \
    -in "${dir_crt_i}/${CN}/${CN}.crt" \
    -certfile "${dir_crt_i}/${CA_I}.crt" \
    -certfile "${dir_crt_r}/${CA_R}.crt" \
    && { [[ -f "${dir_pfx}/${CN}.compat.pfx" ]] && chmod 444 "${dir_pfx}/${CN}.compat.pfx"; } \
    && _success
}

function main() {
  _key \
    && _csr \
    && _crt \
    && _verify \
    && _chain \
    && _info \
    && _pkcs \
    && _pkcs_compat
}; main "$@"
