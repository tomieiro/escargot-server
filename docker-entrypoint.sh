#!/bin/sh
set -eu

cd /app
export PYTHONPATH=/app

mkdir -p /app/data

python <<'PY'
import os
from pathlib import Path

def as_bool(name: str, default: str) -> str:
	value = os.getenv(name, default).strip().lower()
	return 'True' if value in {'1', 'true', 'yes', 'on'} else 'False'

settings = f"""DB = {os.getenv('DB', 'sqlite:///data/escargot.sqlite')!r}
STATS_DB = {os.getenv('STATS_DB', 'sqlite:///data/stats.sqlite')!r}
CERT_DIR = {os.getenv('CERT_DIR', '/app/.devtls_cache/certs')!r}
CERT_ROOT = {os.getenv('CERT_ROOT', '/app/.devtls_cache/DO_NOT_TRUST_DevTLS_Escargot.crt')!r}
TARGET_HOST = {os.getenv('TARGET_HOST', '127.0.0.1')!r}
LOGIN_HOST = {os.getenv('LOGIN_HOST', os.getenv('TARGET_HOST', '127.0.0.1'))!r}
STORAGE_HOST = {os.getenv('STORAGE_HOST', os.getenv('LOGIN_HOST', os.getenv('TARGET_HOST', '127.0.0.1')))!r}
SYSBOARD_PASS = {os.getenv('SYSBOARD_PASS', 'root')!r}
SITE_LINK_PASSWORD = {os.getenv('SITE_LINK_PASSWORD', 'password')!r}

DEBUG = {as_bool('DEBUG', 'true')}
DEBUG_MSNP = {as_bool('DEBUG_MSNP', 'true')}
DEBUG_YMSG = {as_bool('DEBUG_YMSG', 'false')}
DEBUG_IRC = {as_bool('DEBUG_IRC', 'false')}
DEBUG_S2S = {as_bool('DEBUG_S2S', 'false')}
DEBUG_HTTP_REQUEST = {as_bool('DEBUG_HTTP_REQUEST', 'true')}
DEBUG_HTTP_REQUEST_FULL = {as_bool('DEBUG_HTTP_REQUEST_FULL', 'false')}
DEBUG_SYSBOARD = {as_bool('DEBUG_SYSBOARD', 'true')}

ENABLE_S2S = {as_bool('ENABLE_S2S', 'false')}
ENABLE_FRONT_MSN = {as_bool('ENABLE_FRONT_MSN', 'true')}
ENABLE_FRONT_YMSG = {as_bool('ENABLE_FRONT_YMSG', 'false')}
ENABLE_FRONT_IRC = {as_bool('ENABLE_FRONT_IRC', 'false')}
ENABLE_FRONT_IRC_SSL = {as_bool('ENABLE_FRONT_IRC_SSL', 'false')}
ENABLE_FRONT_API = {as_bool('ENABLE_FRONT_API', 'false')}
ENABLE_FRONT_BOT = {as_bool('ENABLE_FRONT_BOT', 'false')}
ENABLE_FRONT_DEVBOTS = {as_bool('ENABLE_FRONT_DEVBOTS', 'false')}

SERVICE_KEYS = []
"""

Path('settings_local.py').write_text(settings)
PY

if [ ! -f /app/data/.initialized ]; then
	python script/dbcreate.py
	if [ "${SEED_DUMMYDATA:-true}" = "true" ]; then
		python script/dummydata.py
	fi
	touch /app/data/.initialized
fi

python <<'PY'
try:
	from devtls import DevTLS
	from devtls.errors import ManualRootInstallRequired
	try:
		DevTLS('Escargot').create_ssl_context()
	except ManualRootInstallRequired as exc:
		print(exc)
except Exception as exc:
	print(exc)
PY

exec python -c "import run_all; run_all.main(devmode=True)"
