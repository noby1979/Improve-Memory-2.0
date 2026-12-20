"""Generates Files.wxs for the Improve Memory 2.0 MSI.

Harvests the staged payload in build\\portable\\Improve Memory 2.0\\ (the exact
same tree that goes into the portable ZIP, minus PORTABLE-README.txt)
into one WiX Component per file.

Component GUIDs are stable across rebuilds: uuid5(namespace, relative path),
so a future rebuild with the same file list produces identical component
GUIDs (required for correct servicing / major upgrades).
"""
import os
import uuid
import xml.etree.ElementTree as ET

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
STAGE_ROOT = os.path.normpath(os.path.join(SCRIPT_DIR, "..", "portable", "Improve Memory 2.0"))
OUT_PATH = os.path.join(SCRIPT_DIR, "Files.wxs")
EXCLUDE_TOP_LEVEL = {"PORTABLE-README.txt"}
NAMESPACE = uuid.UUID("D51BCE1E-E50D-47F0-A6A4-8A6512CE7CE3")
WIX_NS = "http://schemas.microsoft.com/wix/2006/wi"
ET.register_namespace("", WIX_NS)


def q(tag):
    return "{%s}%s" % (WIX_NS, tag)


def main():
    if not os.path.isdir(STAGE_ROOT):
        raise SystemExit("Staging folder not found: %s (run build\\build-portable.ps1 first)" % STAGE_ROOT)

    rel_files = []
    rel_dirs = set()
    for dirpath, dirnames, filenames in os.walk(STAGE_ROOT):
        dirnames.sort()
        for fn in sorted(filenames):
            full = os.path.join(dirpath, fn)
            rel = os.path.relpath(full, STAGE_ROOT)
            if os.sep not in rel and rel in EXCLUDE_TOP_LEVEL:
                continue
            rel_files.append(rel.replace(os.sep, "\\"))
            parent = os.path.dirname(rel)
            while parent:
                rel_dirs.add(parent.replace(os.sep, "\\"))
                parent = os.path.dirname(parent)
    rel_files.sort(key=lambda s: s.lower())
    rel_dirs = sorted(rel_dirs, key=lambda s: (s.count("\\"), s.lower()))

    # Directory IDs: INSTALLDIR is root (defined in Product.wxs); subdirs get DirNNNN.
    dir_ids = {}
    for i, d in enumerate(rel_dirs, start=1):
        dir_ids[d] = "Dir%04d" % i

    wix_root = ET.Element(q("Wix"))
    fragment = ET.SubElement(wix_root, q("Fragment"))

    # --- DirectoryRefs for subdirectories (nested tree under INSTALLDIR) ---
    top_ref = ET.SubElement(fragment, q("DirectoryRef"), {"Id": "INSTALLDIR"})
    # Build a small tree: parent dir (relpath) -> Directory element
    dir_elems = {}
    for d in rel_dirs:
        parent_rel, name = os.path.split(d)
        parent_elem = top_ref if not parent_rel else dir_elems[parent_rel]
        elem = ET.SubElement(parent_elem, q("Directory"), {"Id": dir_ids[d], "Name": name})
        dir_elems[d] = elem

    def container_for(rel):
        # Components go directly inside their Directory element (or the
        # top-level DirectoryRef for root files). A DirectoryRef must
        # never be nested inside a Directory element in WiX.
        parent_rel = os.path.dirname(rel)
        if not parent_rel:
            return top_ref
        return dir_elems[parent_rel]

    group_refs = []
    for idx, rel in enumerate(rel_files, start=1):
        cmp_id = "Cmp%04d" % idx
        fil_id = "Fil%04d" % idx
        guid = str(uuid.uuid5(NAMESPACE, "ImproveMemory2\\" + rel))
        source = os.path.normpath(os.path.join("..", "portable", "Improve Memory 2.0", rel)).replace(os.sep, "\\")
        ref_elem = container_for(rel)
        comp = ET.SubElement(ref_elem, q("Component"), {"Id": cmp_id, "Guid": guid})
        ET.SubElement(comp, q("File"), {"Id": fil_id, "Name": os.path.basename(rel), "Source": source})
        group_refs.append(cmp_id)

    group = ET.SubElement(fragment, q("ComponentGroup"), {"Id": "AppFiles"})
    for cid in group_refs:
        ET.SubElement(group, q("ComponentRef"), {"Id": cid})

    tree = ET.ElementTree(wix_root)
    ET.indent(tree, space="  ")
    with open(OUT_PATH, "wb") as f:
        tree.write(f, encoding="utf-8", xml_declaration=True)
    print("Wrote %s" % OUT_PATH)
    print("Files: %d, subdirectories: %d" % (len(rel_files), len(rel_dirs)))
    for d in rel_dirs:
        print("  dir %s -> %s" % (d, dir_ids[d]))


if __name__ == "__main__":
    main()
