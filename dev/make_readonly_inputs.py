#!/usr/bin/env python3
"""Static text objects ignore `dataSource` (silently, verified on 21.2 LTS), so a
label whose value is filled in by the form method has to be a non-enterable input.
This rewrites every `text` object that carries a `dataSource` into one."""
import json
import pathlib
import sys

FORMS = ['Menu', 'Members', 'MemberDetail', 'Settings', 'About']


def convert(node, stats):
    if isinstance(node, dict):
        if node.get('type') == 'text' and node.get('dataSource'):
            node['type'] = 'input'
            node.setdefault('dataSourceTypeHint', 'text')
            node['enterable'] = False
            node['focusable'] = False
            node['borderStyle'] = 'none'
            node['hideFocusRing'] = True
            if node.get('multiline') is True:
                node['multiline'] = 'yes'
                node.setdefault('wordwrap', 'normal')
            stats.append(node['dataSource'])
        for value in node.values():
            convert(value, stats)
    elif isinstance(node, list):
        for value in node:
            convert(value, stats)


def main():
    root = pathlib.Path(__file__).resolve().parent.parent
    total = 0
    for form in FORMS:
        path = root / 'Project' / 'Sources' / 'Forms' / form / 'form.4DForm'
        data = json.loads(path.read_text())
        stats = []
        convert(data, stats)
        path.write_text(json.dumps(data, ensure_ascii=False, indent='\t') + '\n')
        print(f'{form}: {len(stats)} binding(s) -> input')
        total += len(stats)
    print(f'total {total}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
