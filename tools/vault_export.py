import sys

import vault_common
import vault_items
import vault_world


def main():
    only = set(sys.argv[1:])
    if not only or "world" in only:
        vault_world.export()
    if not only or "items" in only:
        vault_items.export()
    vault_common.save_state()
    for old, new in vault_common.moved_notes:
        print("moved note: %s -> %s" % (old, new))
    for rel, key, generated, current in vault_common.owner_edits:
        print("kept owner edit: %s %s = %s (map: %s)" % (rel, key, current, generated))


if __name__ == "__main__":
    main()
