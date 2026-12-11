"""Explicit local SDK chat: no installation, pulls, paid fallbacks or tunnel changes."""
import argparse
import sys

LOCAL_HOST = 'http://127.0.0.1:11434'


def installed_names(catalog):
    models = catalog.get('models', []) if isinstance(catalog, dict) else getattr(catalog, 'models', [])
    names = []
    for entry in models or []:
        name = entry.get('model') or entry.get('name') if isinstance(entry, dict) else getattr(entry, 'model', None)
        if isinstance(name, str) and name:
            names.append(name)
    return names


def ask(client, model, prompt):
    if not isinstance(model, str) or not model or len(model) > 256:
        raise ValueError('Choose an exact installed model name.')
    if not isinstance(prompt, str) or not prompt.strip() or len(prompt) > 2000:
        raise ValueError('Use a nonempty prompt of at most 2000 characters.')
    if model not in installed_names(client.list()):
        raise ValueError('That exact model is not installed. Run with --list; no model was downloaded or substituted.')
    response = client.chat(model=model, messages=[{'role': 'user', 'content': prompt}],
                           stream=False, options={'num_ctx': 1024, 'num_predict': 128})
    used = response.get('model') if isinstance(response, dict) else getattr(response, 'model', None)
    message = response.get('message', {}) if isinstance(response, dict) else getattr(response, 'message', None)
    content = message.get('content') if isinstance(message, dict) else getattr(message, 'content', None)
    if used != model or not isinstance(content, str) or not content.strip():
        raise ValueError('No answer verified from the exact requested model; no fallback was used.')
    return used, content


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--list', action='store_true', help='List local installed names without inference')
    parser.add_argument('--model', help='Exact name from --list; no default or automatic substitution')
    parser.add_argument('--prompt', default='Why is the sky blue?')
    args = parser.parse_args()
    if not args.list and not args.model:
        parser.error('Use --list first or provide --model with its exact installed name.')
    try:
        from ollama import Client
    except ImportError:
        print('The optional Ollama Python SDK is not installed. If you approve installing it, run: py -3 -m pip install ollama', file=sys.stderr)
        return 1
    # Explicit host prevents OLLAMA_HOST from silently selecting a remote/billed service.
    client = Client(host=LOCAL_HOST, timeout=60, follow_redirects=False, trust_env=False)
    try:
        if args.list:
            for name in installed_names(client.list()):
                print(name)
        else:
            used, content = ask(client, args.model, args.prompt)
            print('Answered by ' + used + ' on local Ollama (no provider API fallback).')
            print(content)
        return 0
    except ValueError as error:
        print(str(error), file=sys.stderr)
    except Exception:
        print('Local Ollama did not complete the request. Check Ollama availability and model memory locally; no fallback, pull or repair was attempted.', file=sys.stderr)
    return 1


if __name__ == '__main__':
    sys.exit(main())