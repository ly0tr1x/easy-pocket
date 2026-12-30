# Easy Pocket

App de finanzas personales **100% gratis, open source (MIT) y local-first**, diseñada específicamente para la economía multimoneda de **Venezuela** (iOS y Android en Flutter).

## Por qué Easy Pocket
- **Cero paywalls, cero límites**: movimientos, cuentas, presupuestos, Cashea, exportación CSV y respaldos cifrados siempre gratis.
- **Local-first y privada**: tus datos viven cifrados con **AES-256** en tu dispositivo (`sqflite` + `flutter_secure_storage`), sin crear cuentas ni subir tus saldos a servidores propios.
- **Costo de infraestructura \$0/mes**: consume tasas públicas desde `ve.dolarapi.com` y opcionalmente un `docs/rates.json` actualizado cada 2 horas por **GitHub Actions** gratuito.

## Módulos incluidos (MVP v1)
- **Inicio**: patrimonio consolidado (VES / USD / USDT / EUR), botón de privacidad, barra de tasas + brecha cambiaria, flujo mensual, acceso rápido a devaluación y Cashea.
- **Registro rápido (`+`)**: teclado aritmético integrado (`120 + 45`), gasto/ingreso/cambio P2P, tasa histórica congelada, **pago mixto**, comisión bancaria e **IGTF 3%**.
- **Cuentas y billeteras venezolanas**: Banesco, Mercantil, BDV, Provincial, Bancamiga, BNC, efectivo Bs./USD/EUR, Binance USDT, Zinli, Wally, Zelle, PayPal y Facebank.
- **Planificación**: presupuestos (semanal, **quincenal 15 y último**, mensual), **Cashea (cuotas cada 14 días)**, metas de ahorro y agenda de pagos recurrentes.
- **Herramientas**:
  - Calculadora de tasas con historial y compartir por WhatsApp.
  - Monitor de devaluación (curva BCV vs. USDT P2P + pérdida de poder adquisitivo en Bs.).
  - Deudas (*Me deben / Debo*) con abonos parciales.
  - Lista de compras del mercado en Bs. y USD convertible a gasto.
  - Gastos compartidos sin servidor (liquidación automática + resumen compartible).
- **Respaldos e importación**: respaldo cifrado `.epb` (AES-256 + HMAC-SHA256 con contraseña), exportación CSV (Excel) e importador CSV compatible con Wallet/hojas de cálculo.
- **Seguridad**: bloqueo biométrico y PIN local opcional.
- **Sostenibilidad**: donaciones voluntarias (*Buy Me a Coffee*) y un espacio opcional de banner discreto (desactivado por defecto en builds open source).

## Desarrollo local
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

### Compilar Android (APK)
```bash
flutter build apk --release
```

### Compilar iOS
El workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) ejecuta la compilación iOS en `macos-latest` (`flutter build ios --release --no-codesign`).

### Pipeline \$0 de tasas (BCV USD/EUR + Binance P2P)
Ejecuta o programa [`.github/workflows/update_rates.yml`](.github/workflows/update_rates.yml), que corre [`scripts/fetch_rates.py`](scripts/fetch_rates.py) (solo stdlib de Python) y publica `docs/rates.json`.

## Licencia
MIT — ver [`LICENSE`](LICENSE).
