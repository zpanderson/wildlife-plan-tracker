"""Read one of TPWD's files from a folder, refusing it unless its SHA-256 is
the one in `sources.py` (S06-17 AC1)."""

import hashlib
import os


class HashMismatch(Exception):
    pass


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def read(folder, source):
    path = os.path.join(folder, source['name'])
    with open(path, 'rb') as f:
        data = f.read()
    digest = sha256(data)
    if digest != source['sha256']:
        raise HashMismatch(
            '%s: SHA-256 %s, expected %s (%s). Refused.'
            % (path, digest, source['sha256'], source['url']))
    return data
