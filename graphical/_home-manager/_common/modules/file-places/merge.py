"""Merge declaratively-managed bookmarks into a writable user-places.xbel.

Usage: merge-user-places-xbel <desired.xbel> <live.xbel> [metadata-prefix]

Rules:
- Entries tagged with our metadata owner:
  - href present in desired -> left untouched
  - href absent from desired -> removed (stale, we no longer declare it)
- Untagged entries (added by apps like kdenlive) are never touched.
- Desired entries missing from live are appended.
"""

import os
import sys
import xml.etree.ElementTree as ET

# ElementTree would rename unregistered prefixes to ns0/ns1 on rewrite
ET.register_namespace("bookmark", "http://www.freedesktop.org/standards/desktop-bookmarks")
ET.register_namespace("kdepriv", "http://www.kde.org/kdepriv")
ET.register_namespace("mime", "http://www.freedesktop.org/standards/shared-mime-info")


def parse(path):
  if not os.path.exists(path):
    return None
  return ET.parse(path).getroot()


def find_owner_uri(desired_root):
  for md in desired_root.iter("metadata"):
    for child in md:
      if child.tag.endswith("}managed") or child.tag == "managed":
        return md.get("owner")
  return None


def is_managed(bookmark, owner):
  for info in bookmark.findall("info"):
    for md in info.findall("metadata"):
      if md.get("owner") != owner:
        continue
      for child in md:
        tag = child.tag
        if tag == "managed" or tag.endswith("}managed"):
          return True
  return False


def main():
  desired_path, live_path = sys.argv[1], sys.argv[2]
  prefix = sys.argv[3] if len(sys.argv) > 3 else "nixcfg"

  desired = parse(desired_path)
  if desired is None:
    sys.exit(f"desired file {desired_path} not found")

  owner = find_owner_uri(desired)
  if owner is None:
    sys.exit("desired file has no managed metadata entries")

  ET.register_namespace(prefix, owner)

  desired_bookmarks = {}
  for bm in desired.findall("bookmark"):
    desired_bookmarks[bm.get("href")] = bm

  live = parse(live_path)
  if live is None:
    os.makedirs(os.path.dirname(live_path), exist_ok=True)
    ET.ElementTree(desired).write(live_path, xml_declaration=True, encoding="UTF-8")
    return

  for bm in list(live.findall("bookmark")):
    if is_managed(bm, owner) and bm.get("href") not in desired_bookmarks:
      live.remove(bm)

  live_hrefs = {bm.get("href") for bm in live.findall("bookmark")}
  for href, bm in desired_bookmarks.items():
    if href not in live_hrefs:
      live.append(bm)

  tmp = live_path + ".tmp"
  ET.ElementTree(live).write(tmp, xml_declaration=True, encoding="UTF-8")
  os.replace(tmp, live_path)


if __name__ == "__main__":
  main()
