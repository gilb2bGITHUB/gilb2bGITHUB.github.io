"""Read-only local connection checks. No keys, installs, tunnels or model pulls."""
import argparse
import json
import platform
import shutil
import time
import urllib.request

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None

def check(port, path, expected):
    start = time.monotonic()
    try:
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect())
        with opener.open(f'http://127.0.0.1:{port}{path}', timeout=3) as response:
            data = json.loads(response.read(65536))
        ok = isinstance(data, dict) and expected(data)
        return {'port': port, 'path': path, 'ok': bool(ok), 'ms': round((time.monotonic()-start)*1000)}
    except Exception:
        return {'port': port, 'path': path, 'ok': False, 'ms': round((time.monotonic()-start)*1000)}

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--local', action='store_true', help='Check only fixed loopback services')
    args = parser.parse_args()
    report = {'os': platform.system(), 'architecture': platform.machine(),
              'installed': {name: bool(shutil.which(name)) for name in ['ollama', 'openclaw', 'docker', 'dotnet', 'node', 'python3', 'cloudflared', 'ngrok']},
              'inference': 'not-tested', 'gpuExecution': 'not-tested', 'cloudKeys': 'not-read'}
    if args.local:
        report['checks'] = [check(11434, '/api/version', lambda d: isinstance(d.get('version'), str)),
                            check(5080, '/health', lambda d: d.get('ok') is True and d.get('service') == 'ai-swami-pc-resource'),
                            check(5080, '/image-bridge', lambda d: d.get('available') is True),
                            check(7860, '/sdapi/v1/options', lambda d: 'sd_model_checkpoint' in d)]
    print(json.dumps(report, indent=2))

if __name__ == '__main__':
    main()