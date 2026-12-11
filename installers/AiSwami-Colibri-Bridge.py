"""Ai Swami Colibri bridge: local, bounded and token-protected.

Colibri remains on loopback port 8000. The optional forwarding listener on
loopback port 8001 is the ONLY port an operator should expose through a tunnel.
No packages, network discovery, tool execution, model loading or cloud fallback.
"""
import argparse
import datetime
import hmac
import http.client
import json
import os
import pathlib
import secrets
import threading
import urllib.parse
import urllib.request
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MAX_BODY = 262_144
MAX_UPSTREAM = 1_048_576
MAX_MESSAGES = 24
MAX_CHARS = 60_000


def utc_now():
    return datetime.datetime.now(datetime.timezone.utc).isoformat()


def loopback_base(value):
    try:
        parsed = urllib.parse.urlsplit(value)
        if (parsed.scheme != 'http' or parsed.hostname not in ('127.0.0.1', 'localhost', '::1')
                or parsed.username or parsed.password or parsed.query or parsed.fragment):
            return None
        if not parsed.port or not 1 <= parsed.port <= 65535:
            return None
        path = parsed.path.rstrip('/')
        if path not in ('', '/v1'):
            return None
        return 'http://' + parsed.hostname + ':' + str(parsed.port) + '/v1'
    except (TypeError, ValueError):
        return None


def public_origin(value):
    try:
        parsed = urllib.parse.urlsplit(value)
        if (parsed.scheme != 'https' or not parsed.hostname or parsed.username or parsed.password
                or parsed.query or parsed.fragment or parsed.path not in ('', '/')):
            return None
        if parsed.hostname in ('localhost', '127.0.0.1', '::1') or '.' not in parsed.hostname:
            return None
        return 'https://' + parsed.hostname + (':' + str(parsed.port) if parsed.port else '')
    except (TypeError, ValueError):
        return None


