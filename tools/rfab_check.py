"""Read-only account checks. Do not display personal details or the key."""
import json
from pathlib import Path
from urllib.request import Request, build_opener, HTTPRedirectHandler
from urllib.error import HTTPError, URLError

class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None

def get(route):
    secret = (Path(__file__).resolve().parents[1] / '.env').read_text()
    token = next(s.split('=', 1)[1] for s in secret.splitlines() if s.startswith('RFAB_API_KEY='))
    request = Request('https://api.rfab.ai/api/' + route, headers={'X-API-Key': token})
    with build_opener(NoRedirect).open(request, timeout=15) as response:
        return json.load(response)

if __name__ == '__main__':
    for route in ['tokens/balance', 'phone-calls/verified-numbers']:
        try:
            data = get(route)
            print(route, 'OK', list(data.keys()) if isinstance(data, dict) else len(data))
            if 'numbers' in route and isinstance(data, dict):
                for name, values in data.items():
                    if isinstance(values, list):
                        print(name, len(values))
        except HTTPError as exc:
            print(route, 'HTTP', exc.code)
        except (URLError, ValueError, TimeoutError):
            print(route, 'request failed')
