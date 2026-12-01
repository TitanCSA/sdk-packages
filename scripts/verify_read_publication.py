"""Check the approved Interceptor Keyboard Mouse READ downloads."""

from argparse import ArgumentParser
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
import json
from pathlib import Path
from time import sleep
from urllib.error import HTTPError, URLError
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

from nuget_payload import fetch, verify

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "projects/Interceptor-Keyboard-Mouse-READ"
PUBLICATION = json.loads((PROJECT / "PUBLICATION.json").read_text(encoding="utf-8"))
BINDINGS = json.loads((PROJECT / "BINDINGS.json").read_text(encoding="utf-8"))


def local_path(relative):
    path = (ROOT / relative).resolve()
    if not path.is_relative_to(ROOT):
        raise ValueError(f"Package path leaves the SDK repository: {relative}")
    return path


def verify_digest(data, expected, label):
    if sha256(data).hexdigest() != expected:
        raise ValueError(f"SHA-256 mismatch: {label}")


def download(url):
    address = urlsplit(url)
    if address.scheme != "https" or not address.hostname or address.username:
        raise ValueError(f"Expected a public HTTPS URL: {url}")
    request = Request(url, headers={"User-Agent": "TitanCSA-READ-Publication-Check"})
    for attempt in range(3):
        try:
            with urlopen(request, timeout=30) as response:
                return response.read()
        except HTTPError as error:
            if attempt == 2 or error.code not in {429, 500, 502, 503, 504}:
                raise
        except (URLError, TimeoutError):
            if attempt == 2:
                raise
        sleep(attempt + 1)


def verify_asset(asset):
    verify_digest(download(asset["url"]), asset["sha256"], asset["url"])
    return f"{asset['channel']}: {urlsplit(asset['url']).path.rsplit('/', 1)[-1]}"


def verify_nuget(row):
    payload = fetch(row)
    if payload is None:
        raise ValueError(f"NuGet version is missing: {row['name']} {row['version']}")
    verify(payload, local_path(row["artifacts"][0]["path"]))
    print(f"NuGet payload verified: {row['name']} {row['version']}")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--online", action="store_true", help="Download and verify the live assets")
    options = parser.parse_args()
    version = PUBLICATION["driver_demo"]
    if version != BINDINGS["driver_demo"]:
        raise ValueError("The bindings must match the published demo driver version")
    records = PUBLICATION["artifacts"]
    local_artifacts = [asset for asset in records if "local" in asset]
    for asset in local_artifacts:
        verify_digest(local_path(asset["local"]).read_bytes(), asset["sha256"], asset["local"])

    nuget_manifest = json.loads((ROOT / "nuget-manifest.json").read_text(encoding="utf-8"))
    nuget = [row for row in nuget_manifest if row["name"] in PUBLICATION["nuget_names"] and row["version"] == version]
    if {row["name"] for row in nuget} != set(PUBLICATION["nuget_names"]):
        raise ValueError("Expected both reviewed READ NuGet packages")
    for row in nuget:
        for artifact in row["artifacts"]:
            verify_digest(local_path(artifact["path"]).read_bytes(), artifact["sha256"], artifact["path"])
    print(f"Verified {len(local_artifacts)} channel artifacts and {len(nuget)} NuGet packages in the checkout.")
    if not options.online:
        return

    manifest = json.loads(download(PUBLICATION["portal_manifest"]))
    product = next(row for row in manifest["products"] if row["id"] == "interceptor-keyboard-mouse-read")
    demo = product["demo"]
    if demo["version"] != version or demo["tag"] != PUBLICATION["demo_tag"]:
        raise ValueError("The portal and SDK catalogue point at different demos")
    assets = records + [
        dict(asset, channel=asset["binding"]) for asset in BINDINGS["assets"]
    ] + [
        dict(asset, channel=f"Demo {role}") for role, asset in demo["assets"].items()
    ]
    mirror = PUBLICATION["configcsa_downloads"]
    for role in mirror["roles"]:
        original = demo["assets"][role]
        filename = urlsplit(original["url"]).path.rsplit("/", 1)[-1]
        assets.append({
            "channel": f"ConfigCSA {role}",
            "url": mirror["base_url"] + filename,
            "sha256": original["sha256"],
        })
    with ThreadPoolExecutor(max_workers=5) as pool:
        for message in pool.map(verify_asset, assets):
            print(message)
    for row in nuget:
        verify_nuget(row)
    for url in PUBLICATION["product_pages"]:
        html = download(url).decode("utf-8")
        if "Interceptor Keyboard Mouse READ" not in html:
            raise ValueError(f"Unexpected READ product page: {url}")
    print(f"Verified {len(assets) + len(nuget)} public assets and {len(PUBLICATION['product_pages'])} product pages.")


if __name__ == "__main__":
    main()
