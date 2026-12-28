"""Keep the Conda Colorlover record when empack also packs it as PyPI."""
from io import BytesIO
import json
from pathlib import Path
import sys
import tarfile


def fix_colorlover(environment):
    manifest = environment / "empack_env_meta.json"
    data = json.loads(manifest.read_text(encoding="utf-8"))
    packages = data["packages"]
    duplicates = [
        item for item in packages if item["name"] == "colorlover" and item["channel"] == "PyPi"
    ]
    if not duplicates:
        return

    conda, = [
        item for item in packages if item["name"] == "colorlover" and item["channel"] != "PyPi"
    ]
    if any(item["version"] != conda["version"] for item in duplicates):
        raise ValueError("The Colorlover records have different versions")

    # Both archives contain the same Python module. The Conda archive needs
    # the corresponding conda-meta record so Mamba sees its installed origin.
    package = environment / "kernel_packages" / conda["filename"]
    temporary = package.with_suffix(".tmp")
    name = "conda-meta/" + conda["filename_stem"] + ".json"
    keys = ("name", "version", "build", "subdir", "channel", "depends")
    record = {key: conda[key] for key in keys}
    record["build_number"] = int(conda["build"].rsplit("_", 1)[1])
    record["url"] = (
        f'{conda["channel"]}/{conda["subdir"]}/{conda["filename_stem"]}.tar.bz2'
    )
    payload = json.dumps(record).encode("utf-8")

    with tarfile.open(package, "r:gz") as source, tarfile.open(temporary, "w:gz") as target:
        for member in source:
            if member.name.startswith("conda-meta/colorlover-"):
                continue
            target.addfile(member, source.extractfile(member) if member.isfile() else None)
        metadata = tarfile.TarInfo(name)
        metadata.size = len(payload)
        target.addfile(metadata, BytesIO(payload))

    temporary.replace(package)
    data["packages"] = [package for package in packages if package not in duplicates]
    manifest.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    fix_colorlover(Path(sys.argv[1]))
