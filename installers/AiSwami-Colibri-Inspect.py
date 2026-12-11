"""Bounded, local-only discovery; never installs, starts, stops or exposes services."""
import argparse
import json
import pathlib
import queue
import subprocess
import sys
import threading
import time
import urllib.parse
import urllib.request

def local_url(value):
    try:
        u = urllib.parse.urlsplit(value)
        if u.scheme != 'http' or u.hostname not in ('127.0.0.1', 'localhost', '::1'):
            return None
        if u.username or u.password or u.query or u.fragment:
            return None
        if not u.port or not 1 <= u.port <= 65535:
            return None
        return value
    except (ValueError, TypeError):
        return None

def public_origin(value):
    try:
        u = urllib.parse.urlsplit(value)
        if u.scheme != 'https' or u.username or u.password or not u.hostname:
            return None
        return 'https://' + u.hostname + (':' + str(u.port) if u.port else '')
    except (ValueError, TypeError):
        return None

def read_local(url, payload=None, timeout=4):
    if not local_url(url):
        return {'ok': False, 'error': 'not_an_approved_loopback_address'}
    try:
        # Do not forward localhost requests through environment proxies or follow redirects.
        class NoRedirect(urllib.request.HTTPRedirectHandler):
            def redirect_request(self, *args, **kwargs):
                return None
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect())
        request = urllib.request.Request(url, data=json.dumps(payload).encode() if payload is not None else None,
                                         headers={'Content-Type': 'application/json'} if payload is not None else {})
        with opener.open(request, timeout=timeout) as r:
            data = r.read(1048577)
            if len(data) > 1048576:
                return {'ok': False, 'error': 'response_too_large'}
            return {'ok': True, 'data': json.loads(data)}
    except Exception:
        return {'ok': False, 'error': 'unavailable_or_denied'}

def colibri_reference(report):
    server = report.get('server') or {}
    urls = server.get('urls') or {}
    setup = report.get('setup') or {}
    # Never emit setup.env, config paths, logs, tokens or raw third-party output.
    return {'configured': report.get('configured') is True,
            'state': server.get('state') if server.get('state') in ('ready', 'loading', 'stopped') else 'unverified',
            'model': str(server.get('model_id') or '')[:256],
            'backend': setup.get('backend') if setup.get('backend') in ('cpu', 'cuda', 'vulkan', 'auto') else 'unknown',
            'openaiBaseUrl': local_url(urls.get('openai_base_url')),
            'mcp': {'transport': 'stdio', 'command': 'py -3 <installed-colibri>/c/coli mcp'},
            'inferenceVerified': False}

def find_launcher(root):
    """Support both the source checkout and the flat Windows release archive."""
    base = pathlib.Path(root).resolve()
    for relative in ('c/coli', 'coli'):
        candidate = base / relative
        if candidate.is_file() and candidate.resolve().is_relative_to(base):
            return candidate
    return None

def check_answer(base, model):
    """Explicit opt-in, exact model, loopback only; never substitutes or calls cloud."""
    if not local_url(base) or not isinstance(model, str) or not model or len(model) > 256:
        return {'inferenceVerified': False, 'error': 'local_address_and_exact_model_required'}
    response = read_local(base.rstrip('/') + '/chat/completions', {
        'model': model, 'messages': [{'role': 'user', 'content': 'What is 2 plus 2? Answer with just the number.'}],
        'max_tokens': 16, 'stream': False}, timeout=30)
    try:
        data = response.get('data', {})
        text = data['choices'][0]['message']['content']
        used = data.get('model')
        valid = response.get('ok') is True and isinstance(text, str) and bool(text.strip()) and used == model
        return {'inferenceVerified': valid, 'usedModel': used if used == model else None,
                'arithmeticPassed': valid and text.strip() == '4',
                'error': None if valid else 'no_verified_exact_model_answer'}
    except (KeyError, IndexError, TypeError, AttributeError):
        return {'inferenceVerified': False, 'error': 'no_verified_exact_model_answer'}

