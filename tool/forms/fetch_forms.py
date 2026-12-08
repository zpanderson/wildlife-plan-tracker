"""Fetch TPWD's files for measuring the PWD-888's page (S06-17 AC1).

Usage, from the repository root, with a new empty folder outside the
repository (the files are untrusted data and are never committed, O61):

    python3 -I tool/forms/fetch_forms.py <folder>

Downloads each file of `sources.ALL` from its tpwd.texas.gov address into
<folder>, under the name in `sources.py` (never one from the server), and
checks its SHA-256. A file whose hash differs is refused: it is not kept,
and the script exits with status 1. A file already in <folder> with the
right hash is not fetched again. Uses only the standard library; the
proxy and certificate settings come from the environment (HTTPS_PROXY,
SSL_CERT_FILE). Nothing downloaded is ever run.
"""

import os
import sys
import urllib.request

sys.dont_write_bytecode = True  # nothing is written beside the scripts
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import checked_files  # noqa: E402
import sources  # noqa: E402

TPWD = 'https://tpwd.texas.gov/'
MAX_BYTES = 5 * 1000 * 1000


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise urllib.error.HTTPError(
            req.full_url, code, 'redirect to %s refused' % newurl, headers, fp)


def fetch(url):
    if not url.startswith(TPWD):
        raise SystemExit('Not a TPWD address: %s' % url)
    opener = urllib.request.build_opener(_NoRedirect)
    request = urllib.request.Request(
        url, headers={'User-Agent': 'wildlife-plan-tracker-forms (python)'})
    with opener.open(request, timeout=60) as response:
        body = response.read(MAX_BYTES + 1)
    if len(body) > MAX_BYTES:
        raise SystemExit('Too large: %s' % url)
    return body


def main(argv):
    if len(argv) != 2:
        print(__doc__.strip().splitlines()[0])
        print('Usage: python3 -I tool/forms/fetch_forms.py <folder>')
        return 64
    folder = argv[1]
    os.makedirs(folder, exist_ok=True)
    refused = 0
    for source in sources.ALL:
        path = os.path.join(folder, source['name'])
        if os.path.exists(path):
            try:
                checked_files.read(folder, source)
                print('kept     %s (hash matches)' % source['name'])
                continue
            except checked_files.HashMismatch:
                os.remove(path)
        body = fetch(source['url'])
        digest = checked_files.sha256(body)
        if digest != source['sha256'] or len(body) != source['bytes']:
            refused += 1
            print('REFUSED  %s: %d bytes, SHA-256 %s; expected %d bytes, %s'
                  % (source['url'], len(body), digest, source['bytes'],
                     source['sha256']), file=sys.stderr)
            continue
        with open(path, 'wb') as out:
            out.write(body)
        print('fetched  %s (%d bytes, SHA-256 %s)'
              % (source['name'], len(body), digest))
    return 1 if refused else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
