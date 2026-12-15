"""Ejecutar exclusivamente fixtures sintéticos previamente persistidos."""
import json
import platform
import sys
from pathlib import Path
import models


def main():
    folder = Path(__file__).resolve().parent.parent
    fixtures = json.loads((folder / 'fixtures.json').read_text())
    mode = sys.argv[1]
    assert mode in ('red', 'green')
    fn = getattr(models, fixtures['model'])
    results = []
    for row in fixtures['cases']:
        observed = fn(row['input'], mode == 'red')
        results.append({'id': row['id'], 'family': row['family'],
                        'expected': row['expected'], 'observed': observed,
                        'pass': observed == row['expected']})
    output = {'python': platform.python_version(), 'mode': mode,
              'model': fixtures['model'], 'results': results,
              'passed': sum(row['pass'] for row in results), 'total': len(results)}
    print(json.dumps(output, ensure_ascii=False, indent=2, sort_keys=True))
    return 0 if output['passed'] == output['total'] else 1


if __name__ == '__main__':
    sys.exit(main())