def check_mcp(launcher):
    """Only initialize and tools/list. No tools/call, installation or model startup."""
    child = None
    try:
        child = subprocess.Popen([sys.executable, str(launcher), 'mcp'], stdin=subprocess.PIPE,
                                 stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
        incoming = queue.Queue(maxsize=32)
        def reader():
            for _ in range(32):
                line = child.stdout.readline(65537)
                if not line or len(line) > 65536:
                    return
                incoming.put_nowait(line)
        threading.Thread(target=reader, daemon=True).start()
        def send(message):
            child.stdin.write(json.dumps(message) + '\n')
            child.stdin.flush()
        def receive(request_id):
            deadline = time.monotonic() + 10
            while time.monotonic() < deadline:
                message = json.loads(incoming.get(timeout=max(0.01, deadline - time.monotonic())))
                if message.get('id') == request_id:
                    if message.get('error') or not isinstance(message.get('result'), dict):
                        raise ValueError('protocol_error')
                    return message['result']
            raise TimeoutError()
        send({'jsonrpc': '2.0', 'id': 1, 'method': 'initialize', 'params': {
            'protocolVersion': '2025-06-18', 'capabilities': {},
            'clientInfo': {'name': 'AiSwami-local-inspector', 'version': '1'}}})
        initialized = receive(1)
        if initialized.get('protocolVersion') not in ('2025-06-18', '2025-03-26', '2024-11-05'):
            raise ValueError('unsupported_protocol')
        send({'jsonrpc': '2.0', 'method': 'notifications/initialized'})
        send({'jsonrpc': '2.0', 'id': 2, 'method': 'tools/list', 'params': {}})
        tools = receive(2).get('tools')
        if not isinstance(tools, list):
            raise ValueError('missing_tools')
        names = [t['name'] for t in tools[:128] if isinstance(t, dict) and isinstance(t.get('name'), str)]
        return {'handshakeVerified': True, 'toolNames': names,
                'toolsExecuted': False, 'cloudBridgeVerified': False}
    except Exception:
        return {'handshakeVerified': False, 'error': 'local_mcp_unavailable_or_invalid',
                'toolsExecuted': False, 'cloudBridgeVerified': False}
    finally:
        # Close only the inspection child we created, never an existing service/engine.
        if child is not None:
            if child.stdin:
                child.stdin.close()
            try:
                child.wait(timeout=2)
            except subprocess.TimeoutExpired:
                child.terminate()
                try:
                    child.wait(timeout=2)
                except subprocess.TimeoutExpired:
                    child.kill()
                    child.wait(timeout=2)
            if child.stdout:
                child.stdout.close()

def inspect(root=None, test_answer=False, test_mcp=False):
    version = read_local('http://127.0.0.1:11434/api/version')
    tags = read_local('http://127.0.0.1:11434/api/tags')
    models = tags.get('data', {}).get('models', []) if tags.get('ok') else []
    tunnel = read_local('http://127.0.0.1:4040/api/tunnels')
    tunnels = tunnel.get('data', {}).get('tunnels', []) if tunnel.get('ok') else []
    result = {'ollama': {'version': version.get('data', {}).get('version'),
                        'models': [m['name'] for m in models[:128] if isinstance(m.get('name'), str)],
                        'inferenceVerified': False},
              'ngrok': [{'publicOrigin': public_origin(t.get('public_url')),
                         'target': local_url(t.get('config', {}).get('addr'))} for t in tunnels[:16]],
              'colibri': {'state': 'installation_path_required'},
              'boundary': 'Local reference only. No internet/LAN scanning, installs, starts, credentials or model substitution.'}
    if root:
        launcher = find_launcher(root)
        if launcher is None:
            result['colibri'] = {'state': 'launcher_not_found'}
        else:
            try:
                r = subprocess.run([sys.executable, str(launcher), 'status', '--json'],
                                   capture_output=True, text=True, timeout=15)
                if r.returncode != 0 or len(r.stdout) > 1048576:
                    raise ValueError('status_failed_or_too_large')
                result['colibri'] = colibri_reference(json.loads(r.stdout))
                base = result['colibri'].get('openaiBaseUrl')
                if base:
                    live = read_local(base.rstrip('/') + '/models')
                    result['colibri']['catalogReachable'] = live.get('ok', False)
                    result['colibri']['modelIds'] = [str(m.get('id', ''))[:256] for m in live.get('data', {}).get('data', [])[:128]] if live.get('ok') else []
                if test_answer:
                    result['colibri']['answerCheck'] = check_answer(base, result['colibri']['model'])
                if test_mcp:
                    result['colibri']['mcpCheck'] = check_mcp(launcher)
            except Exception:
                result['colibri'] = {'state': 'status_failed_or_timed_out'}
    return result

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--colibri-root', help='Your existing trusted Colibri checkout; read-only status only')
    parser.add_argument('--test-answer', action='store_true', help='Opt in to one local Colibri inference (may load model into memory)')
    parser.add_argument('--check-mcp', action='store_true', help='Opt in to a temporary local MCP initialize/tools-list process; no tool execution')
    args = parser.parse_args()
    if (args.test_answer or args.check_mcp) and not args.colibri_root:
        parser.error('An explicitly selected trusted --colibri-root is required for optional checks.')
    print(json.dumps(inspect(args.colibri_root, args.test_answer, args.check_mcp), indent=2))