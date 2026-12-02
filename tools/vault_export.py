import sys

import vault_items
import vault_world


def main():
    only = set(sys.argv[1:])
    if not only or "world" in only:
        vault_world.export()
    if not only or "items" in only:
        vault_items.export()


if __name__ == "__main__":
    main()
