// S03-27: the Drive sharing spike. A throwaway prototype, not the app and
// not a base for the sync code. One button per step of the story's AC5
// checks; every result or error goes to the log on screen, which can be
// copied. The log names accounts "A" and "B", shortens ids and never holds
// an address, a token or a client id (redact.dart).
import 'dart:convert';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'drive.dart';
import 'redact.dart';

/// The OAuth "Web application" client id, passed only at build time:
/// `--dart-define=WEB_CLIENT_ID=...`. google_sign_in needs it on Android as
/// `serverClientId` when there is no google-services.json.
const webClientId = String.fromEnvironment('WEB_CLIENT_ID');

void main() => runApp(
  MaterialApp(
    title: 'WPT Drive spike',
    theme: ThemeData(colorSchemeSeed: Colors.green),
    home: const SpikePage(),
  ),
);

class SpikePage extends StatefulWidget {
  const SpikePage({super.key});

  @override
  State<SpikePage> createState() => _SpikePageState();
}

class _SpikePageState extends State<SpikePage> {
  final _redact = Redactor();
  final _lines = <String>[];
  late final Drive _drive = Drive(_accessToken);
  late final Future<void> _ready;

  var _started = false;
  var _role = 'A';
  GoogleSignInAccount? _account;
  String? _token;
  var _busy = false;
  var _polling = false;
  var _stopPolling = false;

  /// Full ids by key: "folder", "folder2" and file names. Copied to the
  /// other phone through the clipboard, never written to the log.
  final _ids = <String, String>{};
  String? _pageToken;
  DateTime? _since;

  String get _other => _role == 'A' ? 'B' : 'A';

  @override
  void initState() {
    super.initState();
    _redact.secret(webClientId);
    _log(
      'Drive spike started. Scope: drive.file only. Web client id: '
      '${webClientId.isEmpty ? 'NOT SET (build with --dart-define=WEB_CLIENT_ID=...)' : 'set'}.',
    );
    _ready = GoogleSignIn.instance.initialize(
      serverClientId: webClientId.isEmpty ? null : webClientId,
    );
    _started = true;
  }

  void _log(String text) {
    final time = DateTime.now().toUtc().toIso8601String().substring(11, 19);
    final line = _redact('${time}Z $_role $text');
    if (_started && mounted) {
      setState(() => _lines.add(line));
    } else {
      _lines.add(line);
    }
  }

