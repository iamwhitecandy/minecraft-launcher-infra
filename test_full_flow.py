import base64
import json
import os
import socket


def test_full_flow():
    host = os.getenv("LAUNCHSERVER_HOST", "127.0.0.1")
    port = int(os.getenv("LAUNCHSERVER_PORT", "9274"))
    login = os.getenv("TEST_LOGIN", "test_user")
    password = os.getenv("TEST_PASSWORD", "CHANGE_ME_TEST_PASSWORD")

    print(f"[*] Connecting to LaunchServer WebSocket API ({host}:{port})...")
    s = socket.create_connection((host, port), timeout=5)

    key = base64.b64encode(b"0123456789abcdef").decode()
    handshake = (
        f"GET /api HTTP/1.1\r\n"
        f"Host: {host}:{port}\r\n"
        f"Upgrade: websocket\r\n"
        f"Connection: Upgrade\r\n"
        f"Sec-WebSocket-Key: {key}\r\n"
        f"Sec-WebSocket-Version: 13\r\n\r\n"
    )
    s.sendall(handshake.encode())
    resp = s.recv(4096)
    if b"101 Switching Protocols" not in resp:
        print(f"[-] Handshake failed: {resp[:100]}")
        s.close()
        return False
    print("[OK] WebSocket handshake successful")

    def send_ws_json(obj):
        msg_bytes = json.dumps(obj).encode("utf-8")
        length = len(msg_bytes)
        frame = bytearray([0x81])
        if length < 126:
            frame.append(0x80 | length)
        else:
            frame.append(0x80 | 126)
            frame.extend(length.to_bytes(2, "big"))
        mask = bytearray([0x12, 0x34, 0x56, 0x78])
        frame.extend(mask)
        frame.extend(b ^ mask[i % 4] for i, b in enumerate(msg_bytes))
        s.sendall(frame)

        resp_frame = s.recv(65536)
        if len(resp_frame) > 2:
            payload_len = resp_frame[1] & 0x7F
            idx = 2
            if payload_len == 126:
                idx = 4
            elif payload_len == 127:
                idx = 10
            payload = resp_frame[idx:]
            return json.loads(payload.decode("utf-8", errors="ignore"))
        return None

    print(f"[*] Testing Auth with '{login}'...")
    auth_resp = send_ws_json({
        "type": "auth",
        "login": login,
        "password": {"type": "plain", "password": password},
        "auth_id": "std",
        "authType": "API",
    })
    print(f"[OK] Auth result: {auth_resp.get('type')} (User: {auth_resp.get('playerProfile', {}).get('username')})")

    print("[*] Fetching profiles...")
    profiles_resp = send_ws_json({"type": "profiles"})
    profiles = profiles_resp.get("profiles", [])
    print(f"[OK] Profiles received ({len(profiles)}):")
    for p in profiles:
        print(f"     -> Title: {p.get('title')}, Version: {p.get('version')}, MainClass: {p.get('mainClass')}, AssetIndex: {p.get('assetIndex')}")

    s.close()
    return True


if __name__ == "__main__":
    test_full_flow()
