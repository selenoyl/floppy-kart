"""Pretends to be a home router, for tests/doorway_test.gd.

Usage: fake_router.py <behaviour> <log file>
Behaviours: good, permanent (refuses leases), refuses, shared (the provider
shares one address between homes). Also answers as an address server (STUN).
"""
import http.server
import re
import socket
import struct
import sys
import threading

behaviour, log_path = sys.argv[1:3]
ADDRESS = {"shared": "100.70.1.2"}.get(behaviour, "11.22.33.44")
SEEN_FROM_OUTSIDE = "203.0.113.9"
HTTP_PORT, STUN_PORT = 24855, 24856
WAN = "urn:schemas-upnp-org:service:WANIPConnection:1"
DESCRIPTION = f"""<?xml version="1.0"?>
<root xmlns="urn:schemas-upnp-org:device-1-0"><specVersion><major>1</major><minor>0</minor></specVersion>
<device><deviceType>urn:schemas-upnp-org:device:InternetGatewayDevice:1</deviceType><friendlyName>Fake</friendlyName>
<manufacturer>Test</manufacturer><modelName>Fake</modelName><UDN>uuid:1</UDN><deviceList>
<device><deviceType>urn:schemas-upnp-org:device:WANDevice:1</deviceType><UDN>uuid:2</UDN><serviceList><service>
<serviceType>urn:schemas-upnp-org:service:WANCommonInterfaceConfig:1</serviceType><serviceId>c</serviceId>
<controlURL>/common</controlURL><eventSubURL>/e</eventSubURL><SCPDURL>/s</SCPDURL></service></serviceList><deviceList>
<device><deviceType>urn:schemas-upnp-org:device:WANConnectionDevice:1</deviceType><UDN>uuid:3</UDN><serviceList><service>
<serviceType>{WAN}</serviceType><serviceId>w</serviceId>
<controlURL>/wan</controlURL><eventSubURL>/e</eventSubURL><SCPDURL>/s</SCPDURL></service></serviceList></device>
</deviceList></device></deviceList></device></root>"""


def log(text):
    with open(log_path, "a") as file:
        file.write(text + "\n")


class Router(http.server.BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def send(self, status, body):
        data = body.encode()
        self.send_response(status)
        self.send_header("Content-Type", "text/xml")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        self.send(200, DESCRIPTION)

    def do_POST(self):
        body = self.rfile.read(int(self.headers["Content-Length"])).decode()
        action = self.headers["SOAPAction"].strip('"').split("#")[1]
        value = lambda name: (re.search(f"<{name}[^>]*>([^<]*)<", body) or [None, ""])[1]
        inside = ""
        if action == "AddPortMapping":
            lease = value("NewLeaseDuration")
            if behaviour == "refuses" or (behaviour == "permanent" and lease != "0"):
                code = 725 if behaviour == "permanent" else 606
                return self.send(500, '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><s:Fault>'
                    '<faultcode>s:Client</faultcode><faultstring>UPnPError</faultstring><detail><UPnPError>'
                    f"<errorCode>{code}</errorCode></UPnPError></detail></s:Fault></s:Body></s:Envelope>")
            log(f"open {value('NewExternalPort')} {value('NewProtocol')} {lease}")
        elif action == "DeletePortMapping":
            log(f"close {value('NewExternalPort')} {value('NewProtocol')}")
        elif action == "GetExternalIPAddress":
            inside = f"<NewExternalIPAddress>{ADDRESS}</NewExternalIPAddress>"
        elif action == "GetStatusInfo":
            inside = ("<NewConnectionStatus>Connected</NewConnectionStatus>"
                "<NewLastConnectionError>ERROR_NONE</NewLastConnectionError><NewUptime>99</NewUptime>")
        self.send(200, '<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body>'
            f'<u:{action}Response xmlns:u="{WAN}">{inside}</u:{action}Response></s:Body></s:Envelope>')


def answer_searches():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    sock.bind(("", 1900))
    here = socket.gethostbyname(socket.gethostname())
    for interface in {"0.0.0.0", "127.0.0.1", here}:
        try:
            sock.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, socket.inet_aton("239.255.255.250") + socket.inet_aton(interface))
        except OSError:
            pass
    while True:
        data, sender = sock.recvfrom(2000)
        wanted = re.search(rb"\r\nST: *(\S+)", data)
        if data.startswith(b"M-SEARCH") and wanted:
            probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            probe.connect(sender)
            sock.sendto((f"HTTP/1.1 200 OK\r\nCACHE-CONTROL: max-age=120\r\nST: {wanted[1].decode()}\r\nUSN: uuid:1\r\nEXT:\r\n"
                f"SERVER: Fake\r\nLOCATION: http://{probe.getsockname()[0]}:{HTTP_PORT}/d.xml\r\n\r\n").encode(), sender)


def answer_stun():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind(("127.0.0.1", STUN_PORT))
    cookie = 0x2112A442
    while True:
        data, sender = sock.recvfrom(2000)
        address = struct.unpack("!I", socket.inet_aton(SEEN_FROM_OUTSIDE))[0] ^ cookie
        # Something else first, of an odd length, which must be skipped.
        body = struct.pack("!HH", 0x8022, 5) + b"hello\0\0\0" + struct.pack("!HHBBHI", 0x20, 8, 0, 1, 5 ^ (cookie >> 16), address)
        sock.sendto(struct.pack("!HH", 0x101, len(body)) + data[4:20] + body, sender)


threading.Thread(target=answer_searches, daemon=True).start()
threading.Thread(target=answer_stun, daemon=True).start()
server = http.server.ThreadingHTTPServer(("", HTTP_PORT), Router)
log("ready")
server.serve_forever()
