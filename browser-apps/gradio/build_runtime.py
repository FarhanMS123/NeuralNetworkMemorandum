"""Assemble the frozen Gradio-Lite distribution for static hosting."""
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path, PurePosixPath
from shutil import copyfileobj
import sys
import tarfile
from urllib.request import urlopen

NPM_BUNDLE = "https://registry.npmjs.org/@gradio/lite/-/lite-5.45.0.tgz"
# The maintainers' worker pins Hugging Face Hub for this Gradio-Lite release.
# https://github.com/gradio-app/gradio/issues/12262
PATCHED_WORKER = (
    "https://gradio-lite-previews.s3.amazonaws.com/PINNED_HF_HUB/dist/"
    "assets/webworker-BsZ7XNFH.js"
)
PYODIDE = "https://fastly.jsdelivr.net/pyodide/v0.27.3/full/"
WHEELS = (
    (
        "anyio-4.10.0-py3-none-any.whl",
        "https://files.pythonhosted.org/packages/6f/12/e5e0282d673bb9746bacfb6e2dba8719989d3660cdb2ea79aee9a9651afb/anyio-4.10.0-py3-none-any.whl",
        "60e474ac86736bbfd6f210f7a61218939c318f43f9972497381f1c5e930ed3d1",
    ),
    (
        "starlette-0.47.3-py3-none-any.whl",
        "https://files.pythonhosted.org/packages/ce/fd/901cfa59aaa5b30a99e16876f11abe38b59a1a2c51ffb3d7142bb6089069/starlette-0.47.3-py3-none-any.whl",
        "89c0778ca62a76b826101e7c709e70680a1699ca7da6b44d38eb0a7e61fe4b51",
    ),
    (
        "fastapi-0.116.1-py3-none-any.whl",
        "https://files.pythonhosted.org/packages/e5/47/d63c60f59a59467fda0f93f46335c9d18526d7071f025cb5b89d5353ea42/fastapi-0.116.1-py3-none-any.whl",
        "c46ac7c312df840f0c9e220f7964bada936781bc4e2e6eb71f1c4d7553786565",
    ),
    (
        "huggingface_hub-0.35.0-py3-none-any.whl",
        "https://files.pythonhosted.org/packages/fe/85/a18508becfa01f1e4351b5e18651b06d210dbd96debccd48a452acccb901/huggingface_hub-0.35.0-py3-none-any.whl",
        "f2e2f693bca9a26530b1c0b9bcd4c1495644dad698e6a0060f90e22e772c31e9",
    ),
)


def download(url, digest):
    with urlopen(url, timeout=60) as response:
        body = response.read()
    if sha256(body).hexdigest() != digest:
        raise ValueError(f"The pinned Gradio asset changed: {url}")
    return body


def copy_distribution(bundle, output):
    distribution = PurePosixPath("package/dist")
    with tarfile.open(fileobj=BytesIO(bundle), mode="r:gz") as archive:
        for member in archive:
            source = PurePosixPath(member.name)
            if not member.isfile() or source.suffix == ".map":
                continue
            if source == PurePosixPath("package/LICENSE"):
                relative = PurePosixPath("LICENSE")
            elif source.is_relative_to(distribution):
                relative = source.relative_to(distribution)
            else:
                continue
            if ".." in relative.parts:
                raise ValueError(f"Invalid Gradio asset path: {member.name}")
            destination = output.joinpath(*relative.parts)
            destination.parent.mkdir(parents=True, exist_ok=True)
            with archive.extractfile(member) as entry, destination.open("wb") as target:
                copyfileobj(entry, target)


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"Expected exactly one occurrence of {old!r} in the Gradio worker")
    return text.replace(old, new, 1)


def build(output):
    bundle = download(
        NPM_BUNDLE, "9da226f9ecb38b288b439ea8de0c2cb05c0341f04219a00d912a04757c566907"
    )
    worker = download(
        PATCHED_WORKER, "daab0a8329c575a6e757728a82bc9fc570ea4db9b11595713358437df6cb149b"
    ).decode("utf-8")
    worker = replace_once(
        worker,
        'importScripts("https://cdn.jsdelivr.net/pyodide/v0.27.3/full/pyodide.js");',
        f'importScripts("{PYODIDE}pyodide.js");',
    )
    worker = replace_once(
        worker,
        "loadPyodide({stdout:o,stderr:i})",
        f'loadPyodide({{indexURL:"{PYODIDE}",stdout:o,stderr:i}})',
    )
    # Install compatible wheels in dependency order. Separate transactions let
    # this Micropip release satisfy Gradio's later range requirements locally.
    filenames = json.dumps([filename for filename, _, _ in WHEELS])
    worker = replace_once(
        worker,
        "const n=[e.gradioWheelUrl,e.gradioClientWheelUrl]",
        f"for(const wheel of {filenames})"
        "await a.install(new URL(wheel,e.gradioWheelUrl).href);"
        "const n=[e.gradioWheelUrl,e.gradioClientWheelUrl]",
    )
    copy_distribution(bundle, output)
    for filename, url, digest in WHEELS:
        (output / "assets" / filename).write_bytes(download(url, digest))
    # Keep the npm frontend and component chunks together on the site's origin.
    worker_path = output / "assets/webworker-S4bilnnk.js"
    if not worker_path.is_file():
        raise FileNotFoundError(worker_path)
    worker_path.write_text(worker, encoding="utf-8")


if __name__ == "__main__":
    build(Path(sys.argv[1]))