def memory_headroom():
    """Measured OS free/total physical memory when available; not a model-fit guarantee."""
    try:
        if os.name == 'nt':
            import ctypes
            class MemoryStatus(ctypes.Structure):
                _fields_ = [('length', ctypes.c_ulong), ('memoryLoad', ctypes.c_ulong),
                            ('totalPhysical', ctypes.c_ulonglong), ('availablePhysical', ctypes.c_ulonglong),
                            ('totalPageFile', ctypes.c_ulonglong), ('availablePageFile', ctypes.c_ulonglong),
                            ('totalVirtual', ctypes.c_ulonglong), ('availableVirtual', ctypes.c_ulonglong),
                            ('availableExtendedVirtual', ctypes.c_ulonglong)]
            status = MemoryStatus()
            status.length = ctypes.sizeof(MemoryStatus)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status)):
                return {'availableMiB': status.availablePhysical // 1048576,
                        'totalMiB': status.totalPhysical // 1048576, 'advisory': True}
        elif hasattr(os, 'sysconf'):
            page = os.sysconf('SC_PAGE_SIZE')
            return {'availableMiB': os.sysconf('SC_AVPHYS_PAGES') * page // 1048576,
                    'totalMiB': os.sysconf('SC_PHYS_PAGES') * page // 1048576, 'advisory': True}
    except (AttributeError, OSError, ValueError):
        pass
    return {'availableMiB': None, 'totalMiB': None, 'advisory': True}


def headroom_header(value):
    available = value.get('availableMiB')
    total = value.get('totalMiB')
    if not isinstance(available, int) or not isinstance(total, int):
        return 'unavailable; advisory=true'
    return 'available-mib=' + str(available) + '; total-mib=' + str(total) + '; advisory=true'


def default_state_path():
    if os.name == 'nt' and os.environ.get('LOCALAPPDATA'):
        base = pathlib.Path(os.environ['LOCALAPPDATA'])
    else:
        base = pathlib.Path.home() / '.local' / 'share'
    return base / 'AiSwami' / 'Colibri' / 'connection-state.json'


class TransactionStore:
    """Atomic secret-free placeholder: no prompts, answers, headers or credentials."""
    def __init__(self, path):
        self.path = pathlib.Path(path)
        self.lock = threading.Lock()
        self.path.parent.mkdir(parents=True, exist_ok=True)
        if not self.path.exists():
            self._write({'schemaVersion': 1, 'service': 'ai-swami-colibri-bridge',
                         'connection': {'state': 'awaiting-public-forwarding', 'publicOrigin': None},
                         'transaction': None, 'headroom': memory_headroom(), 'updatedAt': utc_now()})

    def _write(self, value):
        temporary = self.path.with_name(self.path.name + '.' + secrets.token_hex(4) + '.tmp')
        temporary.write_text(json.dumps(value, indent=2), encoding='utf-8')
        os.replace(temporary, self.path)

    def begin(self, kind, model=None):
        transaction = {'id': str(uuid.uuid4()), 'kind': kind, 'model': model,
                       'state': 'pending', 'createdAt': utc_now(), 'completedAt': None,
                       'httpStatus': None, 'inferenceVerified': False}
        with self.lock:
            self._write({'schemaVersion': 1, 'service': 'ai-swami-colibri-bridge',
                         'connection': self._connection(), 'transaction': transaction,
                         'headroom': memory_headroom(), 'updatedAt': utc_now()})
        return transaction['id']

    def _connection(self):
        try:
            value = json.loads(self.path.read_text(encoding='utf-8'))
            connection = value.get('connection')
            if isinstance(connection, dict):
                return {'state': str(connection.get('state'))[:64],
                        'publicOrigin': public_origin(connection.get('publicOrigin') or '')}
        except (OSError, ValueError, TypeError):
            pass
        return {'state': 'awaiting-public-forwarding', 'publicOrigin': None}

    def complete(self, transaction_id, state, http_status=None, inference_verified=False):
        with self.lock:
            try:
                value = json.loads(self.path.read_text(encoding='utf-8'))
            except (OSError, ValueError):
                return
            transaction = value.get('transaction')
            if not isinstance(transaction, dict) or transaction.get('id') != transaction_id:
                return
            transaction.update({'state': state[:32], 'completedAt': utc_now(),
                                'httpStatus': http_status if isinstance(http_status, int) else None,
                                'inferenceVerified': inference_verified is True})
            value.update({'transaction': transaction, 'headroom': memory_headroom(), 'updatedAt': utc_now()})
            self._write(value)

    def record_public_origin(self, origin):
        clean = public_origin(origin)
        if not clean:
            raise ValueError('A root public HTTPS origin is required.')
        with self.lock:
            try:
                value = json.loads(self.path.read_text(encoding='utf-8'))
            except (OSError, ValueError):
                value = {'schemaVersion': 1, 'service': 'ai-swami-colibri-bridge', 'transaction': None}
            value['connection'] = {'state': 'public-forwarding-verified', 'publicOrigin': clean}
            value['headroom'] = memory_headroom()
            value['updatedAt'] = utc_now()
            self._write(value)


def validate_chat(value):
    if not isinstance(value, dict) or value.get('tools') is not None or value.get('tool_choice') is not None:
        raise ValueError('Tool execution is not exposed by this bridge.')
    model = value.get('model')
    messages = value.get('messages')
    if not isinstance(model, str) or not 1 <= len(model) <= 256 or not isinstance(messages, list):
        raise ValueError('An exact model and messages are required.')
    if not 1 <= len(messages) <= MAX_MESSAGES:
        raise ValueError('Message count is outside the bounded limit.')
    clean = []
    total = 0
    for message in messages:
        if not isinstance(message, dict) or message.get('role') not in ('system', 'user', 'assistant'):
            raise ValueError('Only system, user and assistant text messages are accepted.')
        content = message.get('content')
        if not isinstance(content, str):
            raise ValueError('Only text content is accepted by this bridge.')
        total += len(content)
        if total > MAX_CHARS:
            raise ValueError('Conversation is too large.')
        clean.append({'role': message['role'], 'content': content})
    max_tokens = value.get('max_tokens', 512)
    if not isinstance(max_tokens, int) or isinstance(max_tokens, bool) or not 1 <= max_tokens <= 1024:
        raise ValueError('max_tokens must be between 1 and 1024.')
    return {'model': model, 'messages': clean, 'max_tokens': max_tokens, 'stream': False}


def normalized_catalog(payload):
    rows = payload.get('data') if isinstance(payload, dict) else None
    if not isinstance(rows, list):
        raise ValueError('Colibri did not return an OpenAI-compatible model catalog.')
    models = []
    for row in rows[:128]:
        if isinstance(row, dict) and isinstance(row.get('id'), str) and 1 <= len(row['id']) <= 256:
            models.append({'id': row['id'], 'object': 'model'})
    return {'object': 'list', 'data': models}


def normalized_answer(payload, requested_model):
    if not isinstance(payload, dict) or payload.get('model') != requested_model:
        raise ValueError('The answering model did not match the requested model.')
    choices = payload.get('choices')
    choice = choices[0] if isinstance(choices, list) and choices else None
    message = choice.get('message') if isinstance(choice, dict) else None
    content = message.get('content') if isinstance(message, dict) else None
    if not isinstance(content, str) or not content.strip():
        raise ValueError('The exact model returned no text answer.')
    return {'model': requested_model,
            'choices': [{'index': 0, 'message': {'role': 'assistant', 'content': content},
                         'finish_reason': choice.get('finish_reason')}],
            'usage': payload.get('usage') if isinstance(payload.get('usage'), dict) else None}


class BridgeServer(ThreadingHTTPServer):
    daemon_threads = True
    def __init__(self, address, token, upstream_port, state_path):
        super().__init__(address, BridgeHandler)
        self.token = token
        self.upstream_port = upstream_port
        self.store = TransactionStore(state_path)


class BridgeHandler(BaseHTTPRequestHandler):
    server_version = 'AiSwami-Colibri-Bridge/1'
    sys_version = ''

    def log_message(self, _format, *_args):
        return  # Never log paths, headers, prompts or credentials.

    def _send(self, status, payload, transaction_id=None, include_headroom=False):
        data = json.dumps(payload).encode('utf-8')
        self.send_response(status)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Connection', 'close')
        self.close_connection = True  # Safe even when a rejected POST body was not consumed.
        if status in (401, 403):
            self.send_header('WWW-Authenticate', 'Bearer realm="ai-swami-colibri"')
        if transaction_id:
            self.send_header('X-AiSwami-Transaction', transaction_id)
        if include_headroom:
            self.send_header('X-AiSwami-Headroom', headroom_header(memory_headroom()))
        self.end_headers()
        self.wfile.write(data)

    def _authorized(self):
        header = self.headers.get('Authorization', '')
        if not header.startswith('Bearer '):
            return False
        return hmac.compare_digest(header[7:], self.server.token)

    def _upstream(self, path, payload=None):
        connection = http.client.HTTPConnection('127.0.0.1', self.server.upstream_port,
                                                timeout=120 if payload is not None else 8)
        try:
            body = json.dumps(payload).encode('utf-8') if payload is not None else None
            connection.request('POST' if payload is not None else 'GET', path, body=body,
                               headers={'Accept': 'application/json', 'Content-Type': 'application/json'})
            response = connection.getresponse()
            raw = response.read(MAX_UPSTREAM + 1)
            if len(raw) > MAX_UPSTREAM:
                raise ValueError('Upstream response is too large.')
            if 'application/json' not in response.headers.get('Content-Type', ''):
                raise ValueError('Upstream did not return JSON.')
            return response.status, json.loads(raw)
        finally:
            connection.close()

    def do_GET(self):
        if self.path == '/health':
            self._send(200, {'ok': True, 'service': 'ai-swami-colibri-bridge',
                             'authorization': 'required', 'upstreamPort': self.server.upstream_port,
                             'inferenceVerified': False})
            return
        if self.path != '/v1/models':
            self._send(404, {'ok': False, 'error': 'not_found'})
            return
        if not self._authorized():
            self._send(401, {'ok': False, 'error': 'authorization_required'})
            return
        transaction = self.server.store.begin('catalog')
        try:
            status, payload = self._upstream('/v1/models')
            if status != 200:
                raise ValueError('Catalog upstream returned an error.')
            self.server.store.complete(transaction, 'complete', status, False)
            self._send(200, normalized_catalog(payload), transaction, True)
        except (OSError, ValueError, json.JSONDecodeError):
            self.server.store.complete(transaction, 'failed', None, False)
            self._send(502, {'ok': False, 'error': 'colibri_catalog_unavailable'}, transaction, True)

    def do_POST(self):
        if self.path != '/v1/chat/completions':
            self._send(404, {'ok': False, 'error': 'not_found'})
            return
        if not self._authorized():
            self._send(401, {'ok': False, 'error': 'authorization_required'})
            return
        transaction = self.server.store.begin('chat')
        try:
            length = int(self.headers.get('Content-Length', '0'))
            if not 1 <= length <= MAX_BODY:
                raise ValueError('Request size is outside the bounded limit.')
            payload = validate_chat(json.loads(self.rfile.read(length)))
            transaction = self.server.store.begin('chat', payload['model'])
            status, answer = self._upstream('/v1/chat/completions', payload)
            if status != 200:
                raise ValueError('Chat upstream returned an error.')
            clean = normalized_answer(answer, payload['model'])
            self.server.store.complete(transaction, 'complete', status, True)
            self._send(200, clean, transaction, True)
        except (OSError, ValueError, json.JSONDecodeError):
            self.server.store.complete(transaction, 'failed', None, False)
            self._send(502, {'ok': False, 'error': 'colibri_answer_unavailable_or_invalid'}, transaction, True)


def read_json(url, token=None, timeout=5):
    headers = {'Accept': 'application/json'}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    class NoRedirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, *args, **kwargs):
            return None
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect())
    with opener.open(urllib.request.Request(url, headers=headers), timeout=timeout) as response:
        raw = response.read(MAX_UPSTREAM + 1)
        if len(raw) > MAX_UPSTREAM:
            raise ValueError('Response too large.')
        return json.loads(raw)


