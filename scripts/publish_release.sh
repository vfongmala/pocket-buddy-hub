#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-0.3.0}"
BASE_URL="${2:-https://vfongmala.github.io/pocket-buddy-hub}"

HUB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORKSPACE_DIR="$(cd "${HUB_DIR}/../.." && pwd)"
FW_BUILD_DIR="${WORKSPACE_DIR}/firmware/pocket-buddy/.pio/build/sticky"
APPS_DIST_DIR="${WORKSPACE_DIR}/apps/pocket-buddy-apps/dist"

FW_OUT="${HUB_DIR}/releases/firmware"
APPS_OUT="${HUB_DIR}/releases/apps"
mkdir -p "${FW_OUT}" "${APPS_OUT}"

if [[ ! -f "${FW_BUILD_DIR}/firmware.bin" ]]; then
  echo "Error: ${FW_BUILD_DIR}/firmware.bin not found. Run 'pio run -d firmware/pocket-buddy' first." >&2
  exit 1
fi

cp "${FW_BUILD_DIR}/firmware.bin"   "${FW_OUT}/reterminal_sticky-${VERSION}.bin"
cp "${FW_BUILD_DIR}/bootloader.bin" "${FW_OUT}/reterminal_sticky-${VERSION}-bootloader.bin"
cp "${FW_BUILD_DIR}/partitions.bin" "${FW_OUT}/reterminal_sticky-${VERSION}-partitions.bin"

for pba in "${APPS_DIST_DIR}"/*.pba; do
  [[ -f "${pba}" ]] && cp "${pba}" "${APPS_OUT}/"
done

python3 - "${HUB_DIR}" "${VERSION}" "${BASE_URL}" "${APPS_DIST_DIR}" <<'PY'
import hashlib, json, os, sys, zipfile

hub_dir, version, base_url, apps_dist = sys.argv[1:5]

def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()

fw_file = os.path.join(hub_dir, "releases", "firmware", f"reterminal_sticky-{version}.bin")
fw_json = {
    "schema_version": 1,
    "boards": {
        "reterminal_sticky": {
            "latest": version,
            "host_api": 3,
            "url": f"{base_url}/releases/firmware/reterminal_sticky-{version}.bin",
            "sha256": sha256_file(fw_file),
            "size_bytes": os.path.getsize(fw_file),
        }
    },
}
with open(os.path.join(hub_dir, "firmware.json"), "w") as f:
    json.dump(fw_json, f, indent=2)
    f.write("\n")

flash_manifest = {
    "name": "Pocket Buddy",
    "version": version,
    "new_install_prompt_erase": False,
    "builds": [
        {
            "chipFamily": "ESP32-S3",
            "parts": [
                {"path": f"releases/firmware/reterminal_sticky-{version}-bootloader.bin", "offset": 0x0},
                {"path": f"releases/firmware/reterminal_sticky-{version}-partitions.bin", "offset": 0x8000},
                {"path": f"releases/firmware/reterminal_sticky-{version}.bin", "offset": 0x10000},
            ],
        }
    ],
}
with open(os.path.join(hub_dir, "flash-manifest.json"), "w") as f:
    json.dump(flash_manifest, f, indent=2)
    f.write("\n")

apps_dir = os.path.join(hub_dir, "releases", "apps")
app_entries = []
for fn in sorted(os.listdir(apps_dir)):
    if not fn.endswith(".pba"):
        continue
    full = os.path.join(apps_dir, fn)
    with zipfile.ZipFile(full, "r") as zf:
        manifest = json.loads(zf.read("manifest.json").decode("utf-8"))
    app_entries.append({
        "id": manifest["id"],
        "name": manifest["name"],
        "version": manifest["version"],
        "author": manifest.get("author", "Pocket Buddy"),
        "min_host_api": manifest.get("min_host_api", 1),
        "requires": manifest.get("requires", []),
        "url": f"{base_url}/releases/apps/{fn}",
        "sha256": sha256_file(full),
        "size_bytes": os.path.getsize(full),
    })

with open(os.path.join(hub_dir, "apps.json"), "w") as f:
    json.dump({"schema_version": 1, "apps": app_entries}, f, indent=2)
    f.write("\n")

print(f"[ok] Published firmware v{version} + {len(app_entries)} apps into {hub_dir}")
PY