  /// Runs one button's work: logs its start, its end or its full error.
  Future<void> _run(String label, Future<void> Function() body) async {
    if (_busy) return;
    setState(() => _busy = true);
    _log('[$label] start');
    final watch = Stopwatch()..start();
    try {
      await body();
      _log('[$label] OK (${watch.elapsedMilliseconds} ms)');
    } catch (e) {
      _log('[$label] FAILED (${watch.elapsedMilliseconds} ms): $e');
      if (e is DriveError && e.status == 401) await _dropToken();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Runs one step inside a check; a failure is logged and the check goes on.
  Future<T?> _try<T>(String label, Future<T> Function() body) async {
    try {
      return await body();
    } catch (e) {
      _log('  $label FAILED: $e');
      return null;
    }
  }

  Future<String> _accessToken() async {
    final account = _account;
    if (account == null) throw StateError('Sign in first.');
    if (_token != null) return _token!;
    final client = account.authorizationClient;
    final auth =
        await client.authorizationForScopes(const [driveFileScope]) ??
        await client.authorizeScopes(const [driveFileScope]);
    return _token = auth.accessToken;
  }

  Future<void> _dropToken() async {
    final token = _token;
    _token = null;
    final account = _account;
    if (token != null && account != null) {
      await account.authorizationClient.clearAuthorizationToken(
        accessToken: token,
      );
      _log('  access token cleared after HTTP 401; the next call asks again');
    }
  }

  // Sign-in.

  Future<void> _signIn() => _run('sign in', () async {
    await _ready;
    final account = await GoogleSignIn.instance.authenticate(
      scopeHint: const [driveFileScope],
    );
    _redact.account(account.email, _role);
    _redact.id(account.id);
    setState(() {
      _account = account;
      _token = null;
    });
    _log('  signed in as $_role');
    final token = await _accessToken();
    _log('  Drive access granted');
    final info = await http.get(
      Uri.https('oauth2.googleapis.com', '/tokeninfo', {'access_token': token}),
    );
    _log(
      info.statusCode == 200
          ? '  token scopes: ${(jsonDecode(info.body) as Map)['scope']}'
          : '  tokeninfo HTTP ${info.statusCode}: ${info.body}',
    );
  });

  Future<void> _signOut({required bool disconnect}) =>
      _run(disconnect ? 'disconnect' : 'sign out', () async {
        await _ready;
        if (disconnect) {
          await GoogleSignIn.instance.disconnect();
        } else {
          await GoogleSignIn.instance.signOut();
        }
        setState(() {
          _account = null;
          _token = null;
        });
      });

  // Helpers.

  String get _folder =>
      _ids['folder'] ??
      (throw StateError(
        'No folder id: run check 1, or paste the ids from the other phone.',
      ));

  String _now() => DateTime.now().toUtc().toIso8601String();

  String _content(String name) =>
      jsonEncode({'name': name, 'by': _role, 'at': _now()});

  void _remember(String key, Json file) {
    final id = file['id'] as String?;
    if (id == null) return;
    _redact.id(id);
    setState(() => _ids[key] = id);
  }

  String _describe(Json f) {
    final id = f['id'] as String? ?? '';
    _redact.id(id);
    final caps = f['capabilities'] as Map? ?? const {};
    return '"${f['name']}" ${short(id)}'
        '${f['mimeType'] == folderMime ? ' (folder)' : ''}'
        ' ownedByMe=${f['ownedByMe']}'
        '${f.containsKey('shared') ? ' shared=${f['shared']}' : ''}'
        ' canEdit=${caps['canEdit']} canAddChildren=${caps['canAddChildren']}'
        ' canShare=${caps['canShare']}'
        ' created=${f['createdTime']} modified=${f['modifiedTime']}';
  }

  Future<Json> _create(String name) async {
    final file = await _drive.createFile(_folder, name, _content(name));
    _remember(name, file);
    _log('  created ${_describe(file)}');
    return file;
  }

  /// Finds [name] in the folder by listing; if listing doesn't show it,
  /// falls back to an id pasted from the other phone.
  Future<String> _find(String name) async {
    final found = await _drive.list(
      "name = '$name' and '$_folder' in parents and trashed = false",
    );
    if (found.isNotEmpty) {
      _remember(name, found.first);
      _log('  $name found by listing: ${_describe(found.first)}');
      return found.first['id'] as String;
    }
    _log('  $name NOT found by listing the folder');
    final id = _ids[name];
    if (id == null) throw StateError('$name: not listed, and no pasted id');
    _log('  $name: trying the pasted id ${short(id)}');
    return id;
  }

  Future<void> _read(String name) async {
    final id = await _find(name);
    final text = await _drive.download(id);
    _log('  $name read: $text');
  }

  Future<void> _listAndReadAll() async {
    final folder = await _drive.get(_folder);
    _log('  folder: ${_describe(folder)}');
    final files = await _drive.list(
      "'$_folder' in parents and trashed = false",
    );
    _log('  ${files.length} file(s) listed in the folder');
    for (final f in files) {
      _log('  listed ${_describe(f)}');
      _remember(f['name'] as String, f);
      await _try('read ${f['name']}', () async {
        _log(
          '  ${f['name']} read: ${await _drive.download(f['id'] as String)}',
        );
      });
    }
  }

  // The checks (AC5 1 to 10).

  Future<void> _check1() => _run('1 A: create folder and a1.json', () async {
    final day = DateTime.now().toIso8601String().substring(0, 16);
    final folder = await _drive.createFolder(
      'WPT spike ${day.replaceFirst('T', ' ')}',
    );
    _remember('folder', folder);
    _log('  created ${_describe(folder)}');
    await _create('a1.json');
  });

  Future<void> _check2() => _run('2 A: share folder with B (API)', () async {
    final email = _otherAddress.text.trim();
    if (email.isEmpty) throw StateError("Type B's address first.");
    final p = await _drive.share(_folder, email);
    _redact.id(p['id'] as String? ?? '');
    _log('  permission: ${jsonEncode(p)}');
  });

  Future<void> _check2b() =>
      _run('2b A: create second folder (share it on Drive web)', () async {
        final day = DateTime.now().toIso8601String().substring(0, 16);
        final folder = await _drive.createFolder(
          'WPT spike ${day.replaceFirst('T', ' ')} web',
        );
        _remember('folder2', folder);
        _log('  created ${_describe(folder)}');
        final a1 = await _drive.createFile(
          folder['id'] as String,
          'a1.json',
          _content('a1.json in folder2'),
        );
        _log('  created in folder2 ${_describe(a1)}');
      });

  Future<void> _check3() => _run('3 B: list what is shared with me', () async {
    final items = await _drive.list(
      "sharedWithMe and mimeType = '$folderMime' and trashed = false",
    );
    final ours = items.where(
      (f) => (f['name'] as String? ?? '').startsWith('WPT spike'),
    );
    _log(
      '  ${items.length} shared folder(s) visible, '
      '${ours.length} named "WPT spike..." (others not shown)',
    );
    for (final f in ours) {
      _log('  shared ${_describe(f)}');
    }
  });

  Future<void> _check3b() => _run('3b B: open folders by pasted id', () async {
    for (final key in ['folder', 'folder2']) {
      final id = _ids[key];
      if (id == null) {
        _log('  no $key id pasted');
        continue;
      }
      await _try('get $key', () async {
        _log('  $key: ${_describe(await _drive.get(id))}');
      });
      await _try('list $key', () async {
        final files = await _drive.list("'$id' in parents and trashed = false");
        _log('  $key lists ${files.length} file(s)');
        for (final f in files) {
          _log('  listed ${_describe(f)}');
        }
      });
    }
  });

  Future<void> _check4() => _run('4 B: read a1.json', () => _read('a1.json'));

  Future<void> _check5() => _run('5 A: add a2.json', () => _create('a2.json'));

  Future<void> _check5b() => _run('5b B: read a2.json', () => _read('a2.json'));

  Future<void> _check6() => _run('6 B: create b1.json and b2.json', () async {
    await _create('b1.json');
    await _create('b2.json');
  });

  Future<void> _checkListAll() =>
      _run('6b/10d: list and read every file', _listAndReadAll);

  Future<void> _check7() => _run("7 B: replace b1.json's content", () async {
    final id = await _find('b1.json');
    final f = await _drive.updateContent(id, _content('b1.json, replaced'));
    _log('  updated ${_describe(f)}');
  });

  Future<void> _check7b() => _run('7b A: read b1.json', () => _read('b1.json'));

  Future<void> _check8() => _run('8 A: take a changes page token', () async {
    _pageToken = await _drive.startPageToken();
    _since = DateTime.now().toUtc();
    _log('  page token taken; now B runs 8b, then A runs 8c');
  });

  Future<void> _check8b() => _run('8b B: add a new file', () async {
    final t = DateTime.now().toUtc().toIso8601String();
    await _create('b-${t.substring(11, 19).replaceAll(':', '')}.json');
  });

  Future<void> _check8c() => _run('8c A: poll for the new file', () async {
    var token = _pageToken ?? (throw StateError('Run 8 first.'));
    final since = '${_since!.toIso8601String().substring(0, 19)}Z';
    final folder = _folder;
    final watch = Stopwatch()..start();
    setState(() {
      _polling = true;
      _stopPolling = false;
    });
    String? byChanges;
    String? byTime;
    var polls = 0;
    try {
      while ((byChanges == null || byTime == null) &&
          watch.elapsed < const Duration(minutes: 10) &&
          !_stopPolling) {
        polls++;
        if (byChanges == null) {
          final (changes, next) = await _drive.changes(token);
          token = next;
          _pageToken = next;
          var others = 0;
          for (final c in changes) {
            final f = c['file'] as Map?;
            final parents = f?['parents'] as List? ?? const [];
            if (f == null || !parents.contains(folder)) {
              others++;
              continue;
            }
            byChanges = f['name'] as String?;
            _log(
              '  changes feed: "${f['name']}" seen at poll $polls, '
              '${watch.elapsed.inSeconds} s after 8c started, ${_lag(f)}',
            );
          }
          if (others > 0) _log('  changes feed: $others other change(s)');
        }
        if (byTime == null) {
          final files = await _drive.list(
            "'$folder' in parents and modifiedTime > '$since' "
            'and trashed = false',
          );
          for (final f in files) {
            byTime = f['name'] as String?;
            _log(
              '  modifiedTime query: "${f['name']}" seen at poll $polls, '
              '${watch.elapsed.inSeconds} s after 8c started, ${_lag(f)}',
            );
          }
        }
        if (byChanges == null || byTime == null) {
          await Future<void>.delayed(const Duration(seconds: 5));
        }
      }
    } finally {
      if (mounted) setState(() => _polling = false);
    }
    _log(
      '  after $polls poll(s), ${watch.elapsed.inSeconds} s: '
      'changes feed ${byChanges == null ? 'saw nothing' : 'saw it'}, '
      'modifiedTime query ${byTime == null ? 'saw nothing' : 'saw it'}',
    );
  });

  String _lag(Map f) {
    final created = DateTime.tryParse(f['createdTime'] as String? ?? '');
    if (created == null) return 'createdTime unknown';
    final s = DateTime.now().toUtc().difference(created).inSeconds;
    return '$s s after its createdTime (phone clock vs Google clock)';
  }

  Future<void> _check9() => _run("9 A: remove B's access", () async {
    final email = _otherAddress.text.trim().toLowerCase();
    if (email.isEmpty) throw StateError("Type B's address first.");
    final perms = await _drive.permissions(_folder);
    for (final p in perms) {
      _redact.id(p['id'] as String? ?? '');
      _log('  permission: ${jsonEncode(p)}');
    }
    final b = perms.where(
      (p) => (p['emailAddress'] as String? ?? '').toLowerCase() == email,
    );
    if (b.isEmpty) throw StateError("No permission for B's address.");
    await _drive.deletePermission(_folder, b.first['id'] as String);
    _log("  B's permission deleted");
  });

  Future<void> _check9b() => _run('9b B: try to read after removal', () async {
    await _try('get folder', () async {
      _log('  folder: ${_describe(await _drive.get(_folder))}');
    });
    await _try('list folder', () async {
      final files = await _drive.list(
        "'$_folder' in parents and trashed = false",
      );
      _log('  folder lists ${files.length} file(s)');
    });
    await _try('read a1.json', () => _read('a1.json'));
  });

  Future<void> _check10() =>
      _run('10 A: share again and offer B ownership', () async {
        final email = _otherAddress.text.trim();
        if (email.isEmpty) throw StateError("Type B's address first.");
        final p = await _drive.share(_folder, email);
        final id = p['id'] as String;
        _redact.id(id);
        _log('  shared again: ${jsonEncode(p)}');
        final offered = await _drive.updatePermission(_folder, id, {
          'role': 'writer',
          'pendingOwner': true,
        });
        _log('  ownership offered: ${jsonEncode(offered)}');
      });

  Future<void> _check10b() => _run('10b B: accept ownership', () async {
    final me = await _drive.myPermissionId();
    _redact.id(me);
    final p = await _drive.updatePermission(_folder, me, {
      'role': 'owner',
    }, transferOwnership: true);
    _log('  accepted: ${jsonEncode(p)}');
    _log('  folder now: ${_describe(await _drive.get(_folder))}');
  });

  Future<void> _check10c() =>
      _run('10c B: add b3.json', () => _create('b3.json'));

  // The screen.

  final _otherAddress = TextEditingController();
  final _pasted = TextEditingController();

  @override
  void dispose() {
    _otherAddress.dispose();
    _pasted.dispose();
    super.dispose();
  }

  void _parseIds(String text) {
    final words = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    setState(() {
      for (final w in words) {
        final i = w.indexOf('=');
        final key = i < 0 ? 'folder' : w.substring(0, i);
        final id = i < 0 ? w : w.substring(i + 1);
        _ids[key] = id;
        _redact.id(id);
      }
    });
  }

  Widget _button(String label, Future<void> Function() onPressed) => Padding(
    padding: const EdgeInsets.only(right: 8, bottom: 8),
    child: FilledButton.tonal(
      style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      onPressed: _busy || _account == null ? null : onPressed,
      child: Text(label),
    ),
  );

  Widget _check(String title, List<Widget> buttons) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Wrap(children: buttons),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final signedIn = _account != null;
    return Scaffold(
      appBar: AppBar(title: const Text('WPT Drive spike (S03-27)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'This phone signs in as account $_role. '
            '${signedIn ? 'Signed in.' : 'Signed out.'}',
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'A', label: Text('A (owner)')),
              ButtonSegment(value: 'B', label: Text('B (second)')),
            ],
            selected: {_role},
            onSelectionChanged: signedIn || _busy
                ? null
                : (s) => setState(() => _role = s.first),
          ),
          const SizedBox(height: 8),
          Wrap(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 8),
                child: FilledButton(
                  onPressed: _busy || signedIn ? null : _signIn,
                  child: Text('Sign in as $_role'),
                ),
              ),
              _button('Sign out', () => _signOut(disconnect: false)),
              _button('Disconnect', () => _signOut(disconnect: true)),
            ],
          ),
          TextField(
            controller: _otherAddress,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: "Account $_other's Google address",
              helperText:
                  'A uses it to share (2, 9, 10). Shown as "$_other" '
                  'in the log, never as typed.',
            ),
            onChanged: (v) => _redact.account(v, _other),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _pasted,
            decoration: const InputDecoration(
              labelText: 'Ids pasted from the other phone',
              helperText:
                  'From its "Copy my ids" button, or a folder id alone.',
            ),
            onChanged: _parseIds,
          ),
          const SizedBox(height: 8),
          Text(
            'Known ids: ${_ids.isEmpty ? 'none' : _ids.entries.map((e) => '${e.key}=${short(e.value)}').join(' ')}',
          ),
          Wrap(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 8),
                child: OutlinedButton(
                  onPressed: _ids.isEmpty
                      ? null
                      : () => Clipboard.setData(
                          ClipboardData(
                            text: _ids.entries
                                .map((e) => '${e.key}=${e.value}')
                                .join(' '),
                          ),
                        ),
                  child: const Text('Copy my ids (for the other phone only)'),
                ),
              ),
            ],
          ),
          _check('1. A creates a folder and a1.json', [
            _button('1 (A) create', _check1),
          ]),
          _check('2. A shares with B (API); a second folder from Drive web', [
            _button('2 (A) share with B', _check2),
            _button('2b (A) create second folder', _check2b),
          ]),
          _check('3. B finds each shared folder', [
            _button('3 (B) list shared with me', _check3),
            _button('3b (B) open by pasted id', _check3b),
          ]),
          _check('4. B reads a1.json', [_button('4 (B) read a1', _check4)]),
          _check('5. A adds a2.json after sharing; B reads it', [
            _button('5 (A) add a2', _check5),
            _button('5b (B) read a2', _check5b),
          ]),
          _check('6. B creates b1.json and b2.json; A lists and reads both', [
            _button('6 (B) create b1, b2', _check6),
            _button('6b (A) list and read all', _checkListAll),
          ]),
          _check("7. B replaces b1.json's content; A reads it", [
            _button('7 (B) replace b1', _check7),
            _button('7b (A) read b1', _check7b),
          ]),
          _check('8. A finds B\'s new file without listing everything', [
            _button('8 (A) take page token', _check8),
            _button('8b (B) add new file', _check8b),
            _button('8c (A) poll', _check8c),
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 8),
              child: OutlinedButton(
                onPressed: _polling
                    ? () => setState(() => _stopPolling = true)
                    : null,
                child: const Text('Stop polling'),
              ),
            ),
          ]),
          _check("9. A removes B's access; B's next read fails", [
            _button('9 (A) remove B', _check9),
            _button('9b (B) try to read', _check9b),
          ]),
          _check('10. A shares again and offers ownership; B accepts', [
            _button('10 (A) share and offer', _check10),
            _button('10b (B) accept', _check10b),
            _button('10c (B) add b3', _check10c),
            _button('10d (A) list and read all', _checkListAll),
          ]),
          const Divider(height: 32),
          Row(
            children: [
              Text('Log', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: _lines.join('\n'))),
                child: const Text('Copy log'),
              ),
              TextButton(
                onPressed: _busy ? null : () => setState(_lines.clear),
                child: const Text('Clear'),
              ),
            ],
          ),
          SelectableText(
            _lines.join('\n'),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ],
      ),
    );
  }
}