def check(state_path):
    result = {'colibri': {'reachable': False, 'models': []},
              'bridge': {'reachable': False}, 'inferenceVerified': False}
    try:
        catalog = normalized_catalog(read_json('http://127.0.0.1:8000/v1/models'))
        result['colibri'] = {'reachable': True, 'models': [m['id'] for m in catalog['data']]}
    except Exception:
        pass
    try:
        health = read_json('http://127.0.0.1:8001/health')
        result['bridge'] = {'reachable': health.get('ok') is True and health.get('service') == 'ai-swami-colibri-bridge',
                            'authorization': health.get('authorization')}
    except Exception:
        pass
    result['stateFile'] = str(state_path)
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('action', choices=('check', 'serve', 'record-public'), nargs='?', default='check')
    parser.add_argument('--listen-port', type=int, default=8001)
    parser.add_argument('--state-file', type=pathlib.Path, default=default_state_path())
    parser.add_argument('--public-url', default='')
    args = parser.parse_args()
    if args.action == 'check':
        print(json.dumps(check(args.state_file), indent=2))
        return
    if args.action == 'record-public':
        store = TransactionStore(args.state_file)
        store.record_public_origin(args.public_url)
        print(json.dumps({'recorded': True, 'publicOrigin': public_origin(args.public_url)}))
        return
    token = os.environ.get('COLIBRI_BRIDGE_TOKEN', '')
    if len(token) < 32:
        raise SystemExit('Set COLIBRI_BRIDGE_TOKEN in this local process to a private random value of at least 32 characters. It is never printed.')
    if not 1 <= args.listen_port <= 65535:
        raise SystemExit('Invalid loopback listener port.')
    server = BridgeServer(('127.0.0.1', args.listen_port), token, 8000, args.state_file)
    print('Ai Swami Colibri protected bridge listening on loopback port ' + str(args.listen_port) + '.', flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == '__main__':
    main()
