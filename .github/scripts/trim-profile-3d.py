#!/usr/bin/env python3
"""Remove the supplementary stats from the generated 3D contribution SVG."""

import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def main() -> None:
    path = Path(sys.argv[1])
    tree = ET.parse(path)
    root = tree.getroot()
    if not root.tag.endswith("svg"):
        raise ValueError(f"Expected an SVG root in {path}")

    groups = [child for child in root if child.tag.endswith("}g") or child.tag == "g"]
    if not groups:
        raise ValueError(f"No contribution calendar group found in {path}")

    # v0.9.3 emits the calendar first, followed by radar, language, and stats groups.
    for group in groups[1:]:
        root.remove(group)

    tree.write(path, encoding="utf-8", xml_declaration=False)


if __name__ == "__main__":
    main()
