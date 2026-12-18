"""Servidor de consulta de agregados. La credencial vive en este proceso."""
import getpass
import json
import os
import ssl
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen
import webbrowser

def tls_context():
    context = ssl.create_default_context()
    if not context.get_ca_certs() and Path('/etc/ssl/cert.pem').is_file():
        context.load_verify_locations(cafile='/etc/ssl/cert.pem')
    return context


class Handler(BaseHTTPRequestHandler):
    def reply(self, status, data, kind='application/json'):
        self.send_response(status)
        self.send_header('Content-Type',kind)
        self.send_header('Cache-Control','no-store')
        self.end_headers()
        self.wfile.write(data if isinstance(data,bytes) else json.dumps(data).encode())
    def do_GET(self):
        if self.path not in ('/','/Dashboard.html'):
            return self.reply(404,{})
        self.reply(200,Path(__file__).with_name('Dashboard.html').read_bytes(),'text/html; charset=utf-8')
    def do_POST(self):
        origin='http://127.0.0.1:'+str(self.server.server_port)
        if self.path!='/consulta' or self.headers.get('Origin')!=origin or self.headers.get('Host')!=origin[7:]:
            return self.reply(403,{})
        try:
            length=int(self.headers.get('Content-Length',0))
            if not 0<length<=64000:
                return self.reply(400,{'error':'Solicitud de tamaño inválido.'})
            data=json.loads(self.rfile.read(length))
            body={'model':os.getenv('OPENAI_MODEL','gpt-4.1-mini'),'store':False,'instructions':'Responde en español con los resultados del escenario aportado. Explica con valores, aportes y frecuencia simulada. Señala horizonte y cobertura. Distingue prioridad de atribución causal. Si faltan datos, indícalo.','input':json.dumps(data,ensure_ascii=False)}
            req=Request('https://api.openai.com/v1/responses',data=json.dumps(body).encode(),headers={'Authorization':'Bearer '+self.server.key,'Content-Type':'application/json'})
            with urlopen(req,timeout=60,context=tls_context()) as response:
                result=json.load(response)
            answer='\n'.join(c['text'] for m in result.get('output',[]) for c in m.get('content',[]) if c.get('type')=='output_text')
            self.reply(200,{'text':answer or 'El modelo no devolvió texto.'})
        except HTTPError as e:
            self.reply(502,{'error':f'OpenAI devolvió HTTP {e.code}. Revisa acceso al modelo, clave y cuota.'})
        except URLError as e:
            if isinstance(e.reason, ssl.SSLCertVerificationError):
                message = 'Falló la validación del certificado TLS. Revisa los certificados de confianza de Python o de la red.'
            else:
                message = 'No se pudo establecer conexión con api.openai.com. Revisa la red, DNS y proxy.'
            self.reply(502, {'error':message})
        except TimeoutError:
            self.reply(504, {'error':'OpenAI tardó más de 60 segundos. Reintenta la consulta.'})
        except (OSError,ValueError):
            self.reply(502,{'error':'Error al leer la consulta o contactar a OpenAI.'})

if __name__=='__main__':
    key=os.getenv('OPENAI_API_KEY') or getpass.getpass('Clave de OpenAI (entrada oculta): ').strip()
    if not key:
        raise SystemExit('Falta la clave.')
    with ThreadingHTTPServer(('127.0.0.1',0),Handler) as server:
        server.key=key
        address=f'http://127.0.0.1:{server.server_port}/'
        print(address,flush=True)
        webbrowser.open(address)
        server.serve_forever()
