# Публикация LaunchServer и GamePortal через Cloudflare

Руководство по выводу **LaunchServer (порт 9274)** и **GamePortal (порт 3000)** в интернет по `HTTPS` и `WSS` через Cloudflare Tunnel или Nginx + Cloudflare.

## 1. Выбор варианта

| Параметр | Cloudflare Tunnel (`cloudflared`) | Nginx + Cloudflare (VDS) |
| :--- | :--- | :--- |
| Белый статический IP | Не требуется (работает за NAT) | Требуется |
| Проброс портов на роутере | Не требуется | Нужны порты 80 и 443 |
| Поддержка WebSockets (WSS) | Из коробки | Требуются заголовки `Upgrade` / `Connection` |

## 2. Вариант 1: Cloudflare Tunnel (`cloudflared`)

1. Подключите свой домен (`your-domain.example.com`) к Cloudflare.
2. Установите `cloudflared` ([релизы GitHub](https://github.com/cloudflare/cloudflared/releases/latest)).
3. Создайте туннель в Cloudflare Zero Trust Dashboard (или через CLI `cloudflared tunnel login` / `cloudflared tunnel create`) и настройте два маршрута:
   - `auth.your-domain.example.com` -> `http://127.0.0.1:9274`
   - `site.your-domain.example.com` -> `http://127.0.0.1:3000`

Пример `config.yml` для локального запуска через CLI:

```yaml
tunnel: YOUR_TUNNEL_UUID
credentials-file: %USERPROFILE%\.cloudflared\YOUR_TUNNEL_UUID.json

ingress:
  - hostname: auth.your-domain.example.com
    service: http://127.0.0.1:9274
    originRequest:
      noTLSVerify: true
      connectTimeout: 30s

  - hostname: site.your-domain.example.com
    service: http://127.0.0.1:3000

  - service: http_status:404
```

При использовании токена туннеля из Zero Trust Dashboard передайте его через переменную окружения `CLOUDFLARE_TUNNEL_TOKEN` и запустите `START_PERMANENT_TUNNEL.bat`.

## 3. Вариант 2: Nginx + Cloudflare на VDS

1. В Cloudflare DNS добавьте проксируемые A-записи (`Proxied`) для `auth` и `site` на IP вашего VDS.
2. В разделе **Network** убедитесь, что включены **WebSockets**, а в **SSL/TLS** выбран режим **Full (Strict)**.
3. Настройте Nginx (`/etc/nginx/sites-available/gravit`):

```nginx
server {
    listen 80;
    server_name site.your-domain.example.com;

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}

server {
    listen 80;
    server_name auth.your-domain.example.com;

    location /api {
        proxy_pass http://127.0.0.1:9274/api;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "Upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_read_timeout 86400s;
        proxy_send_timeout 86400s;
    }

    location / {
        proxy_pass http://127.0.0.1:9274;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

4. Выпустите сертификат Let's Encrypt через Certbot:
   ```bash
   sudo certbot --nginx -d site.your-domain.example.com -d auth.your-domain.example.com
   ```

## 4. Обновление `LaunchServer.json` и пересборка

Убедитесь, что в `launchserver/LaunchServer.json` указаны `https://` и `wss://`:

```json
{
  "auth": {
    "std": {
      "textureProvider": {
        "skinURL": "https://site.your-domain.example.com/skins/%username%.png",
        "cloakURL": "https://site.your-domain.example.com/cloaks/%username%.png",
        "type": "request"
      }
    }
  },
  "netty": {
    "downloadURL": "https://auth.your-domain.example.com/%dirname%/",
    "address": "wss://auth.your-domain.example.com/api"
  }
}
```

После изменения адресов выполните `build` в консоли LaunchServer и пересоберите `.exe`, чтобы новые URL попали внутрь клиента.

## 5. Типовые ошибки

| Симптом | Причина | Решение |
| :--- | :--- | :--- |
| HTTP 520 / 521 | LaunchServer или GamePortal не запущен на портах `9274` / `3000` | Проверить локальные процессы |
| HTTP 522 | Блокировка фаерволом или остановлен `cloudflared` | Проверить службу туннеля и правила firewall |
| `Connection Refused` в лаунчере | В `LaunchServer.json` указан `ws://` вместо `wss://` | Использовать `wss://` и пересобрать лаунчер |
| Скины не грузятся | В `textureProvider` указан `http://` | Перевести URL скинов и плащей на `https://` |
